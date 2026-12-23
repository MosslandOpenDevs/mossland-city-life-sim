extends "res://tests/core_case_base.gd"
## 1~3편 플레이 테스트 40건 뒤 규칙 시험(notes/playtest-chapters-1-3.md, codex e9a6e0f 위임 결정).
## 근무 잔량 -6/-5/0/+1, 공부 화술·경제 +1, 계약 집 잠 +15, 목표 단계, 줄인 금액, 배고픔 이유, 집 견적, 장부 '보증금'.


func run() -> void:
	t_collapse_floor()
	t_study_flat()
	t_house_sleep()
	t_goal_stages()
	t_won_short()
	t_hunger_reason()
	t_house_quote()


func _cafe(hp_left: float) -> GameState:
	var s := Life.new_state("somi")
	s.full = 100.0
	s.hp = WorkCalc.hp_cost(s, Db.job("cafe")) + hp_left
	return s


func t_collapse_floor() -> void:
	var p := Actions.preview(_cafe(-6.0), {"t": "work", "id": "cafe"})
	ok(not p["ok"] and str(p["short"]) == "체력 부족", "잔량 -6은 막힘: " + str(p["short"]))
	p = Actions.preview(_cafe(-5.0), {"t": "work", "id": "cafe"})
	ok(p["ok"] and bool(p.get("collapse_warn", false)), "잔량 -5는 '끝나면 쓰러져'로 할 수 있음")
	p = Actions.preview(_cafe(0.0), {"t": "work", "id": "cafe"})
	ok(p["ok"] and bool(p.get("collapse_warn", false)), "잔량 0도 경고")
	p = Actions.preview(_cafe(1.0), {"t": "work", "id": "cafe"})
	ok(p["ok"] and not bool(p.get("collapse_warn", false)), "잔량 +1은 경고 없음")
	var s := _cafe(-5.0)
	var c0 := s.cash
	var r := Actions.execute(s, {"t": "work", "id": "cafe"})
	ok(r.has("collapse"), "잔량 -5 근무는 끝나고 쓰러짐")
	eq(s.cash, c0 + int(r["income"]), "쓰러져도 급여는 한 번 지급")
	ok(str(r["collapse"]["text"]).begins_with("쓰러졌다 · "), "띠에 원인(짧게): " + str(r["collapse"]["text"]))
	ok(s.records.any(func(e: Dictionary) -> bool: return str(e["text"]).begins_with("체력이 바닥나 쓰러졌어.") and str(e["text"]).contains("일 차")), "상세 기록에는 기상 날짜")
	eq(Fmt.hhmm(s.clock), "06:00", "다음 날 06시 기상")
	var z := Life.new_state("somi")
	z.hp = 0.0
	p = Actions.preview(z, {"t": "work", "id": "cafe"})
	ok(not p["ok"] and str(p["short"]) == "체력 0", "시작 체력 0은 막힘")


func t_study_flat() -> void:
	var s := Life.new_state("somi")
	s.location = "lodging"
	var p := Actions.preview(s, {"t": "act", "id": "study"})
	var g: Dictionary = p.get("grow", {})
	ok(absf(float(g.get("지력", 0.0)) - 0.35) < 1e-6, "소미 공부 지력 +0.35 (%s)" % str(g))
	ok(absf(float(g.get("화술", 0.0)) - 1.0) < 1e-6 and absf(float(g.get("경제", 0.0)) - 1.0) < 1e-6, "공부에 화술·경제 각 +1")
	eq(JobNeed.ab("체력"), "근력", "능력 '체력'은 근력으로 보인다")


func t_house_sleep() -> void:
	var a := Life.new_state("somi")
	a.last_wake = -1000000
	a.hp = 10.0
	Actions.execute(a, {"t": "act", "id": "sleep"})
	var b := Life.new_state("somi")
	b.last_wake = -1000000
	b.hp = 10.0
	b.cash = 5000000
	Actions.execute(b, {"t": "contract", "house": "h01", "type": "monthly"})
	ok(b.location == b.home, "숙소 안에서 계약하면 새 집에 있다")
	Actions.execute(b, {"t": "act", "id": "sleep"})
	ok(b.hp - a.hp > 14.9, "계약 집 잠은 +15 더 (%.1f vs %.1f)" % [b.hp, a.hp])
	var e: Dictionary = b.ledger.filter(func(x: Dictionary) -> bool: return int(x["amount"]) < 0 and str(x["text"]).contains("반지하"))[0]
	ok(str(e["text"]).ends_with("보증금"), "장부에 보증금: " + str(e["text"]))


func t_goal_stages() -> void:
	var s := Life.new_state("somi")
	eq(Goal.stage(s), "room", "계약 전은 첫 방")
	s.cash = 5000000
	Actions.execute(s, {"t": "contract", "house": "h01", "type": "monthly"})
	eq(Goal.text(s), "첫 정규직", "계약 뒤 미취업은 첫 정규직")
	ok(not Goal.has_bar(s), "첫 정규직은 막대 없음")
	s.employment = {"career": "hotel", "rank": 0, "since": s.clock, "shifts": 0}
	ok(Goal.text(s).begins_with("첫 승진 · 직군 경력 "), "재직하면 첫 승진: " + Goal.text(s))
	s.careers["서비스"] = 160 * 60
	s.abilities["화술"] = 40.0
	eq(Goal.text(s), "첫 승진 가능", "둘 다 채우면 첫 승진 가능")
	s.employment = {"career": "hotel", "rank": 1, "since": s.clock, "shifts": 0}
	ok(Goal.text(s).begins_with("다음 정산") , "승진 뒤 다음 정산: " + Goal.text(s))
	s.employment = {}
	s.career_log = [{"t": s.clock, "kind": "promote", "career": "hotel", "rank": 1, "text": ""}]
	eq(Goal.stage(s), "settle", "퇴사해도 첫 승진 이력 유지")


func t_won_short() -> void:
	eq(Fmt.won_short(550000), "55만 원", "100만 미만은 그대로")
	eq(Fmt.won_short(10956944), "1,095만 원", "1,095만")
	eq(Fmt.won_short(120000000), "1.2억 원", "1.2억")
	eq(Fmt.won_short(1000000000), "10억 원", "10억")


func t_hunger_reason() -> void:
	var s := Life.new_state("somi")
	s.full = 0.0
	eq(str(Actions.preview(s, {"t": "work", "id": "cafe"})["short"]), "배고픔", "지금 배고프면 배고픔")
	s.full = 25.0
	var p := Actions.preview(s, {"t": "work", "id": "cafe"})
	ok(not p["ok"] and str(p["short"]).ends_with("배고파져"), "가는 동안·근무 중 배고파짐은 따로: " + str(p["short"]))


func t_house_quote() -> void:
	var s := Life.new_state("somi")
	s.cash = 20000000
	var h := Db.house("h03")
	var lim := Bank.loan_limit(h)
	eq(ContractCalc.own_need(s, h, "sale"), int(h["sale"]), "대출을 고르지 않으면 자기 돈 = 집값")
	eq(ContractCalc.own_need(s, h, "sale", lim), int(h["sale"]) - lim, "고른 대출만큼 자기 돈이 준다")
	eq(ContractCalc.own_need(s, h, "sale", lim * 2), int(h["sale"]) - lim, "대출은 한도까지만")
	eq(ContractCalc.short_of(s, h, "sale", lim), maxi(0, int(h["sale"]) - lim - s.cash), "부족액 = 자기 돈 - 가용액")
	s.cash = 5000000
	Actions.execute(s, {"t": "contract", "house": "h01", "type": "monthly"})
	var back := int(Bank.release(s)["value"])
	eq(ContractCalc.usable(s), s.cash + back, "가용액 = 현금 + 지금 집 정리금")
	var p := Actions.preview(s, {"t": "contract", "house": "h03", "type": "sale", "loan": lim})
	eq(ContractCalc.short_of(s, h, "sale", lim) > 0, not p["ok"], "상세 견적과 확인창이 같은 판단")
