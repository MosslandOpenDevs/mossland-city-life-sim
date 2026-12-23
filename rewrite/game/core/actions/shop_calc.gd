class_name ShopCalc
## 5편 내 회사의 행동: 개업·입금·인출·폐업(GAME_DESIGN 2026-12-22 '5 내 회사'). 시간은 흐르지 않는다(모스폰 장부).
## spec: {"t":"shop","op":"open","id":"toast"} · {"t":"shop","op":"in"|"out","amount":100000} · {"t":"shop","op":"shut"}
## 개업은 시설비와 최초 입금이 모두 필요하고 한 번 확인한다(취소하면 그대로). 이체는 출금 쪽 잔액 안에서 즉시 처리한다.
## 폐업은 받는 돈(사업 잔액 + 개업 때 정한 처분가)과 가게 전체 결과(누계 영업 손익 - 시설 손실)를 먼저 보이고 확인한다. 마감 전 영업분은 수익이 없다. 게임 속 가상 돈이다.


static func preview(s: GameState, spec: Dictionary) -> Dictionary:
	match str(spec.get("op", "")):
		"open":
			return _open(s, str(spec.get("id", "")))
		"in", "out":
			return _move(s, str(spec["op"]) == "in", int(spec.get("amount", 0)))
		"shut":
			return _shut(s)
	return PreviewBase.blocked("?", PreviewBase.PLACE, "알 수 없음", "알 수 없는 가게 일")


static func _base(s: GameState, title: String, op: String) -> Dictionary:
	var p := PreviewBase.make(s, title, "", 0, 0, 0)
	p["kind"] = "shop"
	p["op"] = op
	return p


static func _open(s: GameState, id: String) -> Dictionary:
	var d := Shop.shop(id)
	var p := _base(s, "%s 개업" % d.get("name", id), "open")
	p["shop"] = id
	if d.is_empty():
		PreviewBase.block(p, PreviewBase.PLACE, "없는 가게", "없는 가게야.")
		return PreviewBase.finish(s, p)
	var fee := int(d["fee"])
	var dep := int(d["deposit"])
	var need := fee + dep
	var after := s.cash - need
	var start := Shop.start_of(s.clock)
	var rate := Shop.salvage_rate_of(d)
	var sal := Shop.salvage_of(fee, rate)
	p["fee"] = fee
	p["deposit"] = dep
	p["salvage"] = sal
	p["start_at"] = start
	p["lines"].append(["시설비", "%s · 폐업하면 %s(%d%%)" % [Fmt.won(fee), Fmt.won(sal), int(round(rate * 100))]])
	p["lines"].append(["가게 통장에 넣을 돈", Fmt.won(dep)])
	if after >= 0:
		p["lines"].append(["남을 개인 현금", Fmt.won(after)])
	var due := int(Bank.next_due(s)["total"])
	var short := maxi(0, due - maxi(0, after))
	p["lines"].append(["다음 청구 부족액", Fmt.won(short) if after >= 0 else "-"])
	p["lines"].append(["첫 영업", "%s부터" % Fmt.when(start)])
	p["lines"].append(["순자산", "%s 감소(시설 손실)" % Fmt.won(fee - sal)])
	var n1 := Shop.day_numbers(d, 1)
	var n5 := Shop.day_numbers(d, int(Shop.cfg()["slow_every"]))
	var n5r := Shop.day_numbers(d, int(Shop.cfg()["slow_every"]), true)
	p["notes"].append("보통날 매출 %s - 재료비 %s - 인건비 %s - 임대료 %s = %s" % [Fmt.won(int(n1["sales"])), Fmt.won(int(n1["material"])), Fmt.won(int(n1["labor"])), Fmt.won(int(n1["rent"])), Fmt.signed_won(int(n1["net"]))])
	p["notes"].append("5일마다 손님 적은 날 %s · 비 오면(%s) %s" % [Fmt.signed_won(int(n5["net"])), chance(), Fmt.signed_won(int(n5r["net"]))])
	if short > 0 and after >= 0:
		p["notes"].append("! 다음 정산(%s)까지 개인 현금 %s 모자라." % [Fmt.when(s.next_settle), Fmt.won(short)])
	if Shop.has(s):
		PreviewBase.block(p, PreviewBase.PLACE, "가게 있음", "한 번에 한 곳만 열 수 있어. 지금 가게를 접은 뒤 열어.")
	if after < 0:
		PreviewBase.block(p, PreviewBase.MONEY, "%s 부족" % Fmt.won_short(-after), "시설비와 통장 입금을 합쳐 %s 모자라." % Fmt.won(-after))
	p["button"] = Shop.ui("open_go")
	return PreviewBase.finish(s, p)


static func _move(s: GameState, into: bool, amount: int) -> Dictionary:
	var p := _base(s, Shop.ui("in_log") if into else Shop.ui("out_log"), "in" if into else "out")
	p["amount"] = amount
	if not Shop.has(s):
		PreviewBase.block(p, PreviewBase.PLACE, "가게 없음", "열린 가게가 없어.")
		return PreviewBase.finish(s, p)
	if amount <= 0:
		PreviewBase.block(p, PreviewBase.PLACE, "금액 0", "1원 이상 골라.")
	var src := s.cash if into else Shop.balance(s)
	if amount > src:
		PreviewBase.block(p, PreviewBase.MONEY, "현금 부족" if into else "통장 부족", "%s이 %s 모자라." % ["개인 현금" if into else "가게 통장", Fmt.won(amount - src)])
	if into and amount <= src:   # 입금 뒤 남을 개인 현금과 다음 정산 부족액(개업 확인과 같은 방식)
		var after := s.cash - amount
		var short := maxi(0, int(Bank.next_due(s)["total"]) - after)
		p["after_cash"] = after
		p["settle_short"] = short
	p["button"] = ("%s 넣기" if into else "%s 꺼내기") % Fmt.won(amount)
	return PreviewBase.finish(s, p)


## 비 확률 글('20%').
static func chance() -> String:
	return "%d%%" % int(round(float(Shop.cfg()["rain_chance"]) * 100))


static func _shut(s: GameState) -> Dictionary:
	var d := Shop.mine(s)
	var p := _base(s, "%s 폐업" % d.get("name", ""), "shut")
	if d.is_empty():
		PreviewBase.block(p, PreviewBase.PLACE, "가게 없음", "열린 가게가 없어.")
		return PreviewBase.finish(s, p)
	var bal := Shop.balance(s)
	var sal := Shop.salvage(s)
	p["get"] = bal + sal
	p["result"] = Shop.result_now(s)
	p["lines"].append(["가게 통장", Fmt.won(bal)])
	p["lines"].append(["시설 처분가", Fmt.won(sal)])
	p["lines"].append(["받는 돈 (통장 + 처분가)", Fmt.won(bal + sal)])
	p["lines"].append(["누계 영업 손익", Fmt.signed_won(Shop.total_net(s))])
	p["lines"].append(["시설 손실", "-" + Fmt.won(Shop.loss(s))])
	p["lines"].append([Shop.ui("past_result"), Fmt.signed_won(Shop.result_now(s))])
	p["notes"].append("가게 전체 결과 = 누계 영업 손익 - 시설 손실. 이체는 빼고 셌어.")
	if Shop.started(s):
		p["notes"].append("마감 전인 오늘 영업분은 수익이 없어.")
	p["button"] = Shop.ui("shut_go").replace("{돈}", Fmt.won(bal + sal))
	return PreviewBase.finish(s, p)


static func execute(s: GameState, p: Dictionary) -> Dictionary:
	var res := {"kind": "shop", "op": p["op"], "lines": [], "rewards": []}
	match str(p["op"]):
		"open":
			var d := Shop.shop(str(p["shop"]))
			var fee := int(p["fee"])
			var dep := int(p["deposit"])
			Life.spend(s, fee, "%s 시설비" % d["name"], "shop_fee")
			Life.spend(s, dep, "%s 통장 입금" % d["name"], "shop_in")
			s.shop = {"id": str(d["id"]), "opened": s.clock, "start": int(p["start_at"]), "done": 0, "balance": dep, "fee": fee,
				"salvage": int(p.get("salvage", Shop.salvage_of(fee, Shop.salvage_rate_of(d)))), "net": 0, "days": 0, "offs": 0, "off": false}
			Shop.log_add(s, {"t": s.clock, "shop": str(d["id"]), "kind": "open", "amount": dep, "balance": dep, "fee": fee})
			var txt := Shop.ui("open_log").replace("{가게를}", Fmt.josa(str(d["name"]), "을/를")).replace("{시설}", Fmt.won(fee)).replace("{입금}", Fmt.won(dep))
			if not s.met.has("first:shop"):
				s.met = s.met + ["first:shop"]
			Life.record(s, txt)
			Helper.note(s, "H26")
			res["title"] = txt
			res["band"] = Shop.ui("open_band").replace("{가게}", str(d["short"])).replace("{시설}", Fmt.won_short(fee)).replace("{입금}", Fmt.won_short(dep))
			res["shop"] = str(d["id"])
		"in", "out":
			var into := str(p["op"]) == "in"
			var amt := int(p["amount"])
			var sh := s.shop.duplicate()
			if into:
				Life.spend(s, amt, Shop.ui("in_log"), "shop_in")
				sh["balance"] = int(sh["balance"]) + amt
			else:
				sh["balance"] = int(sh["balance"]) - amt
				s.shop = sh
				Life.receive(s, amt, Shop.ui("out_log"), "shop_out")
			s.shop = sh
			Shop.log_add(s, {"t": s.clock, "shop": str(sh["id"]), "kind": "in" if into else "out", "amount": amt, "balance": int(sh["balance"])})
			res["title"] = "%s %s" % [Shop.ui("in_log") if into else Shop.ui("out_log"), Fmt.won(amt)]
			res["amount"] = amt
		"shut":
			var d2 := Shop.mine(s)
			var bal := Shop.balance(s)
			var sal := Shop.salvage(s)
			var id := str(s.shop["id"])
			Shop.log_add(s, {"t": s.clock, "shop": id, "kind": "shut", "amount": bal + sal, "balance": 0, "salvage": sal})
			var rec := Shop.keep_past(s)
			s.shop = {}
			if bal > 0:   # 통장 잔액은 이체(돌려받음), 처분대금은 목돈(정산에서 시설비와 나란히)
				Life.receive(s, bal, "%s 통장 잔액 돌려받음" % d2["name"], "shop_out")
			if sal > 0:
				Life.receive(s, sal, "%s 시설 처분대금" % d2["name"], "shop_sale")
			var txt2 := Shop.ui("shut_log").replace("{가게를}", Fmt.josa(str(d2["name"]), "을/를")).replace("{잔액}", Fmt.won(bal)).replace("{처분}", Fmt.won(sal))
			Life.record(s, txt2)
			res["title"] = txt2
			res["band"] = Shop.ui("shut_band").replace("{가게}", str(d2["short"])).replace("{돈}", Fmt.won(bal + sal))
			res["get"] = bal + sal
			res["result"] = int(rec["result"])
	return res
