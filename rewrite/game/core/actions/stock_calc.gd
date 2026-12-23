class_name StockCalc
## 4편 모스증권 주문: 개인 현금으로 지금 값에 즉시 사고, 가진 수량 안에서만 판다(GAME_DESIGN 2단계 09·12).
## spec: {"t":"stock","op":"buy"|"sell","id":"naenom","qty":3,"price":52000}
##   price는 주문을 넣을 때 본 한 주 값. 그사이 값이 바뀌었으면 체결하지 않고 새 총액을 다시 확인하게 한다.
## 시간은 흐르지 않는다(모스폰). 자산 거래라 한 번 확인한다. 수수료 없음. 거래 보상 연출 없음(GAME_DESIGN 4 투자).
## 게임 속 가상 돈이다.


static func preview(s: GameState, spec: Dictionary) -> Dictionary:
	var id := str(spec.get("id", ""))
	var st := Market.stock(id)
	var sell := str(spec.get("op", "")) == "sell"
	var qty := int(spec.get("qty", 0))
	var unit := Market.price(s, id) if not st.is_empty() else 0
	var p := PreviewBase.make(s, "%s %d주 %s" % [st.get("name", id), qty, "팔기" if sell else "사기"], "", 0, 0, 0)
	p["kind"] = "stock"
	p["op"] = "sell" if sell else "buy"
	p["stock"] = id
	p["qty"] = qty
	p["unit"] = unit
	p["tick"] = Market.tick(s)
	var total := unit * qty
	p["total"] = total
	var cash_after := s.cash + total if sell else s.cash - total
	p["cash_after"] = cash_after
	if not sell:
		p["cost"] = total
	p["lines"].append(["한 주 값", Fmt.won(unit)])
	p["lines"].append(["수량", "%d주" % qty])
	p["lines"].append(["받는 돈" if sell else "총액", Fmt.won(total)])
	if cash_after >= 0:
		p["lines"].append(["거래 뒤 현금", Fmt.won(cash_after)])
	var hold := Market.held(s, id)
	p["lines"].append(["거래 뒤 보유", "%d주" % maxi(0, hold - qty if sell else hold + qty)])
	if sell and hold > 0:
		var part := _cost_part(s, id, mini(qty, hold))
		p["realized"] = total - part
		p["lines"].append(["산 값과 차이", Fmt.signed_won(total - part)])
	# 정산 부족 경고는 살 때만, 이 거래로 부족이 생기거나 커질 때만 한 줄(테스트 4편 15).
	var due := int(Bank.next_due(s)["total"])
	var short := maxi(0, due - cash_after)
	if not sell and short > 0 and cash_after >= 0:   # 경고만 하고 막지 않는다(2단계 09)
		p["notes"].append("! 다음 정산(%s)까지 %s 모자라." % [Fmt.when(s.next_settle), Fmt.won(short)])
	p["notes"].append(Market.ui("tag"))
	if st.is_empty():
		PreviewBase.block(p, PreviewBase.PLACE, "없는 종목", "없는 종목이야.")
	if qty <= 0:
		PreviewBase.block(p, PreviewBase.PLACE, "수량 0", "1주 이상 골라.")
	if sell and qty > hold:
		PreviewBase.block(p, PreviewBase.PLACE, "보유 부족", "가진 %d주보다 많이 팔 수 없어." % hold)
	if spec.has("price") and int(spec["price"]) != unit and not st.is_empty():
		p["stale"] = true
		PreviewBase.block(p, PreviewBase.TIME, "가격 바뀜", "가격이 %s에서 %s로 바뀌었어. 새 총액을 확인해." % [Fmt.won(int(spec["price"])), Fmt.won(unit)])
	p["button"] = ("%s에 팔기" if sell else "%s에 사기") % Fmt.won(total)
	return PreviewBase.finish(s, p)


## 판 수량만큼의 산 값(평균 단가, 원 미만 반올림). 다 팔면 남은 산 값 전부.
static func _cost_part(s: GameState, id: String, q: int) -> int:
	var hold := Market.held(s, id)
	var c := Market.cost(s, id)
	if q >= hold:
		return c
	return int(round(float(c) * q / hold))


static func _log(key: String, st: Dictionary, qty: int) -> String:
	return Market.ui(key).replace("{종목}", str(st["name"])).replace("{수량}", str(qty))


static func execute(s: GameState, p: Dictionary) -> Dictionary:
	var id := str(p["stock"])
	var st := Market.stock(id)
	var qty := int(p["qty"])
	var total := int(p["total"])
	var hold := Market.held(s, id)
	var map := s.stocks.duplicate(true)
	var res := {"kind": "stock", "op": p["op"], "stock": id, "qty": qty, "unit": int(p["unit"]), "lines": [], "rewards": []}
	if str(p["op"]) == "buy":
		Life.spend(s, total, _log("buy_log", st, qty), "stock")
		map[id] = {"qty": hold + qty, "cost": Market.cost(s, id) + total}
		var first := not s.met.has("first:stock")
		if first:
			s.met = s.met + ["first:stock"]
		Life.record(s, "%s%s %d주를 한 주 %s에 샀다." % ["처음으로 주식을 샀다. " if first else "", st["name"], qty, Fmt.won(int(p["unit"]))])
		Helper.note(s, "H24")
		res["title"] = _log("buy_log", st, qty)
		res["lines"].append("한 주 %s · 총 %s" % [Fmt.won(int(p["unit"])), Fmt.won(total)])
	else:
		var part := _cost_part(s, id, qty)
		if hold - qty <= 0:
			map.erase(id)
		else:
			map[id] = {"qty": hold - qty, "cost": Market.cost(s, id) - part}
		s.stocks = map
		Life.receive(s, total, _log("sell_log", st, qty), "stock")
		Life.record(s, "%s %d주를 한 주 %s에 팔았다(산 값과 차이 %s)." % [st["name"], qty, Fmt.won(int(p["unit"])), Fmt.signed_won(total - part)])
		Helper.note(s, "H25")
		res["title"] = _log("sell_log", st, qty)
		res["realized"] = total - part
		res["lines"].append("받은 돈 %s · 산 값과 차이 %s" % [Fmt.won(total), Fmt.signed_won(total - part)])
	s.stocks = map
	return res
