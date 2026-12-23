## 자동 시뮬레이션: 전략으로 캐릭터를 며칠 돌리고 표로 보인다. 밸런스를 보기 위한 도구다.
## 같은 core 규칙을 쓰므로 웹 판과 숫자가 같다. 전략은 결정적이라 --seed는 받기만 한다.

const CliStrategies = preload("res://tools/cli_strategies.gd")
const CliScenario = preload("res://tools/cli_scenario.gd")
const CliMoneyPlan = preload("res://tools/cli_money_plan.gd")
const CliInvestPlan = preload("res://tools/cli_invest_plan.gd")
const CliShopPlan = preload("res://tools/cli_shop_plan.gd")
const CliBondPlan = preload("res://tools/cli_bond_plan.gd")
const CliLifePlan = preload("res://tools/cli_life_plan.gd")
const MAX_STEPS := 4000


static func run(o: Dictionary, out_dir: String) -> Array[String]:
	var strat := str(o["sim"])
	if not CliStrategies.NAMES.has(strat):
		return ["못 함: 전략 `%s`를 몰라. 쓸 수 있는 것: %s" % [strat, ", ".join(CliStrategies.NAMES)]]
	var scenario := str(o.get("scenario", ""))
	if scenario != "" and not CliScenario.NAMES.has(scenario):
		return ["못 함: --scenario `%s`를 몰라. 쓸 수 있는 것: %s" % [scenario, ", ".join(CliScenario.NAMES)]]
	var days := int(str(o.get("days", "30")))
	var ids: Array[String] = []
	var chars := str(o.get("chars", "all"))
	for c: Dictionary in Db.characters():
		if chars == "all" or chars.split(",").has(str(c["id"])):
			ids.append(c["id"])
	if ids.is_empty():
		return ["못 함: --chars `%s`에 맞는 캐릭터가 없어." % chars]
	CliStrategies.risky = o.has("risky")
	var results: Array = []
	var trace: Array[String] = []
	for id: String in ids:
		results.append(_one(strat, id, days, trace, o.has("trace"), scenario))
	var lines: Array[String] = []
	if strat == "invest":
		lines = CliInvestPlan.table(days, results)
	elif strat == "shop":   # 5편: 같은 캐릭터·시드로 근무만(career) 돌린 결과와 비교
		var base: Array = []
		var tr2: Array[String] = []
		for id: String in ids:
			base.append(_one("career", id, days, tr2, false, scenario))
		lines = CliShopPlan.table(days, results, base)
	elif strat == "people":   # 6편: 같은 캐릭터·시드로 근무만(career) 돌린 결과와 비교
		var base2: Array = []
		var tr3: Array[String] = []
		for id: String in ids:
			base2.append(_one("career", id, days, tr3, false, scenario))
		lines = CliBondPlan.table(days, results, base2)
	elif strat == "life":   # 7편: 자연사까지 한 인생(끝나는 시점·성적표·사진 네 장)
		lines = CliLifePlan.table(days, results)
	else:
		lines = CliMoneyPlan.table(strat, days, results) if strat.ends_with("3") else _table(strat, days, results, scenario)
	if int(str(o.get("runs", "1"))) > 1:
		lines.append("(전략이 결정적이라 --runs를 늘려도 결과가 같아 1번만 돌렸어.)")
	var f := FileAccess.open(out_dir.path_join("sim_%s%s%s.md" % [strat, "" if scenario == "" else "_" + scenario, "_risky" if o.has("risky") else ""]), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines) + "\n")
	if o.has("trace"):
		lines.append_array(trace)
	return lines


static func _one(strat: String, id: String, days: int, trace: Array[String], want_trace: bool, scenario: String = "") -> Dictionary:
	var s := Life.new_state(id)
	s.seed = absi(hash("sim:" + id))   # 근무 사건 순서를 시뮬마다 같게(결정성)
	if scenario != "":
		CliScenario.apply(scenario, s)
	CliStrategies.setup(strat, s)
	var bench_only := strat == "bench"
	var end := s.clock + days * 1440
	var r := {"id": id, "name": s.name, "start_cash": s.cash, "first_pay": "-", "indep": "-", "stuck": 0, "shifts_at_indep": "-", "cash20": "-", "bench_days": {}, "work_days": {}, "shifts": 0,
		"settle": {}, "halt": "", "steps": 0, "goal_day": "-", "day0": Fmt.day_of(s.clock) - 1,
		"regular_day": "-", "goal": "-", "bonus_total": 0, "unlock": "-", "met0": _met_set(s), "train": 0, "collapse": 0, "events": 0, "sleeps": 0}
	var settled := false
	var inv := strat == "invest"
	var clock0 := s.clock
	var max_steps := maxi(MAX_STEPS, days * 40)   # 7편 전 생애(1,800일)는 행동 수가 많다
	while s.clock < end and int(r["steps"]) < max_steps and not Ending.over(s):
		r["steps"] = int(r["steps"]) + 1
		if inv:
			for d: int in [30, 60]:
				if not r.has("inv%d" % d) and s.clock - clock0 >= d * 1440:
					r["inv%d" % d] = CliInvestPlan.snap(s)
		var t_prev := s.clock
		var h_prev := s.happy
		var spec := CliStrategies.next(strat, s)
		var res: Dictionary = {}
		if not spec.is_empty():
			res = _exec(s, spec, r, want_trace, trace)
		if res.is_empty():
			r["stuck"] = int(r["stuck"]) + 1
			var fb := CliStrategies.fallback(s, bench_only)
			if fb.is_empty() or _exec(s, fb, r, want_trace, trace).is_empty():
				r["halt"] = "더 할 수 있는 행동이 없어 %s에 멈춤" % Fmt.when(s.clock)
				break
		_happy_track(r, t_prev, h_prev, s)
		if r["regular_day"] == "-" and not s.regulars.is_empty():
			r["regular_day"] = "%d일 차" % Fmt.day_of(s.clock)
		if not s.pending_settlement.is_empty():
			if not settled:
				r["settle"] = s.pending_settlement.duplicate(true)
				settled = true
			s.pending_settlement = {}
		if r["goal_day"] == "-" and s.contract.is_empty() and s.cash >= int(CliStrategies.cheapest_monthly()["deposit"]):
			r["goal_day"] = "%d일 차" % Fmt.day_of(s.clock)
	if int(r["steps"]) >= max_steps:
		r["halt"] = "행동 %d번 상한에 걸림 (%s)" % [max_steps, Fmt.when(s.clock)]
	r["ended"] = s.ended.duplicate(true)
	if strat == "life":
		r["life"] = CliLifePlan.snap(s)
	r["net_worth"] = Bank.net_worth(s)
	r["bond_end"] = CliBondPlan.snap(s, r)
	if strat == "shop":
		r["shop_end"] = CliShopPlan.snap(s)
	if inv:
		r["inv_end"] = CliInvestPlan.snap(s)
		r["seed"] = s.seed
	r["cash"] = s.cash
	r["goal"] = Goal.text(s)
	for e: Dictionary in s.month_log:
		r["bonus_total"] = int(r["bonus_total"]) + int(e["amount"])
	var pl := PackedStringArray()
	for pk: String in s.place_counts:
		pl.append("%s %d" % [FirstMonth.place_name(pk), int(s.place_counts[pk])])
	r["places"] = ", ".join(pl) if not pl.is_empty() else "-"
	r["end"] = s.clock
	r["unpaid"] = s.unpaid
	r["refund"] = HomeBenefit.refund(s)
	r["home"] = Life.home_name(s)
	CliMoneyPlan.finish(s, r)
	r["career_log"] = s.career_log.duplicate(true)
	r["career_income"] = Career.income_recent(s, 0)
	r["employment"] = s.employment.duplicate()
	r["abil"] = s.abilities.duplicate()
	r["careers"] = s.careers.duplicate()
	if (r["settle"] as Dictionary).is_empty():
		var earned := 0
		var spent := 0
		for e: Dictionary in s.ledger:
			var amt := int(e["amount"])
			match str(e["kind"]):
				"income":
					earned += amt
				"deposit", "rent":
					pass
				_:
					spent -= amt
		r["settle"] = {"earned": earned, "spent": spent, "rent": 0, "unpaid": s.unpaid, "cash": s.cash, "number": 0}
	return r


static func _exec(s: GameState, spec: Dictionary, r: Dictionary, want_trace: bool, trace: Array[String]) -> Dictionary:
	var t0 := s.clock
	var work_day := 0
	if spec.get("t", "") == "work":
		work_day = Fmt.day_of(int(Actions.preview(s, spec).get("work_start", t0)))
	var res := Actions.execute(s, spec)
	if res.is_empty():
		return res
	CliStrategies.note(spec, res, s)
	CliMoneyPlan.note(s, res, r)
	if str(res.get("kind", "")) == "stock":
		r["inv_n"] = int(r.get("inv_n", 0)) + 1
		if not r.has("inv_first"):
			r["inv_first"] = "%d일" % Fmt.day_of(s.clock)
	if want_trace:
		trace.append("%s | %s | %s | 현금 %s · 체력 %d · 포만감 %d" % [Fmt.when(t0), str(r["name"]), str(res.get("title", "")), Fmt.won(s.cash), Fmt.stat(s.hp), Fmt.stat(s.full)])
	if res.get("first_pay", false):
		r["first_pay"] = Fmt.when(s.clock)
	_count(s, res, r)
	if res.get("kind", "") == "work":
		r["shifts"] = int(r["shifts"]) + 1
		if int(r["shifts"]) == 20:
			r["cash20"] = s.cash + int(s.contract.get("deposit", 0))   # 낸 보증금은 되돌려 더한다(Codex 표: 계약·월세 없이 20회 근무한 현금)
		(r["work_days"] as Dictionary)[work_day] = true
	if res.get("kind", "") == "contract":
		r["indep"] = "%d일 차" % Fmt.day_of(s.clock)
		r["shifts_at_indep"] = int(r["shifts"])
	if res.get("kind", "") == "sleep" and s.home == "bench":
		(r["bench_days"] as Dictionary)[Fmt.day_of(t0)] = true
	return res


## 행복을 걸린 시간으로 가중해 쌓는다(평균 행복·최저, 6편 표).
static func _happy_track(r: Dictionary, t0: int, h0: float, s: GameState) -> void:
	var dt := s.clock - t0
	if dt <= 0:
		return
	r["happy_acc"] = float(r.get("happy_acc", 0.0)) + (h0 + s.happy) / 2.0 * dt
	r["happy_min_sum"] = int(r.get("happy_min_sum", 0)) + dt
	r["happy_low"] = minf(float(r.get("happy_low", 100.0)), s.happy)
	if h0 >= s.happy_max - 0.5 and s.happy >= s.happy_max - 0.5:   # 행복 100에 붙어 있던 시간(6편 QA 후속 비교)
		r["happy_full"] = int(r.get("happy_full", 0)) + dt


## 능력 조건이 있는 공고 중 지금 채운 것의 id 사전.
static func _met_set(s: GameState) -> Dictionary:
	var d: Dictionary = {}
	for j: Dictionary in Db.jobs():
		if JobNeed.has(j) and JobNeed.met(s, j):
			d[j["id"]] = true
	return d


## 훈련·잠·쓰러짐·근무 사건 횟수와, 처음 잠긴 공고가 열린 날을 센다.
static func _count(s: GameState, res: Dictionary, r: Dictionary) -> void:
	match str(res.get("kind", "")):
		"study", "exercise", "hobby":
			r["train"] = int(r["train"]) + 1
		"sleep":
			r["sleeps"] = int(r["sleeps"]) + 1
			if res.has("sleep_bonus"):
				r["sleep_bonus"] = int(r.get("sleep_bonus", 0)) + 1
	if res.has("collapse"):
		r["collapse"] = int(r["collapse"]) + 1
	if res.has("event"):
		r["events"] = int(r["events"]) + 1
	if r["unlock"] == "-":
		for j: Dictionary in Db.jobs():
			if JobNeed.has(j) and not (r["met0"] as Dictionary).has(j["id"]) and JobNeed.met(s, j):
				r["unlock"] = "%d일 차 %s" % [Fmt.day_of(s.clock), j["title"]]
				break


static func _table(strat: String, days: int, results: Array, scenario: String = "") -> Array[String]:
	var out: Array[String] = []
	out.append("# 시뮬레이션 결과: %s 전략 · %d일 (시험값 기준, 같은 core 규칙)%s" % [strat, days, "" if scenario == "" else " · 시작 조건 " + scenario])
	out.append("")
	out.append("| 캐릭터 | 시작금 | 첫 급여 | 독립(계약) | 보증금 모임 | 근무 | 쉰 날 | 번 돈 | 쓴 돈 | 주거비 | 사용 가능 현금 | 반환 예정 보증금 | 합계 | 벤치 잠 | 막힘 | 잠 | 쓰러짐 | 근무 사건 | 훈련 | 조건 공고 첫 해금 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in results:
		var st: Dictionary = r["settle"]
		var rent := Fmt.won(int(st["rent"]))
		if int(st["unpaid"]) > 0:
			rent += " (미납 %s)" % Fmt.won(int(st["unpaid"]))
		out.append("| %s | %s | %s | %s | %s | %d회 | %d일 | %s | %s | %s | %s | %s | %s | %d일 | %d회 | %d | %d | %d | %d | %s |" % [r["name"], Fmt.won(int(r["start_cash"])), r["first_pay"], r["indep"], r["goal_day"],
			int(r["shifts"]), days - _worked(r, days), Fmt.won(int(st["earned"])), Fmt.won(int(st["spent"])), rent, Fmt.won(int(r["cash"])), Fmt.won(int(r["refund"])), Fmt.won(int(r["cash"]) + int(r["refund"])), (r["bench_days"] as Dictionary).size(), int(r["stuck"]), int(r["sleeps"]), int(r["collapse"]), int(r["events"]), int(r["train"]), r["unlock"]])
	out.append("")
	out.append("첫 달 항목(일터 단골 수당은 6회째 근무부터 +3,000원)")
	out.append("")
	out.append("| 캐릭터 | 단골 확정 | 첫 방 목표 | 단골 수당 합계 | 일터별 근무 횟수 |")
	out.append("|---|---|---|---|---|")
	for r: Dictionary in results:
		out.append("| %s | %s | %s | %s | %s |" % [r["name"], r["regular_day"], r["goal"], Fmt.won(int(r["bonus_total"])), r["places"]])
	out.append("")
	out.append("Codex 표와 맞춰 볼 값(GAME_DESIGN 첫 독립 비교: 보증금까지 근무 횟수, 20회 후 현금)")
	out.append("")
	out.append("| 캐릭터 | 독립(계약) 때 근무 횟수 | 20회 근무 직후 현금(낸 보증금 더함) |")
	out.append("|---|---|---|")
	for r: Dictionary in results:
		var c20: Variant = r["cash20"]
		out.append("| %s | %s | %s |" % [r["name"], str(r["shifts_at_indep"]) + ("회" if r["shifts_at_indep"] is int else ""), Fmt.won(int(c20)) if c20 is int else "-"])
	out.append("")
	out.append("읽는 법: 쉰 날은 일을 시작하지 않은 날 수(시뮬 기간 안). 번 돈·쓴 돈·주거비는 첫 30일 정산 보고 값(30일이 아니면 장부 합계). 쓴 돈은 생활비만(보증금 제외). 사용 가능 현금·반환 예정 보증금(미납·미정산 월세 차감 후)·합계는 시뮬 끝 시점. 보증금 모임은 가장 싼 월세 집의 보증금을 낼 현금이 처음 모인 날(이미 계약했으면 계약한 날 근처).")
	for r: Dictionary in results:
		if str(r["halt"]) != "":
			out.append("- %s: %s" % [r["name"], r["halt"]])
	if strat == "career":
		out.append_array(_career_table(results))
	return out


## career 전략 전용 표(2편 첫 직장): 입사·승진 날짜와 정규직 수입.
static func _career_table(results: Array) -> Array[String]:
	var out: Array[String] = ["", "2편 정규직(목표 진로는 시뮬 가정, 승진·입사는 조건이 되는 즉시)", "",
		"| 캐릭터 | 목표 진로 | 입사 | 첫 승진 | 둘째 승진 | 정규직 근무 | 정규직 수입 합계 | 끝 직책 | 끝 현금 |", "|---|---|---|---|---|---|---|---|---|"]
	for r: Dictionary in results:
		var day := {"hire": "-", "promote1": "-", "promote2": "-"}
		var n_up := 0
		for e: Dictionary in r["career_log"]:
			var d := "%d일 차" % (Fmt.day_of(int(e["t"])) - int(r.get("day0", 0)))
			if e["kind"] == "hire":
				day["hire"] = d
			elif e["kind"] == "promote":
				n_up += 1
				day["promote%d" % n_up] = d
		var emp: Dictionary = r["employment"]
		var cur := "-"
		if not emp.is_empty():
			cur = Career.title(Career.find(str(emp["career"])), int(emp["rank"]))
		var target := str(Career.find(str(CliStrategies.CliCareerPlan.TARGET.get(str(r["id"]), "hotel")))["titles"][0])
		out.append("| %s | %s | %s | %s | %s | %d회 | %s | %s | %s |" % [r["name"], target, day["hire"], day["promote1"], day["promote2"], int(emp.get("shifts", 0)), Fmt.won(int(r["career_income"])), cur, Fmt.won(int(r["cash"]))])
	return out


## 시뮬 기간(days일) 안에서 일을 시작한 날 수.
static func _worked(r: Dictionary, days: int) -> int:
	var n := 0
	for d: int in r["work_days"]:
		if d - int(r.get("day0", 0)) <= days:
			n += 1
	return n
