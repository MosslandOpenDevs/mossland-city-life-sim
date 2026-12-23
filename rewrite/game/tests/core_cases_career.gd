extends "res://tests/core_case_base.gd"
## 시험 묶음 9: 2편 첫 직장(정규직) 규칙(SCREEN_PLAN 6절 2편 확인표, GAME_DESIGN 4단계 2차 호텔 진로 표).
## □ 기존 저장에서 경력 복원 □ 미달 사유와 훈련 연결 □ 이직 취소·성공 후 경력 보존 □ 일터 사건 재열람 무보상


func run() -> void:
	t_data()
	t_gate_and_conditions()
	t_hire_and_work()
	t_promote()
	t_switch_and_cancel()
	t_quit_keeps_career()
	t_old_save()
	t_card_and_cells()
	t_tech_and_listing()


func _ready_state(id: String, group: String, hours: int) -> GameState:
	var s := Life.new_state(id)
	s.contract = {"house": "h17", "type": "monthly", "start": s.clock, "deposit": 1680000, "rent_period": 280000}
	s.home = "house:h17"
	s.careers[group] = hours * 60
	return s


func _apply(cid: String) -> Dictionary:
	return {"t": "career", "op": "apply", "career": cid}


func t_data() -> void:
	eq(Career.list().size(), 16, "진로 16개")
	var groups: Dictionary = {}
	for c: Dictionary in Career.list():
		groups[c["group"]] = true
		eq((c["titles"] as Array).size(), 3, "%s 직책 3단계" % c["id"])
		ok(not Db.place(str(c["place"])).is_empty(), "%s 일터가 장소 목록에 있음" % c["id"])
		ok(Career.job(Career.job_id(str(c["id"]), 2)).get("reg", false), "%s 근무 공고가 만들어짐" % c["id"])
	eq(groups.size(), 8, "8직군")
	eq([int(Career.tier(0)["pay"]), int(Career.tier(1)["pay"]), int(Career.tier(2)["pay"])], [20 * MAN, 28 * MAN, 40 * MAN], "호텔 표 회당 20·28·40만")
	eq([int(Career.tier(0)["need_ability"]), int(Career.tier(1)["need_ability"]), int(Career.tier(2)["need_ability"])], [30, 40, 70], "화술 30·40·70(첫 승진 40, 1~3편 테스트 위임)")
	eq([int(Career.tier(0)["need_hours"]), int(Career.tier(1)["need_hours"]), int(Career.tier(2)["need_hours"])], [60, 160, 1200], "경력 60·160·1,200시간")
	eq(Career.recruiting().size(), 3, "신규 모집은 대표 3곳")
	ok(bool(Career.data().get("trial", false)), "정규직 자료는 시험값 표시")


func t_gate_and_conditions() -> void:
	var s := Life.new_state("somi")
	ok(not Career.open(s), "첫날은 정규직이 안 열림")
	var p := Actions.preview(s, _apply("hotel"))
	ok(not p["ok"] and p["short"] == "아직 안 열림", "안 열렸을 때 지원 불가: " + str(p["short"]))
	s.last_settle += Life.DAY * 30
	ok(Career.open(s), "첫 정산 뒤 열림")
	p = Actions.preview(s, _apply("hotel"))
	ok(not p["ok"] and str(p["short"]).contains("호텔") == false and str(p["short"]).contains("경력"), "경력 부족 이유: " + str(p["short"]))
	s.careers["서비스"] = 60 * 60
	ok(Actions.preview(s, _apply("hotel"))["ok"], "화술 30·경력 60시간이면 지원 가능(소미 화술 30)")
	s.careers["서비스"] = 60 * 60 - 1
	ok(not Actions.preview(s, _apply("hotel"))["ok"], "경력 1분 모자라면 불가")
	var d := Life.new_state("dogyeom")
	d.last_settle += Life.DAY * 30
	d.careers["사무"] = 6000 * 60
	var q := Actions.preview(d, _apply("office"))
	ok(not q["ok"] and q["short"] == "모집 안 함", "대표 3곳 밖은 모집 안 함: " + str(q["short"]))
	d.careers["유통"] = 6000 * 60
	d.abilities["경제"] = 30.0
	q = Actions.preview(d, _apply("mart"))
	ok(q["ok"], "도겸 경제 30이면 마트 가능")
	d.abilities["경제"] = 29.99
	q = Actions.preview(d, _apply("mart"))
	ok(not q["ok"] and q["short"] == "경제 30 필요", "능력 미달 이유 칸 글: " + str(q["short"]))
	d.abilities["지력"] = 29.99
	var adv := Career.advice(d, Career.find("office"), 0)
	eq(adv["act"], "study", "부족한 지력은 공부로 연결")
	var before := JSON.stringify(s.to_dict())
	Actions.preview(s, _apply("hotel"))
	eq(JSON.stringify(s.to_dict()), before, "미리보기는 상태를 안 바꿈")


func t_hire_and_work() -> void:
	var s := _ready_state("somi", "서비스", 60)
	var r := Actions.execute(s, _apply("hotel"))
	eq(r["kind"], "career", "지원 결과 종류")
	ok(str(r["title"]).contains("호텔 프런트 직원"), "합격 제목: " + str(r["title"]))
	eq(Career.current_title(s), "호텔 프런트 직원", "입사")
	eq(s.career_log.size(), 1, "직장 기록 1건")
	ok(s.records.back()["text"].contains("입사"), "기록에 입사")
	eq(s.clock, 360, "지원은 시간이 안 걸림")
	var w := Actions.preview(s, Career.work_spec(s))
	ok(w["ok"], "출근 가능: " + str(w["reasons"]))
	eq(int(w["income"]), 200000, "회당 20만")
	eq(int(w["busy"]), 8 * 60, "8시간 근무")
	var s2 := Life.new_state("somi")
	ok(not Actions.preview(s2, {"t": "work", "id": "reg_hotel_0"})["ok"], "재직이 아니면 정규직 근무 불가")
	var cash := s.cash
	var gain := WorkCalc.gain(s, Career.job("reg_hotel_0"))
	ok(absf(gain - 0.06 * 8 * Traits.mult(s, "work_gain_mult", ["service"])) < 0.0001, "첫 10회 시간당 0.06 x 8시간(소미 성장 배율 포함) = %s" % gain)
	var res := Actions.execute(s, Career.work_spec(s))
	eq(s.cash - cash, 200000, "근무하면 20만 원")
	eq(int(s.employment["shifts"]), 1, "재직 근무 1회")
	ok(float(s.abilities["화술"]) > 30.0, "화술이 오름(시간당 0.06 x 8시간)")
	ok(absf(float(s.abilities["화술"]) - 30.0 - gain) < 0.0001, "근무 뒤 화술 +%s" % gain)
	eq(int(s.careers["서비스"]), 60 * 60 + 8 * 60, "서비스 경력 8시간 더")
	ok(s.place_counts.get("hotel", 0) == 0 and s.regulars.is_empty(), "정규직 근무는 단골 횟수에 안 셈(재열람 무보상)")
	ok(not (res.get("memory", {}) as Dictionary).has("line"), "정규직 근무에 일터 기억 대사 없음")
	eq(Career.income_recent(s), 200000, "최근 30일 정규직 수입 20만")


func t_promote() -> void:
	var s := _ready_state("somi", "서비스", 60)
	Actions.execute(s, _apply("hotel"))
	var p := Actions.preview(s, {"t": "career", "op": "promote"})
	ok(not p["ok"] and not Career.can_promote(s), "승진 조건 미달")
	s.abilities["화술"] = 50.0
	s.careers["서비스"] = 480 * 60
	ok(Career.can_promote(s), "화술 50·경력 480시간이면 승진 가능")
	var shifts := int(s.employment["shifts"])
	var r := Actions.execute(s, {"t": "career", "op": "promote"})
	ok(str(r["title"]).contains("객실팀장"), "승진 제목: " + str(r["title"]))
	eq(Career.rank(s), 1, "직책 1")
	eq(int(Actions.preview(s, Career.work_spec(s))["income"]), 280000, "객실팀장 회당 28만")
	eq(int(s.employment["shifts"]), shifts, "승진해도 근무 횟수 유지")
	s.abilities["화술"] = 70.0
	s.careers["서비스"] = 1200 * 60
	Actions.execute(s, {"t": "career", "op": "promote"})
	eq(Career.current_title(s), "호텔 총지배인", "총지배인")
	ok(not Actions.preview(s, {"t": "career", "op": "promote"})["ok"], "최고 직책에서 승진 불가")
	eq(s.career_log.size(), 3, "기록 3건")


func t_switch_and_cancel() -> void:
	var s := _ready_state("somi", "서비스", 60)
	Actions.execute(s, _apply("hotel"))
	s.abilities["경제"] = 30.0
	s.careers["유통"] = 60 * 60
	var snap := JSON.stringify(s.to_dict())
	var p := Actions.preview(s, _apply("mart"))
	ok(p["ok"] and (p["notes"] as Array).size() >= 2, "이직 비교 줄이 있음: " + str(p["notes"]))
	eq(JSON.stringify(s.to_dict()), snap, "이직 취소(미리보기만)는 상태 그대로")
	ok(not Actions.preview(s, _apply("hotel"))["ok"], "지금 일하는 곳에는 다시 못 지원")
	var careers_before: Dictionary = s.careers.duplicate()
	var ab_before: Dictionary = s.abilities.duplicate()
	var r := Actions.execute(s, _apply("mart"))
	ok(str(r["title"]).begins_with("이직"), "이직 제목: " + str(r["title"]))
	eq(Career.current_title(s), Career.title(Career.find("mart"), 0), "새 직장 첫 직책부터")
	eq(s.careers, careers_before, "이직해도 경력 그대로")
	eq(s.abilities, ab_before, "이직해도 능력 그대로")
	eq(str(s.career_log.back()["kind"]), "switch", "이직 기록")


func t_quit_keeps_career() -> void:
	var s := _ready_state("somi", "서비스", 60)
	Actions.execute(s, _apply("hotel"))
	var careers: Dictionary = s.careers.duplicate()
	Actions.execute(s, {"t": "career", "op": "quit"})
	ok(not Career.employed(s), "퇴사")
	eq(s.careers, careers, "퇴사해도 경력 그대로")
	ok(not Actions.preview(s, {"t": "career", "op": "quit"})["ok"], "무직이면 퇴사 불가")
	ok(Career.open(s), "한 번 열리면 계속 열림(직장 기록)")


func t_old_save() -> void:
	var s := _ready_state("somi", "서비스", 60)
	var d := s.to_dict()
	for k: String in ["employment", "career_log", "tips_seen"]:
		d.erase(k)
	var o := GameState.from_dict(JSON.parse_string(JSON.stringify(d)))
	ok(o.employment.is_empty() and o.career_log.is_empty(), "옛 저장은 무직으로 열림")
	eq(int(o.careers["서비스"]), 3600, "옛 저장의 경력이 그대로(지원 조건에 쓰임)")
	ok(Actions.preview(o, _apply("hotel"))["ok"], "옛 저장에서 바로 지원 가능")
	Actions.execute(o, _apply("hotel"))
	var n := GameState.from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
	eq(Career.current_title(n), "호텔 프런트 직원", "새 저장 왕복")
	eq(typeof(n.employment["rank"]), TYPE_INT, "직책 번호가 정수로 돌아옴")


func t_card_and_cells() -> void:
	var s := Life.new_state("somi")
	eq(CareerMenu.cells(s).size(), 0, "안 열렸으면 일터 칸 없음")
	s = _ready_state("somi", "서비스", 60)
	s.clock = 8 * 60 + 1440
	s.location = "hotel"
	var cells := PlaceMenu.bottom_actions(s)
	eq(cells[0]["label"], "지원하기", "일터에서 첫 칸은 지원하기")
	ok(cells.size() <= 4, "밖은 현장 3칸 이하 + 집으로")
	Actions.execute(s, _apply("hotel"))
	cells = PlaceMenu.bottom_actions(s)
	eq(_labels(cells), ["근무하기", "승진 신청", "집으로"], "재직 중 일터 칸(현장 + 집으로)")
	ok(not cells[1]["ok"] and str(cells[1]["why"]) != "", "승진 칸은 미달이면 흐리고 이유")
	ok(Career.tip_pending(s), "열린 뒤 안내가 아직 안 읽힘")
	Career.mark_tip(s)
	ok(not Career.tip_pending(s), "읽으면 점 없음")
	ok(not ProgressPlan.shows({"kind": "career"}), "지원·승진은 진행 화면 없이 끝남")


func _labels(a: Array) -> Array:
	var out: Array = []
	for b: Dictionary in a:
		out.append(str(b["label"]))
	return out


func t_tech_and_listing() -> void:
	var groups: Dictionary = {}
	for j: Dictionary in Db.jobs():
		groups[j["career"]] = true
	for c: Dictionary in Career.list():
		ok(groups.has(c["group"]), "%s 직군 경력을 쌓을 알바가 있음" % c["group"])
	for j: Dictionary in Db.jobs():
		ok(not str(j["id"]).begins_with(Career.PREFIX), "알바 목록에 정규직 공고가 섞이지 않음")
