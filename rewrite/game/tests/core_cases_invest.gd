extends "res://tests/core_case_base.gd"
## 시험 묶음 8: 4편 투자(GAME_DESIGN 2026-12-22 '4 투자', data/stocks.json 시험값).
## 새 규칙: 가상 보유 자산은 시세에 따라 손익이 난다. 값은 그 인생의 게임 06·18시에만 바뀌고 미접속·기기 시각과 무관하다.

const SEED := 12345


func run() -> void:
	Market.clear_cache()
	t_ticks()
	t_deterministic()
	t_steps_and_events()
	t_news()
	t_time_passes()
	t_buy_sell()
	t_blocks_and_stale()
	t_no_free_money()
	t_net_worth()
	t_save_and_convert()
	t_settle_line()
	t_long_run()
	Market.clear_cache()


func _rich(cash: int) -> GameState:
	var s := Life.new_state("somi")
	s.seed = SEED
	s.cash = cash
	return s


func _at(day: int, hh: int, mm: int = 0) -> int:
	return (day - 1) * 1440 + hh * 60 + mm


func t_ticks() -> void:
	eq(Market.tick_at(_at(1, 6)), 0, "1일 06시 = 시작가 회차 0")
	eq(Market.tick_at(_at(1, 17, 59)), 0, "1일 17:59는 아직 0")
	eq(Market.tick_at(_at(1, 18)), 1, "1일 18시 첫 갱신")
	eq(Market.tick_at(_at(2, 5, 59)), 1, "2일 05:59는 1")
	eq(Market.tick_at(_at(2, 6)), 2, "2일 06시 다음 갱신")
	eq(Market.tick_day(3) * 100 + Market.tick_hour(3), 218, "회차 3 = 2일 18시")
	var s := _rich(0)
	s.clock = _at(12, 19)
	eq(Market.basis_text(s), "게임 12일 18시 기준 · 다음 13일 06시", "기준 시각 글")
	eq(Market.change_label(s), "전일 대비", "둘째 날부터 전일 대비")
	s.clock = _at(1, 19)
	eq(Market.change_label(s), "시작가 대비", "첫날은 시작가 대비")


func t_deterministic() -> void:
	var s := _rich(0)
	for st: Dictionary in Market.stocks():
		eq(Market.price(s, str(st["id"]), 0), int(st["base"]), "%s 시작가" % st["name"])
	eq([Market.price(s, "naenom", 0), Market.price(s, "kubbang", 0), Market.price(s, "nongdam", 0)], [52000, 18500, 6400], "시작가 확정값(52,000·18,500·6,400)")
	var a := Market.price(s, "naenom", 300)
	var b := Market.price_f(s, "kubbang", 500)
	Market.clear_cache()
	Market.price(s, "naenom", 100)
	eq(Market.price(s, "naenom", 300), a, "같은 시드·회차면 언제 계산해도 같은 값")
	eq(Market.price_f(s, "kubbang", 500), b, "다른 종목도 같은 값")
	var o := _rich(0)
	o.seed = SEED + 1
	var diff := false
	for k in range(1, 40):
		diff = diff or Market.price(o, "naenom", k) != Market.price(s, "naenom", k)
	ok(diff, "다른 인생(시드)은 다른 흐름")
	eq(Market.price(s, "naenom", 300), a, "다른 인생을 계산해도 이 인생 캐시는 그대로")
	ok(Market.history(s, "kubbang", -1, 30).size() == 14, "그래프 최근 14회")


func t_steps_and_events() -> void:
	var c := Market.cfg()
	var lo := absf(float(c["stock_step"]) - float(c["common_step"]))
	var hi := float(c["stock_step"]) + float(c["common_step"])
	var bad := 0
	var ev_ok := 0
	var ev_n := 0
	var order: Array = []
	for k in range(1, 121):
		var e := Market.event_at(SEED, k)
		if not e.is_empty():
			ev_n += 1
			order.append(str(e["id"]))
			if Market.tick_hour(k) != 18 or Market.tick_day(k) % 5 != 0:
				bad += 1
		for st: Dictionary in Market.stocks():
			var id := str(st["id"])
			var r := absf(Market.price_f_seed(SEED, id, k) / Market.price_f_seed(SEED, id, k - 1) - 1.0)
			if not e.is_empty() and str(e["id"]) == id:
				var sr := Market.price_f_seed(SEED, id, k) / Market.price_f_seed(SEED, id, k - 1) - 1.0
				if (sr > 0.0) == bool(e["up"]) and absf(sr) >= (1.0 - hi) * (1.0 + float(c["event_size"])) - 1.0 - 1e-9:
					ev_ok += 1
			elif absf(r - lo) > 1e-9 and absf(r - hi) > 1e-9:
				bad += 1
	eq(bad, 0, "일반 회차 변화는 0.15% 또는 0.55%만")
	eq(ev_n, 12, "60일에 사건 12번(5일마다 한 번)")
	eq(ev_ok, ev_n, "사건 종목은 방향대로 ±1.5%%쯤 (%d번)" % ev_n)
	eq(order.slice(0, 4), ["naenom", "kubbang", "nongdam", "naenom"], "사건 종목은 네이놈→쿠빵→농담 순환")


func t_news() -> void:
	var s := _rich(0)
	s.clock = _at(5, 17, 59)
	ok(Market.news(s, "naenom").is_empty(), "첫 사건 전에는 뉴스 없음")
	s.clock = _at(5, 18)
	var nw := Market.news(s, "naenom")
	eq(int(nw.get("tick", -1)), Market.tick_at(_at(5, 18)), "뉴스는 새 값과 같은 회차에 공개")
	ok((float(nw.get("move", 0.0)) > 0.0) == bool(nw.get("up", false)), "뉴스 방향과 그 갱신 등락 방향이 같다")
	ok(Market.news(s, "kubbang").is_empty(), "다른 종목 뉴스는 그 종목 사건 때")
	s.clock = _at(14, 9)
	eq(int(Market.news(s, "naenom").get("tick", -1)), Market.tick_at(_at(5, 18)), "다음 사건 전까지는 지난 뉴스")
	ok(Market.pct_text(0.0123) == "+1.2%" and Market.pct_text(-0.0055) == "-0.55%" and Market.pct_text(0.0) == "0.0%", "등락 글: " + Market.pct_text(-0.0055))


## 잠·근무로 여러 경계를 한 번에 넘겨도 한 칸씩 지난 것과 같고, 메뉴·재접속은 값을 바꾸지 않는다.
func t_time_passes() -> void:
	var a := _rich(500000)
	var p0 := Market.price(a, "naenom")
	eq(Market.price(a, "naenom"), p0, "시간이 안 흐르면(메뉴·반복 열람) 값 그대로")
	Actions.execute(a, {"t": "act", "id": "rest"})
	a.clock = _at(1, 20)
	Actions.execute(a, {"t": "act", "id": "sleep"})
	var b := _rich(0)
	b.clock = a.clock
	eq(Market.price(b, "kubbang"), Market.price(a, "kubbang"), "잠으로 건너뛴 값 = 같은 시각의 재현값")
	ok(Market.tick(a) >= 1, "잠 한 번에 18시를 지나면 회차가 오른다 (%d)" % Market.tick(a))
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	eq(Market.price(back, "nongdam"), Market.price(a, "nongdam"), "저장·재접속 뒤 같은 값(기기 시각 무관)")


func t_buy_sell() -> void:
	var s := _rich(1000000)
	var unit := Market.price(s, "kubbang")
	var spec := {"t": "stock", "op": "buy", "id": "kubbang", "qty": 3, "price": unit}
	ok(Actions.needs_confirm(s, spec), "주식 주문은 한 번 확인")
	var p := Actions.preview(s, spec)
	ok(p["ok"], "현금 안에서 사기 가능")
	eq(int(p["cost"]), unit * 3, "총액 = 한 주 값 x 수량")
	eq(str(p["button"]), "%s에 사기" % Fmt.won(unit * 3), "확인 단추 'N원에 사기'")
	var t0 := s.clock
	var r := Actions.execute(s, spec)
	eq(s.cash, 1000000 - unit * 3, "현금에서 총액만 나감")
	eq(s.clock, t0, "모스폰 거래는 시간이 안 흐름")
	eq(Market.held(s, "kubbang"), 3, "3주 보유")
	eq(Market.cost(s, "kubbang"), unit * 3, "산 값 기록")
	eq(str(s.ledger.back()["text"]), "쿠빵 3주 샀어", "거래 기록 '샀어'")
	ok(s.helper_seen.has("H24") and s.met.has("first:stock"), "첫 사기 해설 H24")
	ok((r["rewards"] as Array).is_empty(), "거래 보상 연출 없음")
	Actions.execute(s, {"t": "stock", "op": "buy", "id": "kubbang", "qty": 1})
	eq(str(Actions.preview(s, {"t": "stock", "op": "sell", "id": "kubbang", "qty": 2})["button"]), "%s에 팔기" % Fmt.won(unit * 2), "확인 단추 'N원에 팔기'")
	var sell := Actions.execute(s, {"t": "stock", "op": "sell", "id": "kubbang", "qty": 2})
	eq(str(s.ledger.back()["text"]), "쿠빵 2주 팔았어", "거래 기록 '팔았어'")
	eq(Market.held(s, "kubbang"), 2, "4주 중 2주 팔고 2주 남음")
	eq(Market.cost(s, "kubbang"), unit * 2, "평균 단가로 산 값을 나눈다")
	eq(int(sell["realized"]), 0, "같은 값이면 판 손익 0")
	ok(s.helper_seen.has("H25"), "첫 팔기 해설 H25")
	eq(Helper.line("H25"), "판 돈 전부가 수익은 아니야. 그만큼 살 때 쓴 돈을 빼 봐.", "H25 대본")
	Actions.execute(s, {"t": "stock", "op": "sell", "id": "kubbang", "qty": 2})
	ok(s.stocks.is_empty(), "다 팔면 보유에서 지운다")
	eq(s.cash, 1000000, "같은 값에 사고팔면 현금 그대로")


func _warn(p: Dictionary) -> bool:
	for n: String in p["notes"]:
		if n.begins_with("!"):
			return true
	return false


func t_blocks_and_stale() -> void:
	var s := _rich(10000)
	var p := Actions.preview(s, {"t": "stock", "op": "buy", "id": "naenom", "qty": 1})
	ok(not p["ok"] and str(p["short"]) == "돈 부족", "현금이 모자라면 흐림: " + str(p["short"]))
	var neg := false
	for ln: Array in p["lines"]:
		neg = neg or (str(ln[0]) == "거래 뒤 현금")
	ok(not neg, "모자랄 때 마이너스 '거래 뒤 현금'을 보이지 않는다")
	ok(not Actions.preview(s, {"t": "stock", "op": "buy", "id": "nongdam", "qty": 0})["ok"], "0주는 못 산다")
	var ps := Actions.preview(s, {"t": "stock", "op": "sell", "id": "nongdam", "qty": 1})
	ok(not ps["ok"] and str(ps["short"]) == "보유 부족", "없는 주식은 못 판다")
	var rich := _rich(1000000)
	var unit := Market.price(rich, "nongdam")
	var snap := JSON.stringify(rich.to_dict())
	var st := {"t": "stock", "op": "buy", "id": "nongdam", "qty": 2, "price": unit + 7}
	var pp := Actions.preview(rich, st)
	ok(not pp["ok"] and bool(pp.get("stale", false)) and int(pp["unit"]) == unit, "본 값과 지금 값이 다르면 체결 안 함")
	ok(Actions.execute(rich, st).is_empty() and JSON.stringify(rich.to_dict()) == snap, "바뀐 값으로는 실행되지 않고 상태 그대로")
	var due_s := _rich(200000)
	due_s.contract = {"house": "h01", "type": "monthly", "start": due_s.clock, "deposit": 1800000, "rent_period": 300000}
	var pd := Actions.preview(due_s, {"t": "stock", "op": "buy", "id": "nongdam", "qty": 10})
	ok(pd["ok"] and _warn(pd), "다음 정산이 모자라도 막지 않고 '!' 경고만")
	Actions.execute(due_s, {"t": "stock", "op": "buy", "id": "nongdam", "qty": 10})
	ok(not _warn(Actions.preview(due_s, {"t": "stock", "op": "sell", "id": "nongdam", "qty": 1})), "팔 때는 정산 경고 줄 없음")


func t_no_free_money() -> void:
	var a := _rich(500000)
	var b := _rich(500000)
	for i in 3:
		Actions.execute(a, {"t": "stock", "op": "buy", "id": "naenom", "qty": 1})
	Actions.execute(b, {"t": "stock", "op": "buy", "id": "naenom", "qty": 3})
	eq(a.cash, b.cash, "1주씩 세 번과 3주 한 번은 같은 돈")
	for i in 3:
		Actions.execute(b, {"t": "stock", "op": "sell", "id": "naenom", "qty": 1})
	Actions.execute(a, {"t": "stock", "op": "sell", "id": "naenom", "qty": 3})
	eq(a.cash, 500000, "같은 시세 안에서 사고팔기 반복으로 돈이 늘지 않음")
	eq(b.cash, 500000, "나눠 팔아도 반올림 차익 없음")


func t_net_worth() -> void:
	var s := _rich(2000000)
	var n0 := Bank.net_worth(s)
	Actions.execute(s, {"t": "stock", "op": "buy", "id": "naenom", "qty": 10})
	eq(Bank.net_worth(s), n0, "산 순간 순자산은 그대로(현금 → 지금 값의 주식)")
	var p0 := Market.price(s, "naenom")
	var c0 := s.cash
	s.clock += 720 * 3
	var p1 := Market.price(s, "naenom")
	ok(p1 != p0, "게임 06·18시를 지나면 값이 바뀐다")
	eq(Bank.net_worth(s), n0 + 10 * (p1 - p0), "순자산은 보유 수량 x 바뀐 값만큼 달라진다")
	eq(Market.pl(s, "naenom"), 10 * (p1 - p0), "평가손익 = 수량 x (지금 값 - 산 값)")
	eq(s.cash, c0, "값이 바뀌어도 현금은 그대로(평가손익은 현금이 아니다)")


func t_save_and_convert() -> void:
	var s := _rich(1000000)
	Actions.execute(s, {"t": "stock", "op": "buy", "id": "nongdam", "qty": 5})
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq(Market.held(back, "nongdam"), 5, "저장 뒤 수량")
	ok(typeof((back.stocks["nongdam"] as Dictionary)["qty"]) == TYPE_INT, "저장 뒤 수량은 정수")
	eq(Bank.net_worth(back), Bank.net_worth(s), "저장 뒤 순자산 같음")
	var n_rec := back.records.size()
	var old := s.to_dict()
	old.erase("market_v")
	var conv := GameState.from_dict(old)
	eq(conv.records.size(), n_rec + 1, "현실 시각판 저장에 주식이 있으면 전환 알림 한 줄")
	ok(str(conv.records.back()["text"]).contains("평가액은 달라질 수 있어"), "전환 알림 글")
	eq([Market.held(conv, "nongdam"), Market.cost(conv, "nongdam")], [5, Market.cost(s, "nongdam")], "전환해도 수량·취득원가 보존")
	eq(GameState.from_dict(conv.to_dict()).records.size(), conv.records.size(), "알림은 한 번만")
	old.erase("stocks")
	ok(GameState.from_dict(old).stocks.is_empty(), "옛 저장은 보유 없음으로 열린다")


func t_settle_line() -> void:
	var s := _rich(1000000)
	Actions.execute(s, {"t": "stock", "op": "buy", "id": "nongdam", "qty": 5})
	Life.pass_boundaries(s, s.clock, s.next_settle)
	var r := s.pending_settlement
	eq(int(r.get("spent", -1)), 0, "주식 산 돈은 생활비(쓴 돈)에 안 든다")
	ok(r.has("stock_value"), "정산에 보유 평가액")
	eq(int(r.get("stock_pl", 1)), int(r["stock_value"]) - Market.total_cost(s), "정산 평가손익 = 정산 시각 평가액 - 산 값")
	var none := _rich(1000000)
	Life.pass_boundaries(none, none.clock, none.next_settle)
	ok(not none.pending_settlement.has("stock_value"), "주식이 없으면 정산 줄 없음")


func t_long_run() -> void:
	var k := Market.tick_at(_at(1801, 6))
	var lo := 1e18
	var hi := 0.0
	for seed: int in [SEED, 7, 99]:
		for st: Dictionary in Market.stocks():
			var r := Market.price_f_seed(seed, str(st["id"]), k) / float(st["base"])
			lo = minf(lo, r)
			hi = maxf(hi, r)
	ok(lo > 0.02 and hi < 50.0, "80세(1,801일) 값이 기준가의 0.02~50배 안 (%.2f~%.2f)" % [lo, hi])
