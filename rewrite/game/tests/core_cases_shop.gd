extends "res://tests/core_case_base.gd"
## 시험 묶음 10: 5편 내 회사(GAME_DESIGN 2026-12-22 '5 내 회사', ROADMAP 2026-12-22 2번, data/shops.json 시험값).
## 새 규칙: 자리를 비워도 매출에서 비용을 뺀 손익이 사업 통장에 쌓인다. 개업 취소·현금 경계·첫 마감·휴업·입금 재개·폐업.

const DAY := 1440


func run() -> void:
	t_numbers()
	t_thirty_days()
	t_open_and_cancel()
	t_first_close()
	t_holiday_and_resume()
	t_transfers()
	t_shut()
	t_skip_equals_steps()
	t_settlement()
	t_save_and_result()


func _rich(cash: int) -> GameState:
	var s := Life.new_state("narae")
	s.seed = 777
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


func t_numbers() -> void:
	var toast := Shop.shop("toast")
	eq(int(Shop.day_numbers(toast, 1)["net"]), 4 * 10000, "노점 보통날 +4만")
	eq(int(Shop.day_numbers(toast, 5)["net"]), -32000, "노점 부진일(5의 배수일 70%) -3.2만")
	eq(int(Shop.day_numbers(toast, 5)["cost"]), 312000, "부진일 비용 = 재료비 11.2만 + 인건비 15만 + 임대료 5만")
	eq(int(Shop.day_numbers(Shop.shop("cafe"), 1)["net"]), 7 * 10000, "카페 보통날 +7만")
	eq(int(Shop.day_numbers(Shop.shop("bakery"), 1)["net"]), 10 * 10000, "빵집 보통날 +10만")
	eq(Shop.salvage_of(3000000), 1800000, "기본(옛 가게) 처분가 = 시설비 60%")
	for k: Array in [["toast", 2400000], ["cafe", 3900000], ["bakery", 3600000]]:
		var d := Shop.shop(str(k[0]))
		eq(Shop.salvage_of(int(d["fee"]), Shop.salvage_rate_of(d)), int(k[1]), "%s 처분가(노점 80%%·카페 65%%·빵집 40%%)" % d["short"])
	for k: Array in [["toast", -80000], ["cafe", -140000], ["bakery", -200000]]:
		eq(int(Shop.day_numbers(Shop.shop(str(k[0])), 5, true)["net"]), int(k[1]), "%s 비 오는 날(매출 50%%) 순익" % k[0])
	eq(int(Shop.day_numbers(toast, 4, true)["net"]), 40000, "비는 손님 적은 날에만(보통날은 그대로)")
	eq(Shop.start_of(_at(3, 14)), _at(4, 6), "14시 개업 → 다음 날 06시 영업 시작")
	eq(Shop.start_of(_at(3, 6)), _at(3, 6), "06시 정각 개업 → 그때 영업 시작")
	eq(Shop.start_of(_at(3, 5, 59)), _at(3, 6), "05:59 개업 → 같은 날 06시")


## ROADMAP: 노점 비 없이 30회 연속 영업 +76.8만, 비 한 번이면 +72만. 카페 +134.4만, 빵집 +192만(같은 규칙, 비 없이).
func t_thirty_days() -> void:
	for k: Array in [["toast", 768000], ["cafe", 1344000], ["bakery", 1920000]]:
		var d := Shop.shop(str(k[0]))
		var dry := 0
		for n in range(1, 31):
			dry += int(Shop.day_numbers(d, n)["net"])
		eq(dry, int(k[1]), "%s 비 없이 30회 연속 영업 손익" % d["short"])
		var s := _rich(int(d["fee"]) + int(d["deposit"]))
		s.clock = _at(2, 6)
		_open(s, str(k[0]))
		var want := 0
		var wets := 0
		for n in range(1, 31):
			want += int(Shop.day_at(s, n)["net"])
			wets += 1 if bool(Shop.day_at(s, n)["rain"]) else 0
		_adv_to(s, _at(2, 6) + 30 * DAY)
		eq(int(s.shop["done"]), 30, "%s 30번 마감" % d["short"])
		eq(Shop.balance(s) - int(d["deposit"]), want, "%s 30회 영업 손익(비 %d번 포함)" % [d["short"], wets])
		eq(Shop.total_net(s), want, "%s 장부 합계 = 통장 증가" % d["short"])
	var toast := Shop.shop("toast")
	eq(768000 - int(Shop.day_numbers(toast, 5)["net"]) + int(Shop.day_numbers(toast, 5, true)["net"]), 720000, "노점 30회 중 비 한 번이면 +72만")


func t_open_and_cancel() -> void:
	var s := _rich(4199999)
	var p := Actions.preview(s, {"t": "shop", "op": "open", "id": "toast"})
	ok(not bool(p["ok"]) and str(p["short"]).contains("1원"), "420만 원에서 1원 모자라면 못 연다(차액 표시): " + str(p["short"]))
	s.cash = 4200000
	p = Actions.preview(s, {"t": "shop", "op": "open", "id": "toast"})
	ok(bool(p["ok"]), "420만 원이면 노점 개업 가능")
	ok(Actions.needs_confirm(s, {"t": "shop", "op": "open", "id": "toast"}), "개업은 한 번 확인")
	ok(not Actions.needs_confirm(s, {"t": "shop", "op": "in", "amount": 10000}), "이체는 바로")
	var txt := ""
	for ln: Array in p["lines"]:
		txt += "%s %s\n" % [ln[0], ln[1]]
	ok(txt.contains("시설비") and txt.contains("가게 통장에 넣을 돈") and txt.contains("남을 개인 현금") and txt.contains("다음 청구 부족액"), "개업 확인: 시설비·통장 입금·남을 현금·다음 청구 부족액")
	eq(s.cash, 4200000, "미리보기(취소)는 돈을 바꾸지 않는다")
	ok(not Shop.has(s), "취소하면 가게 없음")
	var nw0 := Bank.net_worth(s)
	s.clock = _at(5, 13)
	_open(s, "toast")
	eq(s.cash, 0, "개업 뒤 개인 현금 0")
	eq(Shop.balance(s), 1200000, "가게 통장 120만")
	eq(int(s.shop["start"]), _at(6, 6), "첫 영업은 다음 06시")
	eq(nw0 - Bank.net_worth(s), 600000, "개업으로 순자산은 시설 손실(300만 - 처분가 240만)만 준다")
	eq(int(s.shop["salvage"]), 2400000, "처분가는 개업 때 확정해 가게에 적는다")
	ok(s.helper_seen.has("H26"), "개업 해설 H26")
	s.cash = 9000000
	p = Actions.preview(s, {"t": "shop", "op": "open", "id": "cafe"})
	ok(not bool(p["ok"]) and str(p["short"]) == "가게 있음", "한 번에 한 곳")


func t_first_close() -> void:
	var s := _rich(4200000)
	s.clock = _at(5, 13)
	_open(s, "toast")
	_adv_to(s, _at(6, 6))
	eq(int(s.shop["done"]), 0, "영업 시작 06시에는 아직 마감 없음")
	_adv_to(s, _at(7, 5, 59))
	eq(int(s.shop["done"]), 0, "다음 날 05:59 마감 전")
	_adv_to(s, _at(7, 6))
	eq(int(s.shop["done"]), 1, "다음 날 06시 첫 마감")
	eq(Shop.balance(s), 1240000, "첫 마감 +4만")
	ok(s.helper_seen.has("H27"), "첫 마감 해설 H27")
	ok(str(s.records.back()["text"]) == "시장 문이 열리기도 전에 첫 토스트가 나갔다.", "첫 마감 문구 기록")
	var e: Dictionary = s.shop_log.back()
	eq(int(e["day"]), 6, "장부 대상일 = 6일 영업")
	eq(s.cash, 0, "가게 손익은 개인 현금에 들어오지 않는다")
	var nx := Shop.next_info(s)
	eq(int(nx["at"]), _at(8, 6), "다음 마감 8일 06시")
	eq(int(nx["net"]), 40000, "다음 예상 +4만")


func t_holiday_and_resume() -> void:
	var s := _rich(4200000)
	s.clock = _at(2, 6)
	_open(s, "toast")
	var w := Actions.execute(s, {"t": "shop", "op": "out", "amount": 1000000})
	ok(not w.is_empty(), "100만 꺼내기")
	eq(Shop.balance(s), 200000, "통장 20만")
	var cash0 := s.cash
	_adv_to(s, _at(3, 6))
	var e: Dictionary = s.shop_log.back()
	eq(str(e["kind"]), "off", "비용 36만 > 잔액 20만 → 휴업")
	eq([int(e["sales"]), int(e["cost"])], [0, 0], "휴업은 매출·비용 0")
	eq(int(e["short"]), 160000, "다음 영업에 16만 부족")
	eq(Shop.balance(s), 200000, "휴업은 잔액 그대로")
	eq(s.cash, cash0, "생활비 자동 투입 없음")
	ok(s.helper_seen.has("H28"), "휴업 해설 H28")
	_adv_to(s, _at(4, 6))
	eq(str((s.shop_log.back() as Dictionary)["kind"]), "off", "입금 전에는 다음 마감도 휴업")
	Actions.execute(s, {"t": "shop", "op": "in", "amount": 200000})
	_adv_to(s, _at(5, 6))
	e = s.shop_log.back()
	eq(str(e["kind"]), "close", "입금 뒤 다음 마감에 영업 재개")
	eq(int(e["n"]), 3, "영업일 번호는 휴업일도 센다(3일째)")
	eq(Shop.balance(s), 440000, "40만 + 4만")


func t_transfers() -> void:
	var s := _rich(6000000)
	_open(s, "toast")
	var nw := Bank.net_worth(s)
	Actions.execute(s, {"t": "shop", "op": "in", "amount": 500000})
	eq(Bank.net_worth(s), nw, "입금 전후 순자산 차이 0원")
	Actions.execute(s, {"t": "shop", "op": "out", "amount": 300000})
	eq(Bank.net_worth(s), nw, "인출 전후 순자산 차이 0원")
	var p := Actions.preview(s, {"t": "shop", "op": "out", "amount": Shop.balance(s) + 1})
	ok(not bool(p["ok"]) and str(p["short"]) == "통장 부족", "통장보다 많이 못 꺼낸다")
	p = Actions.preview(s, {"t": "shop", "op": "in", "amount": s.cash + 1})
	ok(not bool(p["ok"]) and str(p["short"]) == "현금 부족", "현금보다 많이 못 넣는다")
	s.unpaid = 50000
	var c0 := s.cash
	Actions.execute(s, {"t": "shop", "op": "out", "amount": 100000})
	eq([s.unpaid, s.cash], [0, c0 + 50000], "꺼낸 돈은 못 낸 돈부터 갚는다")


func t_shut() -> void:
	var s := _rich(4200000)
	s.clock = _at(2, 6)
	_open(s, "toast")
	_adv_to(s, _at(3, 6))
	var p := Actions.preview(s, {"t": "shop", "op": "shut"})
	eq(int(p["get"]), 1240000 + 2400000, "폐업 받는 돈 = 통장 + 처분가(80%)")
	eq(int(p["result"]), 40000 - 600000, "가게 전체 결과 = 누계 영업 손익 4만 - 시설 손실 60만")
	ok(Actions.needs_confirm(s, {"t": "shop", "op": "shut"}), "폐업은 한 번 확인")
	var nw := Bank.net_worth(s)
	s.clock = _at(3, 20)
	Actions.execute(s, {"t": "shop", "op": "shut"})
	ok(not Shop.has(s), "폐업 뒤 가게 없음")
	eq(s.cash, 3640000, "개인 현금에 364만")
	eq(Bank.net_worth(s), nw, "폐업 전후 순자산 같음(처분가는 이미 순자산에 있었다)")
	_adv_to(s, _at(5, 6))
	eq(str((s.shop_log.back() as Dictionary)["kind"]), "shut", "폐업 뒤 마감 없음(미완료일 수익 없음)")
	s.cash = 9000000
	ok(bool(Actions.preview(s, {"t": "shop", "op": "open", "id": "cafe"})["ok"]), "접은 뒤 다른 가게 열 수 있음")


func t_skip_equals_steps() -> void:
	var a := _rich(12000000)
	var b := _rich(12000000)
	for s: GameState in [a, b]:
		s.clock = _at(2, 9)
		_open(s, "bakery")
	for d in range(3, 24):
		_adv_to(a, _at(d, 7))
	_adv_to(b, _at(23, 7))
	eq(Shop.balance(a), Shop.balance(b), "하루씩 넘긴 것과 한 번에 넘긴 것의 잔액이 같다")
	eq(a.shop_log.size(), b.shop_log.size(), "장부 줄 수도 같다")


func t_settlement() -> void:
	var s := _rich(4200000)
	s.clock = _at(1, 7)
	_open(s, "toast")
	var t0 := s.clock
	s.clock = s.next_settle
	Life.pass_boundaries(s, t0, s.clock)
	var r := s.pending_settlement
	ok(r.has("shop_net"), "정산에 가게 손익")
	eq(int(r["shop_days"]) + int(r["shop_off"]), 29, "2일~30일 영업분 29번 마감(31일 06시 마감 포함)")
	eq(int(r["shop_net"]), Shop.total_net(s), "정산 가게 손익 = 장부 합계")
	eq(int(r["spent"]), 0, "시설비·통장 입금은 생활비가 아니다")
	eq(int(r["shop_balance"]), Shop.balance(s), "정산에 사업 통장 잔액")
	s.pending_settlement = {}
	var t1 := s.clock
	s.clock = s.next_settle
	Life.pass_boundaries(s, t1, s.clock)
	eq(int(s.pending_settlement["shop_days"]) + int(s.pending_settlement["shop_off"]), 30, "다음 정산은 30번(겹쳐 세지 않음)")


func t_save_and_result() -> void:
	var s := _rich(4200000)
	s.clock = _at(2, 6)
	_open(s, "toast")
	_adv_to(s, _at(4, 6))
	var c := s.clone()
	eq(c.shop, s.shop, "저장·불러오기 뒤 가게 그대로")
	eq(c.shop_log.size(), s.shop_log.size(), "장부도 그대로")
	eq(Bank.net_worth(c), Bank.net_worth(s), "순자산 같음")
	c.clock = _at(4, 22)
	c.last_wake = _at(4, 6)
	c.location = Life.home_place(c)
	var r := Actions.execute(c, {"t": "act", "id": "sleep"})
	var got := false
	for rw: Dictionary in r.get("rewards", []):
		got = got or str(rw.get("id", "")) == "shop"
	ok(not r.is_empty() and got, "06시를 넘는 잠 결과에 가게 마감 한 줄")
