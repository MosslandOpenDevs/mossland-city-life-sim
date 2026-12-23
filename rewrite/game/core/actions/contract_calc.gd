class_name ContractCalc
## 집 계약 미리보기와 실행. 계약은 시간이 흐르지 않는다(모스폰 돈 탭에서 한다).
## 3편: 이미 집이 있으면 이사(지금 집 정리 + 새 계약을 함께, SCREEN_PLAN 16), 매매는 모스은행 주택담보대출(spec "loan" 원)을 쓸 수 있다.
## 모자라면 실행하지 않고 원래 집을 그대로 둔다.


## 자기 돈 = 새 목돈 − 고른 대출(매매만, 미선택 0). 집 상세·비슷한 집·확인창이 같은 견적을 쓴다(SCREEN_PLAN 1~3편 테스트 6·7·10).
static func own_need(s: GameState, h: Dictionary, type: String, loan: int = 0) -> int:
	var lump := Life.need_for(h, type)
	return maxi(0, lump - _loan(h, type, loan))


## 가용액 = 현금 + 기존 집 순정리금(SCREEN_PLAN 1~3편 테스트 6·7·10).
static func usable(s: GameState) -> int:
	return s.cash + (int(Bank.release(s)["value"]) if not s.contract.is_empty() else 0)


## 모자란 돈 = max(0, 자기 돈 − 가용액)(0이면 충분). loan은 고른 대출(매매만, 한도 안, 미선택 0).
static func short_of(s: GameState, h: Dictionary, type: String, loan: int = 0) -> int:
	return maxi(0, own_need(s, h, type, loan) - usable(s))


static func _loan(h: Dictionary, type: String, loan: int) -> int:
	return clampi(loan, 0, Bank.loan_limit(h)) if type == "sale" else 0


static func preview(s: GameState, house_id: String, type: String, loan: int = 0) -> Dictionary:
	var h := Db.house(house_id)
	var lump := Life.need_for(h, type)
	loan = clampi(loan, 0, Bank.loan_limit(h)) if type == "sale" else 0
	var moving := not s.contract.is_empty()
	var rel := Bank.release(s) if moving else {"value": 0, "owed_left": 0}
	var back := int(rel["value"])
	var pay := lump - loan - back   # 이번에 현금에서 나가는 돈(음수면 남는 돈이 들어온다)
	var verb := "이사" if moving else "계약"
	var p := PreviewBase.make(s, "%s %s %s" % [h.get("name", ""), Life.type_name(type), verb], "", 0, 0, 0)
	p["kind"] = "contract"
	p["house"] = house_id
	p["type"] = type
	p["loan"] = loan
	p["cost"] = maxi(0, pay)
	p["back"] = back
	p["moving"] = moving
	var what := {"monthly": "보증금", "jeonse": "전세금", "sale": "집값"}.get(type, "계약금") as String
	p["lines"].append([what, Fmt.won(lump)])
	if loan > 0:
		p["lines"].append(["대출(모스은행)", Fmt.won(loan)])
		p["lines"].append(["대출 이자", "30일마다 %s" % Fmt.won(Bank.interest_30d(loan))])
	if moving:
		var old := Db.house(str(s.contract["house"]))
		p["lines"].append(["%s 정리" % old.get("name", ""), "+%s" % Fmt.won(back)])
		if int(rel.get("fee", 0)) > 0:
			p["lines"].append(["매도 수수료", "-%s" % Fmt.won(int(rel["fee"]))])
		if Bank.has_loan(s):
			p["notes"].append("지금 집은 기준가로 은행에 넘기고 대출 원금과 이자를 먼저 갚아.")
		if int(rel["owed_left"]) > 0:
			p["notes"].append("못 갚은 %s은 미납으로 남아." % Fmt.won(int(rel["owed_left"])))
	p["lines"].append(["계약 후 현금", Fmt.won(s.cash - pay)])
	if type == "monthly":
		var period := Life.rent_period(h)
		var first := int(round(period * float(s.next_settle - s.clock) / Bank.period_min()))
		p["lines"].append(["월세", "30일마다 %s" % Fmt.won(period)])
		p["lines"].append(["첫 청구일 (산 기간만큼)", "%s · %s" % [Fmt.when(s.next_settle), Fmt.won(first)]])
	else:
		p["lines"].append(["월세", "없음"])
	if s.home == "lodging":
		p["lines"].append(["무료 숙소", "남은 %d일은 사라져 · 바로 입주" % Life.lodging_days_left(s)])   # 손해를 함께 보인다(DECISIONS 1~3편 테스트 3)
	if moving and str(s.contract["house"]) == house_id:
		PreviewBase.block(p, PreviewBase.PLACE, "지금 사는 집", "지금 사는 집이야.")
	p["button"] = "%s %s 내고 %s" % [what, Fmt.won(lump), verb]
	return PreviewBase.finish(s, p)


static func execute(s: GameState, p: Dictionary) -> Dictionary:
	var h := Db.house(str(p["house"]))
	var type: String = p["type"]
	var loan := int(p.get("loan", 0))
	var lump := Life.need_for(h, type)
	var moving := bool(p.get("moving", false))
	var res := {"kind": "contract", "title": "%s %s" % [h["name"], "이사 완료" if moving else "계약 완료"], "rewards": [], "lines": []}
	var was_inside := Life.at_home(s) and s.home != "bench"   # 옛 거처(숙소·집) 안에서 계약하면 짐과 함께 새 집으로 옮겨 간다
	if moving:
		var back := Bank.close_home(s)
		res["lines"].append("지금 집 정리 · 돌려받은 돈 %s" % Fmt.won(back))
		Helper.note(s, "H22")
	var what := {"monthly": "보증금", "jeonse": "전세금"}.get(type, "집값") as String   # 장부에는 '월세'가 아니라 낸 목돈의 이름
	Life.spend(s, lump - loan, "%s %s" % [h["name"], what], "deposit" if type != "sale" else "asset")
	s.contract = {"house": h["id"], "type": type, "start": s.clock, "deposit": lump if type != "sale" else 0,
		"price": lump if type == "sale" else 0, "rent_period": Life.rent_period(h) if type == "monthly" else 0}
	s.home = "house:" + str(h["id"])
	if was_inside:
		s.location = s.home
	if s.goal_house == str(h["id"]):
		s.goal_house = ""
	Life.record(s, "%s: %s %s (%s)." % ["이사" if moving else "첫 집 계약", h["name"], Life.type_name(type), Fmt.won(lump)])
	res["lines"].append("%s · %s %s" % [Life.type_name(type), {"monthly": "보증금", "jeonse": "전세금"}.get(type, "집값"), Fmt.won(lump)])
	if loan > 0:
		s.loan = {"house": h["id"], "principal": loan, "accrued": 0.0, "since": s.clock}
		Life.ledger(s, "loan", loan, "모스은행 주택담보대출")   # 대출금은 매도인에게 바로 가서 현금은 그대로(장부 표시만)
		Life.ledger(s, "loan", -loan, "%s 대금으로 지급" % h["name"])
		Life.record(s, "모스은행 주택담보대출 %s 승인. 30일 이자 %s." % [Fmt.won(loan), Fmt.won(Bank.interest_30d(loan))])
		res["lines"].append("대출 %s · 30일 이자 %s" % [Fmt.won(loan), Fmt.won(Bank.interest_30d(loan))])
		(res["rewards"] as Array).append({"id": "loan", "text": str(Db.file("main_ui")["money3"]["loan_stamp"])})
		Helper.note(s, "H20")
	var first := not Goal.done(s)
	Goal.on_contract(s, res)
	if not first:
		(res["rewards"] as Array).append({"id": "house", "text": str(Db.file("main_ui")["money3"]["house_pop"])})
	return res
