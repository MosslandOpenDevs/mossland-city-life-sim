extends RefCounted
## 3편 자동 시뮬 전략 home3(basic 알바)·career3(정규직): 일 고르기는 그 전략 그대로, 돈 결정만 더한다(시간이 안 드는 모스폰 거래, 결정적).
## 여유돈 = 현금 - (다음 정산 예상 + 생활비 여유). 여유가 되면 순서대로 한다.
##   1) 차가 없으면 뭐닝   2) 월세 집이면 햇살원룸 전세로 이사   3) 매매 집이 없으면 자기 돈이 가장 적게 드는 매매 집을 최대 대출로
##   4) 대출이 있으면 원금 100만 원씩 갚기
## 규칙은 core 미리보기만 쓰고 상태를 몰래 바꾸지 않는다. 결과는 sim_home3.md·sim_career3.md.

const KEEP := 300000   ## 생활비 여유(집밥 30일 9만 원 + 비상금). 전략의 습관이다(기획 수치 아님)
const JEONSE_HOUSE := "h02"


static func spare(s: GameState) -> int:
	return s.cash - int(Bank.next_due(s)["total"]) - KEEP


static func _ok(s: GameState, spec: Dictionary) -> bool:
	return bool(Actions.preview(s, spec).get("ok", false))


static func cheapest_sale() -> Dictionary:
	var best: Dictionary = {}
	for h: Dictionary in Db.houses():
		if h.get("sale") == null:
			continue
		var own := int(h["sale"]) - Bank.loan_limit(h)
		if best.is_empty() or own < int(best["sale"]) - Bank.loan_limit(best):
			best = h
	return best


static func pick(s: GameState) -> Dictionary:
	if s.contract.is_empty():
		return {}
	var back := int(Bank.release(s)["value"])
	var type := str(s.contract.get("type", ""))
	if not Bank.has_car(s):
		var car := {"t": "car", "op": "buy", "id": str(Bank.cars()[0]["id"])}
		if spare(s) >= int(Bank.cars()[0]["price"]) + int(Bank.cars()[0]["upkeep"]) and _ok(s, car):
			return car
	if type == "monthly":
		var j := Db.house(JEONSE_HOUSE)
		var mv := {"t": "contract", "house": JEONSE_HOUSE, "type": "jeonse"}
		if spare(s) + back >= int(j["jeonse"]) and _ok(s, mv):
			return mv
	if type != "sale":
		var h := cheapest_sale()
		var limit := Bank.loan_limit(h)
		var buy := {"t": "contract", "house": h["id"], "type": "sale", "loan": limit}
		if spare(s) + back - Bank.interest_30d(limit) >= int(h["sale"]) - limit and _ok(s, buy):
			return buy
	if Bank.has_loan(s):
		var rp := {"t": "bank", "op": "repay", "all": false}
		if spare(s) - Bank.interest_30d(int(s.loan["principal"])) >= int(Bank.cfg()["repay_step"]) and _ok(s, rp):
			return rp
	return {}


## 실행 결과를 시뮬 기록에 남긴다.
static func note(s: GameState, res: Dictionary, r: Dictionary) -> void:
	var day := "%d일" % Fmt.day_of(s.clock)
	match str(res.get("kind", "")):
		"contract":
			var t := str(s.contract.get("type", ""))
			var key := {"monthly": "room", "jeonse": "jeonse", "sale": "sale"}.get(t, "room") as String
			if not r.has(key):
				r[key] = day
		"money":
			if str(res.get("title", "")).contains("구입") and not r.has("car"):
				r["car"] = day


static func finish(s: GameState, r: Dictionary) -> void:
	var sums := {"interest": 0, "upkeep": 0, "repay": 0}
	for e: Dictionary in s.ledger:
		if sums.has(str(e["kind"])):
			sums[e["kind"]] = int(sums[e["kind"]]) - int(e["amount"])
	r["m3"] = sums
	r["principal"] = int(s.loan.get("principal", 0))
	r["net"] = Bank.net_worth(s)
	r["home3"] = "%s %s" % [Life.home_name(s), Life.type_name(str(s.contract.get("type", ""))) if not s.contract.is_empty() else ""]


static func table(strat: String, days: int, results: Array) -> Array[String]:
	var out: Array[String] = ["# 3편 시뮬: %s 전략 · %d일 (시험값, 같은 core 규칙, 가상 돈)" % [strat, days], ""]
	out.append("전략: %s + 여유돈" % ("basic(알바)" if strat == "home3" else "career(정규직 지원·승진)") + "(현금 - 다음 정산 예상 - %s)이 되면 뭐닝 → 햇살원룸 전세 이사 → 자기 돈이 가장 적은 매매 집(%s)을 최대 대출로 → 원금 100만 원씩 갚기." % [Fmt.won(KEEP), cheapest_sale().get("name", "")])
	out.append("")
	out.append("| 캐릭터 | 첫 방 | 뭐닝 | 햇살원룸 전세 | 매매+대출 | 끝 거처 | 남은 원금 | 갚은 원금 | 낸 이자 | 낸 차 유지비 | 미납 | 순자산 | 근무 | 막힘 | 쓰러짐 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in results:
		var m: Dictionary = r.get("m3", {})
		out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %d회 | %d | %d |" % [r["name"], r.get("room", "-"), r.get("car", "-"), r.get("jeonse", "-"), r.get("sale", "-"),
			r.get("home3", ""), Fmt.won(int(r.get("principal", 0))), Fmt.won(int(m.get("repay", 0))), Fmt.won(int(m.get("interest", 0))), Fmt.won(int(m.get("upkeep", 0))),
			Fmt.won(int(r.get("unpaid", 0))), Fmt.won(int(r.get("net", 0))), int(r["shifts"]), int(r["stuck"]), int(r["collapse"])])
	out.append("")
	out.append("읽는 법: 날짜는 그 일을 한 날(일 차). 순자산 = 현금 + 지금 집 정리 값 - 남는 빚 + 차 처분가. '-'는 기간 안에 못 함.")
	return out
