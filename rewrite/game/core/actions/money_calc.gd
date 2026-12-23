class_name MoneyCalc
## 3편 돈 탭의 거래: 대출 원금 갚기, 차 사기·팔기. 시간은 흐르지 않는다(모스폰에서 한다). 모두 한 번 확인한다(자산 거래).
## spec: {"t":"bank","op":"repay","all":bool} · {"t":"car","op":"buy","id":"mwoning"} · {"t":"car","op":"sell"}
## 게임 속 가상 돈이다. 실제 금융과 잇지 않는다.


static func preview(s: GameState, spec: Dictionary) -> Dictionary:
	if str(spec.get("t", "")) == "bank":
		return _repay_preview(s, bool(spec.get("all", false)))
	if str(spec.get("op", "")) == "sell":
		return _sell_preview(s)
	return _buy_preview(s, str(spec.get("id", "")))


static func execute(s: GameState, p: Dictionary) -> Dictionary:
	match str(p["op"]):
		"repay":
			return _repay(s, p)
		"buy":
			return _buy(s, p)
	return _sell(s, p)


static func _base(s: GameState, title: String, op: String) -> Dictionary:
	var p := PreviewBase.make(s, title, "", 0, 0, 0)
	p["kind"] = "money"
	p["op"] = op
	return p


# ---------- 원금 갚기 ----------

static func _repay_preview(s: GameState, all: bool) -> Dictionary:
	var p := _base(s, "대출 원금 갚기", "repay")
	var prin := int(s.loan.get("principal", 0))
	var interest := int(round(Bank.interest_at(s, s.clock)))
	var amount := mini(prin, int(Bank.cfg()["repay_step"]))
	var with_interest := all or amount >= prin
	if with_interest:
		amount = prin
	var pay := amount + (interest if with_interest else 0)
	p["amount"] = amount
	p["cost"] = pay
	p["all"] = with_interest
	p["lines"].append(["대출 원금", "%s → %s" % [Fmt.won(prin), Fmt.won(prin - amount)]])
	p["lines"].append(["30일 이자", "%s → %s" % [Fmt.won(Bank.interest_30d(prin)), Fmt.won(Bank.interest_30d(prin - amount))]])
	if with_interest:
		p["lines"].append(["지금까지 쌓인 이자", Fmt.won(interest)])
	p["lines"].append(["갚은 뒤 현금", Fmt.won(s.cash - pay)])
	if prin <= 0:
		PreviewBase.block(p, PreviewBase.PLACE, "대출 없음", "갚을 대출이 없어.")
	p["button"] = "%s 갚기" % Fmt.won(pay)
	PreviewBase.finish(s, p)
	if prin > 0 and pay > s.cash:
		p["short"] = "현금 %s 모자람" % Fmt.won_short(pay - s.cash)   # [다 갚기] 흐린 이유(1~3편 테스트 19)
	return p


static func _repay(s: GameState, p: Dictionary) -> Dictionary:
	var amount := int(p["amount"])
	var res := {"kind": "money", "title": "대출 원금 %s 갚음" % Fmt.won(amount), "rewards": [], "lines": []}
	Bank._accrue_loan(s, s.clock)
	if bool(p["all"]):
		var interest := int(round(float(s.loan.get("accrued", 0.0))))
		Life.spend(s, interest, "대출 이자(완납 때)", "interest")
		Life.spend(s, amount, "대출 원금 완납", "repay")
		s.loan = {}
		Life.record(s, "모스은행 대출을 다 갚았다.")
		res["title"] = "대출 완납"
		(res["rewards"] as Array).append({"id": "paid_off", "text": str(Db.file("main_ui")["money3"]["paid_stamp"])})
	else:
		Life.spend(s, amount, "대출 원금 상환", "repay")
		var l := s.loan.duplicate()
		l["principal"] = int(l["principal"]) - amount
		s.loan = l
		Life.record(s, "대출 원금 %s을 갚았다. 남은 원금 %s." % [Fmt.won(amount), Fmt.won(int(l["principal"]))])
	res["lines"].append("남은 원금 %s" % Fmt.won(int(s.loan.get("principal", 0))))
	return res


# ---------- 차 ----------

static func _buy_preview(s: GameState, id: String) -> Dictionary:
	var c := Bank.car_data(id)
	var p := _base(s, "%s 사기" % c.get("name", id), "buy")
	p["car"] = id
	var price := int(c.get("price", 0))
	p["cost"] = price
	p["lines"].append(["값", Fmt.won(price)])
	p["lines"].append(["유지비", "30일마다 %s" % Fmt.won(int(c.get("upkeep", 0)))])
	p["lines"].append(["이동 시간", "45분 → %d분" % Bank.car_minutes(_driver(s), 45)])
	p["lines"].append(["팔 때 받는 값", "%s에서 쓴 유지비를 뺀 값" % Fmt.won(int(c.get("buyback", 0)))])
	p["lines"].append(["산 뒤 현금", Fmt.won(s.cash - price)])
	if c.is_empty():
		PreviewBase.block(p, PreviewBase.PLACE, "없는 차", "없는 차야.")
	elif Bank.has_car(s):
		PreviewBase.block(p, PreviewBase.PLACE, "이미 차 있음", "차는 한 대만 둘 수 있어.")
	elif s.home == "bench":
		PreviewBase.block(p, PreviewBase.PLACE, "주차 칸 없음", "벤치 생활 중에는 차를 둘 곳이 없어.")
	p["button"] = "%s 사기" % Fmt.won(price)
	return PreviewBase.finish(s, p)


## 이동 시간 예시를 보이려고 차를 가진 것처럼 본 가벼운 복사본.
static func _driver(s: GameState) -> GameState:
	var d := s.trial_copy()
	if d.home == "bench":
		d.home = "lodging"
	d.car = {"id": "x", "since": d.clock, "accrued": 0.0}
	return d


static func _buy(s: GameState, p: Dictionary) -> Dictionary:
	var c := Bank.car_data(str(p["car"]))
	Life.spend(s, int(c["price"]), "%s 구입" % c["name"], "asset")
	s.car = {"id": c["id"], "accrued": 0.0, "since": s.clock, "bought": s.clock}
	Life.record(s, ("첫 차 %s 샀다." if not s.met.has("first:car") else "%s 샀다.") % Fmt.josa(str(c["name"]), "을/를"))
	if not s.met.has("first:car"):
		s.met = s.met + ["first:car"]
	Helper.note(s, "H21")
	var txt := str(Db.file("main_ui")["money3"]["car_pop"]).replace("{차}", str(c["name"]))
	return {"kind": "money", "title": "%s 구입" % c["name"], "lines": ["유지비 30일마다 %s" % Fmt.won(int(c["upkeep"]))],
		"rewards": [{"id": "car", "text": txt}]}


static func _sell_preview(s: GameState) -> Dictionary:
	var c := Bank.car_data(str(s.car.get("id", "")))
	var p := _base(s, "%s 팔기" % c.get("name", "차"), "sell")
	var value := Bank.car_sale_value(s)
	p["value"] = value
	p["lines"].append(["받는 돈", "%s (매입가 %s - 이번 기간 유지비 %s)" % [Fmt.won(value), Fmt.won(int(c.get("buyback", 0))), Fmt.won(int(round(Bank.upkeep_at(s, s.clock))))]])
	p["lines"].append(["잃는 것", "이동 시간 단축"])
	if not Bank.has_car(s):
		PreviewBase.block(p, PreviewBase.PLACE, "차 없음", "팔 차가 없어.")
	p["button"] = "%s 받고 팔기" % Fmt.won(value)
	return PreviewBase.finish(s, p)


static func _sell(s: GameState, p: Dictionary) -> Dictionary:
	var c := Bank.car_data(str(s.car["id"]))
	var value := int(p["value"])
	s.car = {}
	Life.receive(s, value, "%s 판매" % c["name"], "refund")
	Life.record(s, "%s %s에 팔았다." % [Fmt.josa(str(c["name"]), "을/를"), Fmt.won(value)])
	return {"kind": "money", "title": "%s 판매" % c["name"], "lines": ["받은 돈 %s" % Fmt.won(value)], "rewards": []}
