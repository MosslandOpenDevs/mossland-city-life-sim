extends "res://tests/core_case_base.gd"
## 시험 묶음 13: 6편 QA 후속(GAME_DESIGN 2026-12-22 '6 인연과 휴일'·'6편 휴일 선택과 기록', DECISIONS 6편 두 절, data/bonds.json 시험값).
## 행복 06시 자연 감소·수면 보너스·해변 재방문 요금·연락처 여덟 명과 사진 산책 동행·24시간 코스·쓰러짐 확인창과 기록·행복 표기·안내 한 줄.

const DAY := 1440


func run() -> void:
	t_drop_steps()
	t_decay_flow()
	t_decay_course()
	t_max_note()
	t_sleep_bonus()
	t_beach_again()
	t_contacts_eight()
	t_photo_mates()
	t_any_hour()
	t_collapse_confirm()
	t_last_done()
	t_misc()


func _life() -> GameState:
	var s := Life.new_state("narae")
	s.seed = 777
	s.cash = 800000
	return s


func _go(s: GameState, cid: String, with: String = "") -> Dictionary:
	return Actions.execute(s, {"t": "bond", "op": "go", "course": cid, "with": with})


func _pv(s: GameState, cid: String, with: String = "") -> Dictionary:
	return Actions.preview(s, {"t": "bond", "op": "go", "course": cid, "with": with})


func _line(p: Dictionary, label: String) -> String:
	for ln: Array in p["lines"]:
		if str(ln[0]) == label:
			return str(ln[1])
	return ""


func t_drop_steps() -> void:
	var want := {100.0: 98.0, 80.0: 78.0, 79.0: 78.0, 62.0: 61.0, 61.0: 60.0, 60.0: 60.0, 40.0: 40.0}   # 2026-12-22 완화 −2/−1
	for h: float in want:
		eq(Happy.drop(h), want[h], "06시 한 번 감소 %d → %d" % [int(h), int(want[h])])
	eq(Happy.next_tick(2 * DAY + 5 * 60), 2 * DAY + 6 * 60, "05시 다음 06시는 같은 날")
	eq(Happy.next_tick(2 * DAY + 6 * 60), 3 * DAY + 6 * 60, "06시 정각 다음은 다음 날")


func t_decay_flow() -> void:
	var s := _life()
	s.happy = 87.0
	s.clock = 2 * DAY + 5 * 60
	s.hp = 10.0
	var p := Actions.preview(s, {"t": "act", "id": "rest"})
	eq(float(p.get("happy_drop", -1.0)), 0.0, "사람 탭이 열리기 전에는 06시 감소 없음")
	s.regulars = {"cafe": s.clock}
	Happy.sync(s)
	eq(s.happy_tick, 2 * DAY + 6 * 60, "열린 뒤 처음 맞는 06시부터")
	s.hp = 10.0
	Actions.execute(s, {"t": "act", "id": "rest"})
	eq(s.happy, 85.0, "06시를 지나면 80 이상은 −2(87 → 85)")
	eq(s.happy_tick, 3 * DAY + 6 * 60, "다음 감소는 다음 날 06시")
	s.hp = 10.0
	Actions.execute(s, {"t": "act", "id": "rest"})
	eq(s.happy, 85.0, "같은 날에는 한 번만")
	var s2 := _life()
	s2.regulars = {"cafe": s2.clock}
	s2.clock = 5 * DAY + 5 * 60
	s2.happy = 70.0
	s2.happy_tick = 0   # 옛 저장: 지난 06시 소급 없음
	s2.hp = 10.0
	Actions.execute(s2, {"t": "act", "id": "rest"})
	eq(s2.happy, 69.0, "옛 저장은 지금 다음 06시부터 한 번(70 → 69, 소급 없음)")
	var d: Variant = JSON.parse_string(JSON.stringify(s2.to_dict()))
	eq(GameState.from_dict(d).happy_tick, s2.happy_tick, "저장 뒤 다음 감소 시각 그대로")


func t_decay_course() -> void:
	var s := _life()
	s.regulars = {"bookstore": s.clock}
	s.clock = 3 * DAY + 5 * 60
	Happy.sync(s)
	s.happy = 82.0
	var p := _pv(s, "reading")
	eq(_line(p, "코스 행복"), "+5", "확인창 코스 행복 = 감소 뒤 실제 증가량")
	eq(_line(p, "자연 감소"), "-2 (06:00)", "확인창에 지나는 06시 감소를 따로")
	eq(_line(p, "행복 순변화"), "82 → 85 (+3)", "확인창 예상 순변화")
	_go(s, "reading")
	eq(s.happy, 85.0, "감소 먼저, 완료 효과 뒤(82 → 80 → 85)")
	eq(int((s.bond_log.back() as Dictionary)["happy"]), 3, "휴일 기록은 실제 순변화 +3")


func t_max_note() -> void:
	var s := _life()
	s.regulars = {"cafe": s.clock}
	s.clock = 3 * DAY + 9 * 60
	Happy.sync(s)
	s.happy = 100.0
	var p := _pv(s, "gukbap")
	eq(_line(p, "코스 행복"), "+0 (최대)", "행복 100이면 '+0 (최대)'")
	var r := _go(s, "gukbap")
	var pop := ""
	for x: Dictionary in r["rewards"]:
		pop = str(x.get("pop", pop))
	eq(pop, "행복 +0", "장면 튐 글도 실제 증가량")


func t_sleep_bonus() -> void:
	var s := _life()
	s.regulars = {"cafe": s.clock}
	s.clock = 2 * DAY + 21 * 60
	s.last_wake = s.clock - 15 * 60
	s.hp = 20.0
	s.happy = 85.0
	var p := Actions.preview(s, {"t": "act", "id": "sleep"})
	eq(float(p.get("sleep_bonus", 0.0)), 3.0, "행복 80 이상으로 잠들면 +3")
	var cell: Dictionary = {}
	for c: Dictionary in PlaceMenu.bottom_actions(s):
		if str(c.get("act", "")) == "sleep":
			cell = c
	ok(str(cell.get("sub", "")).contains("+3"), "잠 칸 미리보기에 +3: " + str(cell.get("sub", "")))
	var hp_hi := float(p["hp1"])
	s.happy = 79.0
	var p2 := Actions.preview(s, {"t": "act", "id": "sleep"})
	eq(hp_hi - float(p2["hp1"]), 3.0, "79면 보너스 없음(차이 3)")
	s.happy = 85.0
	Actions.execute(s, {"t": "act", "id": "sleep"})
	eq(s.hp, hp_hi, "실제 기상 체력 = 미리보기")
	ok(" ".join(PackedStringArray(s.last_result["lines"])).contains("+3"), "결과 글에 +3 포함")
	var b := _life()
	b.regulars = {"cafe": b.clock}
	b.home = "bench"
	b.location = "park"
	b.happy = 90.0
	eq(float(Actions.preview(b, {"t": "act", "id": "sleep"}).get("sleep_bonus", 0.0)), 0.0, "벤치는 보너스 없음")
	var c0 := _life()
	c0.happy = 90.0
	eq(float(Actions.preview(c0, {"t": "act", "id": "sleep"}).get("sleep_bonus", 0.0)), 0.0, "사람 탭이 열리기 전에는 없음")


func t_beach_again() -> void:
	var s := _life()
	s.regulars = {"moonlight": s.clock}
	s.clock = 3 * DAY + 8 * 60
	Happy.sync(s)
	s.happy = 60.0
	var p := _pv(s, "beach")
	eq(int(p["cost"]), 60000, "해변 첫 방문 6만 원")
	var c0 := s.cash
	_go(s, "beach")
	eq(c0 - s.cash, 60000, "첫 방문 결제 6만 원")
	eq(s.happy, 75.0, "첫 방문 행복 +15")
	s.happy = 60.0
	s.hp = 100.0
	p = _pv(s, "beach")
	eq(int(p["cost"]), 30000, "재방문 3만 원(다회권)")
	ok(_line(p, "총비용").contains("다회권"), "확인창에 다회권 표시")
	Actions.execute(s, {"t": "bond", "op": "ask", "who": "bom"})
	c0 = s.cash
	var r := _go(s, "beach", "bom")
	eq(c0 - s.cash, 30000, "혼자 다녀온 뒤 봄과 가도 재방문 요금")
	ok(bool(r["first_promise"]), "요금과 별개로 첫 약속은 남는다")
	eq(s.happy, 70.0, "재방문 행복 +10")
	var old: Dictionary = s.to_dict()
	old.erase("course_done")
	var s2 := GameState.from_dict(JSON.parse_string(JSON.stringify(old)))
	eq(int(Bond.terms(s2, "beach")["cost"]), 30000, "옛 저장은 휴일 기록에 해변이 있으면 재방문")
	var s3 := _life()
	s3.regulars = {"moonlight": s3.clock}
	eq(int(Bond.terms(s3, "beach")["cost"]), 60000, "기록이 없으면 첫 방문")


func t_contacts_eight() -> void:
	var s := _life()
	s.regulars = {"engine_room": s.clock}
	eq(Bond.contacts_hint(s), Bond.ui("locked_hint"), "연락처가 없으면 도장 안내")
	var want := {"cafe": "yunseo", "bookstore": "dohyun", "moonlight": "bom", "market": "boss", "office_park": "iyan", "dock": "dusik", "market_food": "manbok", "plaza": "rahee"}
	for pl: String in want:
		var t := _life()
		t.regulars = {pl: t.clock}
		eq(Bond.stage(t, str(want[pl])), "regular", "%s 도장 → %s 연락처" % [pl, want[pl]])
		eq(Bond.stage_name("regular"), "일터에서 만난 사이", "단계명 확정")
	var w := _life()
	w.regulars = {"warehouse": w.clock, "dock": w.clock}
	eq(Bond.contacts(w).size(), 1, "백두식은 두 곳 단골이어도 한 사람")
	s.regulars = {"cafe": s.clock}
	eq(Bond.contacts_hint(s), Bond.ui("more_hint"), "일부만 열리면 남은 연락처 한 줄")
	for pl: String in want:
		s.regulars[pl] = s.clock
	eq(Bond.contacts(s).size(), 8, "아홉 일터 모두 도장이면 여덟 명")
	eq(Bond.contacts_hint(s), "", "다 열리면 안내 숨김")


func t_photo_mates() -> void:
	var s := _life()
	s.regulars = {"market": s.clock, "plaza": s.clock}
	eq(Bond.partners("photo"), ["boss", "iyan", "dusik", "manbok", "rahee"], "사진 산책 동행 다섯")
	var r0 := Actions.execute(s, {"t": "bond", "op": "ask", "who": "boss"})
	eq(str(r0["reply"]), "장 끝나면 시장 한 바퀴 돌까? 사진도 좀 찍고.", "사장님 첫 답장")
	ok(not bool(_pv(s, "photo", "rahee")["ok"]), "안부 전 라희와는 못 감")
	var r := _go(s, "photo", "boss")
	ok(bool(r["first_promise"]), "사장님과 첫 사진 산책 = 약속")
	eq(str(r["line"]), "이게 다 빈 좌판인데 누가 뭘 팔았는지 다 보이네.", "사장님 첫 동행 완료 대사")
	var r2 := _go(s, "photo", "boss")
	eq(str(r2["line"]), "저기 불 켜진 집 보이지? 저 집이 늘 제일 늦게 닫아.", "사장님 다시 함께")
	eq(Bond.network(s), 25, "인물별 한 번만 인정")
	var r3 := _go(s, "photo")
	eq(str(r3["line"]), "사진 한구석에 늘 앉던 벤치가 들어왔다.", "혼자 사진 산책")
	eq(str(_go(s, "gukbap")["line"]), "뚝배기가 식기도 전에 공깃밥 바닥이 보였다.", "국밥 혼자 대본 확정")


func t_any_hour() -> void:
	var s := _life()
	s.regulars = {"cafe": s.clock}
	for hh: int in [3, 23]:
		s.clock = 4 * DAY + hh * 60
		for cd: Dictionary in Bond.courses():
			s.hp = 100.0
			ok(bool(_pv(s, str(cd["id"]))["ok"]), "%02d시에도 %s 출발 가능(24시간)" % [hh, cd["name"]])


func t_collapse_confirm() -> void:
	var s := _life()
	s.regulars = {"moonlight": s.clock}
	s.clock = 1 * DAY + 23 * 60
	Happy.sync(s)
	s.happy = 74.0
	s.hp = 12.0
	var p := _pv(s, "beach")
	var f: Dictionary = p["fall"]
	ok(bool(p["ok"]) and not f.is_empty(), "체력 정확히 0이면 허용하고 쓰러짐 예상")
	var notes := " ".join(PackedStringArray(p["notes"]))
	ok(notes.contains("06:00") and notes.contains("행복 -10"), "확인창에 기상·행복 −10: " + notes)
	ok(notes.contains("10:00부터 근무"), "확인창에 근무 가능 시각")
	ok(_line(p, "쓰러짐") == "-10" and _line(p, "깨는 때") != "", "쓰러짐·깨는 때 줄")
	var h0 := s.happy
	_go(s, "beach")
	eq(s.clock, int(f["wake"]), "예상 기상 = 실제")
	eq(Fmt.stat(s.happy), Fmt.stat(float(f["happy"])), "예상 행복 = 실제(코스 +15 → 06시 감소 둘 → −10)")
	eq(_line(p, "행복 순변화"), "%d → %d (%+d)" % [int(h0), Fmt.stat(s.happy), Fmt.stat(s.happy) - int(h0)], "확인창 순변화 = 실제")
	eq(int((s.bond_log.back() as Dictionary)["happy"]), Fmt.stat(s.happy) - int(h0), "휴일 기록 = 깬 직후까지 순변화")
	eq(s.full, float(f["full"]), "예상 포만 = 실제")
	var s2 := _life()
	s2.regulars = {"moonlight": s2.clock}
	s2.hp = 12.0
	s2.clock = s2.next_settle - 7 * 60
	var p2 := _pv(s2, "beach")
	ok(" ".join(PackedStringArray(p2["notes"])).contains("정산"), "기상까지 사이의 정산 청구도 확인창에")


func t_last_done() -> void:
	var s := _life()
	s.regulars = {"cafe": s.clock}
	_go(s, "photo")
	var t := int(s.last_done["t"])
	s.hp = 100.0
	s.last_wake = s.clock
	var r := Actions.execute(s, {"t": "act", "id": "rest"})
	ok(not r.is_empty() and bool(r.get("quiet", false)), "변화 없는 쉬기는 조용한 결과")
	eq(int(s.last_done["t"]), t, "사람 탭 '마지막으로 한 일'은 휴일 그대로")
	eq(str(s.last_done.get("course", "")), "photo", "마지막 한 일 = 사진 산책")


func t_misc() -> void:
	var s := _life()
	s.place_counts = {"cafe": 1}
	ok(not FirstMonth.dialogue(s, "cafe", 1).contains("  "), "단계 대사에 빈칸 둘 없음")
	ok(FirstMonth.dialogue(s, "cafe", 1).begins_with("서윤서 “"), "이름 뒤 따옴표")
