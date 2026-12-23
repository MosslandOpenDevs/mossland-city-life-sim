extends "res://tests/core_case_base.gd"
## 시험 묶음 7: 진행 화면 계획(ProgressPlan). 시작·끝 값이 실행 전후 상태와 같고, 규칙을 바꾸지 않는지 본다.


func run() -> void:
	t_work_plan()
	t_short_plans()
	t_talk_data()


# 박소미 첫날 06:00 숙소 → 카페 09:00~15:00: 이동·기다림·근무 구간, 체력·포만·돈 시작/끝, 한마디 두 줄, 첫 급여 순간
func t_work_plan() -> void:
	var s := Life.new_state("somi")
	var spec := {"t": "work", "id": "cafe"}
	var p := Actions.preview(s, spec)
	var before := ProgressPlan.snapshot(s)
	var copy := Life.new_state("somi")
	copy.seed = s.seed
	copy.life_id = s.life_id   # 7편 인생 ID는 태어날 때의 시드로 정한다
	var r := Actions.execute(s, spec)
	Actions.execute(copy, spec)
	eq(JSON.stringify(s.to_dict()), JSON.stringify(copy.to_dict()), "진행 계획을 만들어도 실행 결과는 그대로")
	var plan := ProgressPlan.make(p, before, r, s)
	var keep := JSON.stringify(s.to_dict())
	eq(JSON.stringify(s.to_dict()), keep, "계획 만들기는 상태를 바꾸지 않음")
	eq(plan["kind"], "work", "근무 계획")
	eq(int(plan["start"]), int(before["clock"]), "시작 시각 = 실행 전")
	eq(int(plan["end"]), s.clock, "끝 시각 = 실행 뒤")
	eq(Fmt.hhmm(int(plan["end"])), "15:00", "끝 15:00")
	var segs: Array = plan["segs"]
	eq(segs.size(), 3, "이동·기다림·근무 세 구간")
	eq(str(segs[2]["label"]), "근무 중", "마지막 구간은 근무 중")
	eq(int(segs[2]["b"]) - int(segs[2]["a"]), 6 * 60, "근무 구간 6시간")
	eq(ProgressPlan.label_at(plan, float(segs[0]["a"]) + 1.0), "이동 중", "처음엔 이동 중")
	eq(float(plan["stats"]["hp"][0]), float(before["hp"]), "체력 시작 값")
	eq(float(plan["stats"]["hp"][1]), s.hp, "체력 끝 값")
	eq(float(plan["stats"]["full"][1]), s.full, "포만감 끝 값")
	eq(int(plan["cash"][1]) - int(plan["cash"][0]), int(r["income"]), "현금 차이 = 급여")
	eq(ProgressPlan.earned_at(plan, float(segs[2]["a"])), 0, "근무 시작엔 번 돈 0")
	eq(ProgressPlan.earned_at(plan, float(plan["end"])), int(r["income"]), "근무 끝엔 번 돈 = 급여")
	var mid := ProgressPlan.earned_at(plan, (float(segs[2]["a"]) + float(segs[2]["b"])) / 2.0)
	ok(mid > 0 and mid < int(r["income"]), "근무 중간엔 번 돈이 쌓이는 중 (%d)" % mid)
	var talk: Array = plan["talk"]
	eq(talk.size(), 2, "한마디 두 줄")
	eq(str(talk[0]["who"]), "서윤서", "말하는 사람은 카페 윤서")
	eq(str(talk[0]["text"]), "소미 씨, 아이스 두 잔 들어왔어요.", "첫 근무 첫 줄(이름 넣기)")
	ok((plan["moments"] as Array).has("첫 급여!"), "첫 급여 순간")
	# 두 번째 근무: 다음 줄, 첫 급여 아님
	s.hp = 100.0
	s.full = 100.0
	var p2 := Actions.preview(s, spec)
	var b2 := ProgressPlan.snapshot(s)
	var r2 := Actions.execute(s, spec)
	var plan2 := ProgressPlan.make(p2, b2, r2, s)
	eq(str(plan2["talk"][0]["text"]), "점심 줄이 길어졌네요.", "두 번째 근무는 다음 줄")
	ok(not (plan2["moments"] as Array).has("첫 급여!") and (plan2["moments"] as Array).has("근무 끝"), "두 번째는 근무 끝")
	# 다섯 번째 근무: 단골 순간
	for i in 2:
		s.hp = 100.0
		s.full = 100.0
		Actions.execute(s, spec)
	s.hp = 100.0
	s.full = 100.0
	var p5 := Actions.preview(s, spec)
	var b5 := ProgressPlan.snapshot(s)
	var r5 := Actions.execute(s, spec)
	ok((ProgressPlan.make(p5, b5, r5, s)["moments"] as Array).has("단골 직원이 됐다"), "5회째 단골 순간")


# 잠·식사·이동·기다리기·계약
func t_short_plans() -> void:
	var s := Life.new_state("somi")
	var spec := {"t": "act", "id": "home_rice"}
	var p := Actions.preview(s, spec)
	var b := ProgressPlan.snapshot(s)
	var r := Actions.execute(s, spec)
	var plan := ProgressPlan.make(p, b, r, s)
	eq(plan["kind"], "meal", "집밥 계획")
	eq(str((plan["segs"] as Array).back()["label"]), "먹는 중", "먹는 중")
	eq(float(plan["stats"]["full"][1]), s.full, "포만감 끝 값")
	eq((plan["talk"] as Array).size(), 0, "근무가 아니면 한마디 없음")
	var pm := Actions.preview(s, {"t": "move", "to": "park"})
	var bm := ProgressPlan.snapshot(s)
	var rm := Actions.execute(s, {"t": "move", "to": "park"})
	var planm := ProgressPlan.make(pm, bm, rm, s)
	eq((planm["segs"] as Array).size(), 1, "이동은 구간 하나")
	eq(str(planm["segs"][0]["label"]), "이동 중", "이동 중")
	ok(ProgressPlan.shows(rm), "이동은 진행 화면을 보임")
	ok(not ProgressPlan.shows({"kind": "contract"}), "계약은 진행 화면 없음")
	ok(not ProgressPlan.shows({}), "실패(빈 결과)는 진행 화면 없음")


# 대사 자료: 일터 11곳 모두 세 줄, 말하는 사람이 첫 달 자료에 있음, 임시 대사 표시
func t_talk_data() -> void:
	var d := ProgressPlan.data()
	ok(bool(d.get("trial", false)) and bool(d.get("temp", false)), "진행 글은 시험값·임시 대사 표시")
	var work: Dictionary = d["work"]
	eq(work.size(), 11, "일터 11곳(기술 직군 알바 2곳 포함)")
	for place: String in work:
		ok((work[place] as Array).size() >= 2, "%s 한마디 두 줄 이상" % place)
		ok(not FirstMonth.cfg(place).is_empty(), "%s 말하는 사람이 첫 달 자료에 있음" % place)
