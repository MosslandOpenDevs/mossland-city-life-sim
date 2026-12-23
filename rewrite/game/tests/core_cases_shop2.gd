extends "res://tests/core_case_base.gd"
## 시험 묶음 12: 5편 QA 후속 결정(DECISIONS 2026-12-22 '5편 QA 후속', SCREEN_PLAN '5편 시험 후 17·20·26 화면 보완').
## 비 오는 날(추첨·공개 시각) · 옛 가게 60% · 입금 재개 표시 · 입금 뒤 정산 부족 · 폐업 기록(지난 가게)·재개업 · 정산 당시 순자산·목돈/이체 ·
## 같은 시각 해설은 최신순.

const DAY := 1440


func run() -> void:
	t_rain_draw()
	t_rain_reveal()
	t_old_shop_sixty()
	t_reopening()
	t_deposit_warning()
	t_past_and_reopen()
	t_settle_worth()
	t_helper_newest()


func _rich(cash: int, sd: int = 777) -> GameState:
	var s := Life.new_state("narae")
	s.seed = sd
	s.cash = cash
	return s


func _at(day: int, hh: int, mm: int = 0) -> int:
	return (day - 1) * DAY + hh * 60 + mm


func _adv_to(s: GameState, t1: int) -> void:
	var t0 := s.clock
	s.clock = t1
	Life.pass_boundaries(s, t0, t1)
	s.pending_settlement = {}


func _open(s: GameState, id: String) -> Dictionary:
	return Actions.execute(s, {"t": "shop", "op": "open", "id": id})


## 추첨은 인생 시드와 날짜만으로: 업종·저장 불러오기와 무관하고, 2,000일 중 약 20%.
func t_rain_draw() -> void:
	var s := _rich(0)
	var wet := 0
	for d in range(1, 2001):
		wet += 1 if Shop.rain_on(s, d) else 0
	ok(wet > 340 and wet < 460, "비 확률 약 20%% (2,000일 중 %d일)" % wet)
	var c := s.clone()
	var same := true
	for d in range(1, 200):
		same = same and Shop.rain_on(s, d) == Shop.rain_on(c, d)
	ok(same, "저장·불러오기 뒤에도 같은 날 같은 날씨")
	var other := _rich(0, 778)
	var diff := false
	for d in range(1, 200):
		diff = diff or Shop.rain_on(s, d) != Shop.rain_on(other, d)
	ok(diff, "인생 시드가 다르면 날씨도 다르다")
	# 같은 날 연 노점과 빵집은 같은 날 비를 맞는다(업종과 무관)
	var a := _rich(20000000)
	var b := _rich(20000000)
	a.clock = _at(2, 6)
	b.clock = _at(2, 6)
	_open(a, "toast")
	_open(b, "bakery")
	var match_all := true
	for n in range(1, 80):
		match_all = match_all and bool(Shop.day_at(a, n)["rain"]) == bool(Shop.day_at(b, n)["rain"])
	ok(match_all, "업종이 달라도 같은 날짜면 같은 비")
	var hits := 0
	for n in range(1, 400):
		if bool(Shop.day_at(a, n)["rain"]):
			hits += 1
			ok(n % 5 == 0, "비는 손님 적은 날(5의 배수 일차)에만: %d일차" % n)
	ok(hits > 0, "400일 안에 비 오는 날이 있다(%d번)" % hits)


## 비는 그날 06시(영업 시작)에 공개한다. 그 전에는 두 예상과 확률.
func t_rain_reveal() -> void:
	var s := _rich(20000000)
	s.clock = _at(2, 6)
	_open(s, "toast")
	var wet_n := -1
	for n in range(5, 400, 5):
		if bool(Shop.day_at(s, n)["rain"]):
			wet_n = n
			break
	ok(wet_n > 0, "비 오는 일차 찾음: %d" % wet_n)
	_adv_to(s, Shop.day_start(s, wet_n) - 60)   # 그 전날 영업일 05시: 비 오는 일차는 아직 비공개
	var nx := Shop.next_info(s)
	eq(int(nx["n"]), wet_n - 1, "다음 마감 대상 = 그 전 일차")
	ok(bool(nx["then_slow"]), "그다음 일차는 손님 적은 날로 미리 보인다")
	eq([int(nx["then_net"]), int(nx["then_rain"])], [-32000, -80000], "06시 전 두 예상: 손님 적은 날 -3.2만 · 비 오면 -8만")
	var pre := _rich(20000000)
	pre.clock = _at(2, 7)
	_open(pre, "toast")
	ok(not bool(Shop.next_info(pre)["known"]), "첫 영업 06시 전에는 대상일 날씨 비공개")
	_adv_to(s, Shop.day_start(s, wet_n))
	nx = Shop.next_info(s)
	ok(bool(nx["known"]) and bool(nx["rain"]), "06시에 비 공개")
	eq(int(nx["net"]), -80000, "공개 뒤 예상 -8만")
	var bal := Shop.balance(s)
	_adv_to(s, Shop.day_start(s, wet_n) + DAY)
	var e: Dictionary = s.shop_log.back()
	ok(str(e["kind"]) == "close" and bool(e.get("rain", false)), "장부에 비 오는 날")
	eq([int(e["sales"]), int(e["cost"])], [200000, 280000], "비 오는 날 매출 20만 · 비용(재료 8만 + 15만 + 5만) 28만")
	eq(Shop.balance(s), bal - 80000, "통장 -8만")


## 기존 영업 중인 가게(처분가를 적지 않은 옛 저장)는 종전 60% 유지.
func t_old_shop_sixty() -> void:
	var s := _rich(4200000)
	s.clock = _at(2, 6)
	_open(s, "toast")
	var d := s.to_dict()
	(d["shop"] as Dictionary).erase("salvage")
	(d["shop"] as Dictionary).erase("days")
	(d["shop"] as Dictionary).erase("offs")
	var old := GameState.from_dict(d)
	eq(Shop.salvage(old), 1800000, "옛 가게 처분가 60%%(180만)")
	eq(Shop.loss(old), 1200000, "옛 가게 시설 손실 120만")
	_adv_to(old, _at(5, 6))
	eq(int(Shop.counts(old)["days"]), 3, "옛 가게도 영업한 날을 장부에서 센다")


## 휴업 중 입금으로 다음 마감 비용이 채워지면 '다음 마감에 다시 열어'(셔터를 올림), 지난 휴업 기록은 그대로.
func t_reopening() -> void:
	var s := _rich(4200000)
	s.clock = _at(2, 6)
	_open(s, "toast")
	Actions.execute(s, {"t": "shop", "op": "out", "amount": 1000000})
	_adv_to(s, _at(3, 6))
	ok(Shop.off_now(s) and not Shop.reopening(s), "휴업 중(부족)")
	Actions.execute(s, {"t": "shop", "op": "in", "amount": 100000})
	ok(Shop.off_now(s), "10만 넣어 30만이면 아직 부족(비용 36만)")
	Actions.execute(s, {"t": "shop", "op": "in", "amount": 100000})
	ok(Shop.reopening(s) and not Shop.off_now(s), "40만이면 즉시 '다음 마감에 다시 열어'")
	ok(s.shop_log.any(func(e: Dictionary) -> bool: return str(e["kind"]) == "off"), "지난 휴업 기록은 장부에 남는다")
	_adv_to(s, _at(4, 6))
	ok(not Shop.off_now(s) and not Shop.reopening(s) and str((s.shop_log.back() as Dictionary)["kind"]) == "close", "다음 마감에 영업")


## 입금 미리보기: 남을 개인 현금과 다음 정산 부족액(개업 확인과 같은 방식).
func t_deposit_warning() -> void:
	var s := _rich(4200000)
	s.clock = _at(2, 6)
	_open(s, "toast")
	s.cash = 400000
	s.contract = {"type": "monthly", "house": "x", "start": _at(2, 6), "deposit": 0, "rent_period": 280000, "paid_until": _at(2, 6)}
	var due := int(Bank.next_due(s)["total"])
	ok(due > 0, "다음 정산 청구가 있다(%d원)" % due)
	var p := Actions.preview(s, {"t": "shop", "op": "in", "amount": 400000})
	eq(int(p["after_cash"]), 0, "전부 넣으면 남을 현금 0원")
	eq(int(p["settle_short"]), due, "다음 정산 부족액 = 청구 전액")
	p = Actions.preview(s, {"t": "shop", "op": "in", "amount": 10000})
	eq(int(p["settle_short"]), maxi(0, due - 390000), "1만만 넣으면 부족액은 청구 - 39만")
	p = Actions.preview(s, {"t": "shop", "op": "out", "amount": 10000})
	ok(not p.has("settle_short"), "인출에는 부족 경고 없음")


## 폐업: 받는 돈과 전체 결과를 구별하고 지난 가게에 남긴다. 즉시 재개업은 횟수 제한 없이 일차·누계를 새로 시작.
func t_past_and_reopen() -> void:
	var s := _rich(4200000)
	s.clock = _at(2, 6)
	_open(s, "toast")
	Actions.execute(s, {"t": "shop", "op": "out", "amount": 1000000})
	_adv_to(s, _at(3, 6))   # 1일차 휴업
	Actions.execute(s, {"t": "shop", "op": "in", "amount": 1000000})
	_adv_to(s, _at(5, 6))   # 2·3일차 영업
	var c := Shop.counts(s)
	eq([int(c["days"]), int(c["offs"])], [2, 1], "영업 2일 · 휴업 1일(휴업도 일차로 센다)")
	var nw := Bank.net_worth(s)
	var bal := Shop.balance(s)
	var led0 := s.ledger.size()
	s.clock = _at(5, 9)
	var r := Actions.execute(s, {"t": "shop", "op": "shut"})
	eq(int(r["result"]), 80000 - 600000, "전체 결과 = 누계 8만 - 시설 손실 60만")
	eq(Bank.net_worth(s), nw, "폐업 전후 순자산 같음")
	eq(s.shop_past.size(), 1, "지난 가게 하나")
	var e: Dictionary = s.shop_past[0]
	eq([str(e["id"]), int(e["days"]), int(e["offs"]), int(e["net"]), int(e["fee"]), int(e["salvage"]), int(e["returned"])], ["toast", 2, 1, 80000, 3000000, 2400000, bal], "지난 가게 기록: 이름·영업·휴업·누계·시설비·처분가·돌려받은 통장액")
	eq([int(e["opened"]), int(e["closed"])], [_at(2, 6), _at(5, 9)], "개업·폐업 시각")
	var kinds: Array = []
	for i in range(led0, s.ledger.size()):
		kinds.append(str(s.ledger[i]["kind"]))
	eq(kinds, ["shop_out", "shop_sale"], "폐업 돈은 통장 잔액(이체)과 처분대금(목돈)으로 나눠 적는다")
	ok(str(r.get("band", "")).contains("폐업") and str(r["band"]).length() < 30, "띠는 짧게: " + str(r.get("band", "")))
	s.cash += 1000000
	_open(s, "toast")   # 즉시 재개업(제한 없음)
	ok(Shop.has(s), "같은 가게 즉시 재개업")
	eq([int(s.shop["done"]), Shop.total_net(s), int(Shop.counts(s)["days"])], [0, 0, 0], "일차·누계 새로 시작")
	Actions.execute(s, {"t": "shop", "op": "shut"})
	eq(s.shop_past.size(), 2, "개업 건별로 남는다")
	eq(int((s.shop_past[1] as Dictionary)["result"]), -600000, "영업 없이 접으면 결과 = -시설 손실")
	var c2 := s.clone()
	eq(c2.shop_past, s.shop_past, "지난 가게는 저장·불러오기 뒤에도 그대로")


## 정산 '정산 당시 순자산' = 같은 시각 돈 탭 순자산. 시설비·처분대금은 목돈, 넣고 돌려받은 돈은 이체.
func t_settle_worth() -> void:
	var s := _rich(6000000)
	s.clock = _at(1, 7)
	_open(s, "toast")
	Actions.execute(s, {"t": "shop", "op": "in", "amount": 300000})
	Actions.execute(s, {"t": "shop", "op": "out", "amount": 100000})
	var t0 := s.clock
	s.clock = s.next_settle - 60
	Life.pass_boundaries(s, t0, s.clock)
	Actions.execute(s, {"t": "shop", "op": "shut"})
	_open(s, "toast")
	var t1 := s.clock
	s.clock = s.next_settle
	Life.pass_boundaries(s, t1, s.clock)
	var r := s.pending_settlement
	eq(int(r["net_worth"]), Bank.net_worth(s), "정산 당시 순자산 = 같은 시각 돈 탭 순자산")
	eq(int(r["w_cash"]) + int(r["w_home"]) + int(r["w_car"]) + int(r["w_stock"]) + int(r["w_shop"]), int(r["net_worth"]), "몫을 더하면 순자산")
	eq(int(r["w_shop"]), Shop.value(s), "가게 몫 = 통장 + 처분가(남은 한 곳만)")
	eq(int(r["big_shop_fee"]), 6000000, "목돈: 시설비 두 번 600만")
	eq(int(r["big_shop_sale"]), 2400000, "목돈: 처분대금 240만")
	eq(int(r["big_shop_in"]), 1200000 + 300000 + 1200000, "이체: 넣은 돈(첫 입금 둘 + 30만)")
	ok(int(r["big_shop_out"]) > 100000, "이체: 돌려받은 돈(10만 + 폐업 통장 잔액)")
	eq(int(r["spent"]), 0, "목돈·이체는 쓴 돈이 아니다")
	eq(int(r["earned"]), 0, "목돈·이체는 번 돈이 아니다")
	eq(int(r["shop_days"]) + int(r["shop_off"]), 28, "기간 내 폐업·재개업분도 영업 손익에 포함(폐업 전 28번 마감)")


## 같은 시각 해설은 저장된 발생 순서의 역순(마지막 발생부터).
func t_helper_newest() -> void:
	var s := Life.new_state("narae")
	s.shifts_total = 1
	s.helper_new = []
	for r: String in Helper._risks(s):   # 지금 위험은 읽은 것으로(사건 순서만 본다)
		s.helper_read = s.helper_read + [r]
	Helper.note(s, "H26")
	Helper.note(s, "H23")
	eq(str(Helper.pick(s)["id"]), "H23", "같은 시각이면 나중에 생긴 H23 먼저")
	eq(str(Helper.pick(s)["id"]), "H26", "그다음 H26")
	s.helper_new = [{"id": "H27", "t": s.clock}, {"id": "H25", "t": s.clock}]
	eq(str(Helper.pick(s)["id"]), "H25", "순서를 모르는 옛 기록끼리만 작은 번호 먼저")
