extends "res://tests/core_case_base.gd"
## 시험 묶음 11: 6편 인연과 휴일(GAME_DESIGN 2026-12-22 '6 인연과 휴일', data/bonds.json 시험값).
## 새 규칙: 함께 보낸 시간과 지출이 관계와 행복을 바꾼다. 열림·안부·혼자·첫 약속·재참여·막힘·쓰러짐·중간 정산·해설·저장.

const DAY := 1440


func run() -> void:
	t_numbers()
	t_locked()
	t_ask()
	t_solo()
	t_promise_and_again()
	t_blocks()
	t_collapse()
	t_settle_and_expiry()
	t_helper()
	t_save()


func _life() -> GameState:
	var s := Life.new_state("narae")
	s.seed = 4242
	s.cash = 500000
	return s


func _go(s: GameState, cid: String, with: String = "") -> Dictionary:
	return Actions.execute(s, {"t": "bond", "op": "go", "course": cid, "with": with})


func _pv(s: GameState, cid: String, with: String = "") -> Dictionary:
	return Actions.preview(s, {"t": "bond", "op": "go", "course": cid, "with": with})


func t_numbers() -> void:
	var want := {"gukbap": [60, 5000, 0, 5], "reading": [120, 0, -3, 5], "beach": [360, 60000, -12, 15], "photo": [60, 0, -2, 3]}
	for cid: String in want:
		var c := Bond.course(cid)
		eq([int(c["minutes"]), int(c["cost"]), int(c["hp"]), int(c["happy"])], want[cid], "%s 시간·본인 부담·체력·행복 = 문서 표" % c["name"])
	eq(Bond.courses().size(), 4, "코스 넷(대표 셋 + 혼자 하나)")
	eq(Bond.people().size(), 8, "아홉 일터 담당자 여덟 명(백두식 두 곳)")
	eq(str(Bond.person("yunseo")["reply"]), "네 이름은 첫날부터 외웠지. 국밥 먹으러 갈래?", "윤서 첫 답장")
	eq(str(Bond.person("bom")["done_with"]), "파도보다 네가 모래 털던 소리가 더 크게 녹음됐어.", "최봄 첫 동행 완료 대사")


func t_locked() -> void:
	var s := _life()
	ok(not Bond.open(s), "단골 전에는 닫힘")
	var p := _pv(s, "photo")
	ok(not bool(p["ok"]) and str(p["short"]) == "아직 없음", "단골 전 코스 막힘")
	ok(not ActivityCalc.visible(s, Db.activity("hobby")), "단골 전 취미 숨김")
	s.happy = 10.0
	ok(not Helper.risk(s, "H16"), "단골 전에는 행복 경고 없음")
	s.regulars = {"engine_room": s.clock}
	ok(Bond.open(s) and PlaceMenu.tab_open(s, "people"), "어느 일터든 첫 단골에 열림")
	ok(ActivityCalc.visible(s, Db.activity("hobby")), "첫 단골에 취미도 열림")
	ok(Helper.risk(s, "H16"), "열린 뒤 행복 30 이하면 H16")
	s.happy = 70.0
	for cd: Dictionary in Bond.courses():
		ok(bool(_pv(s, str(cd["id"]))["ok"]), "%s 혼자 가능(담당자 없는 일터 단골만으로도)" % cd["name"])
	eq(Bond.contacts(s).size(), 0, "아홉 일터 도장이 없으면 연락처 카드 없음")


func t_ask() -> void:
	var s := _life()
	s.regulars = {"market": s.clock}
	var sp := {"t": "bond", "op": "ask", "who": "yunseo"}
	var p := Actions.preview(s, sp)
	ok(not bool(p["ok"]) and str(p["short"]) == "도장 필요", "카페 도장 없으면 안부 못 함")
	s.regulars["cafe"] = s.clock
	Bond.notice(s)
	ok(s.helper_seen.has("H29"), "안부를 물을 사람이 생기면 H29")
	eq(Bond.stage(s, "yunseo"), "regular", "도장만 받은 단계")
	ok(not Actions.needs_confirm(s, sp), "안부는 확인 없이 바로")
	var c0 := s.cash
	var t0 := s.clock
	var r := Actions.execute(s, sp)
	eq(str(r.get("reply", "")), str(Bond.person("yunseo")["reply"]), "첫 답장")
	eq([s.cash, s.clock], [c0, t0], "안부는 시간·돈 0")
	ok(Bond.is_friend(s, "yunseo") and Bond.stage(s, "yunseo") == "friend", "친구로 기록")
	eq(Bond.network(s), 10, "첫 후속 대화 인맥 10점")
	p = Actions.preview(s, sp)
	ok(not bool(p["ok"]) and str(p["short"]) == "이미 친구", "안부는 한 번만 인정")
	ok(Actions.execute(s, sp).is_empty(), "두 번째 안부는 실행되지 않음")
	eq(Bond.network(s), 10, "다시 물어도 실적 그대로")


func t_solo() -> void:
	var s := _life()
	s.regulars = {"cafe": s.clock}
	s.location = "market"
	s.full = 40.0
	var h0 := s.happy
	var c0 := s.cash
	var t0 := s.clock
	ok(Actions.needs_confirm(s, {"t": "bond", "op": "go", "course": "gukbap", "with": ""}), "코스 출발은 한 번 확인")
	var r := _go(s, "gukbap")
	eq(s.cash, c0 - 5000, "국밥 5,000원(사 먹기 한 끼 포함, 중복 결제 없음)")
	eq(s.clock, t0 + 60, "왕복 포함 1시간")
	eq(s.location, "market", "원위치 복귀")
	ok(absf(s.happy - (h0 + 5.0)) < 0.01, "행복 +5(2026-12-22 +4→+5)")
	ok(absf(s.full - (40.0 - 3.0 + 50.0)) < 0.01, "포만 = 경과 감소 -3 + 한 끼 +50: %s" % s.full)
	ok(not Bond.is_friend(s, "yunseo") and Bond.entry(s, "yunseo").is_empty(), "혼자는 관계 그대로")
	eq(str(r.get("line", "")), str(Bond.course("gukbap")["done_solo"]), "혼자 대사")
	eq(s.bond_log.size(), 1, "휴일 기록 한 줄")
	ok(bool(r.get("paid_meal", false)), "국밥은 유료 식사로 표시(7편 앨범용)")
	var r2 := _go(s, "photo")
	eq(str(r2.get("line", "")), "사진 한구석에 늘 앉던 벤치가 들어왔다.", "사진 산책 대사")
	s.happy = 99.0
	_go(s, "reading")
	eq(s.happy, 100.0, "행복은 100에서 멈춘다")


func t_promise_and_again() -> void:
	var s := _life()
	s.regulars = {"cafe": s.clock}
	Actions.execute(s, {"t": "bond", "op": "ask", "who": "yunseo"})
	var p := _pv(s, "gukbap", "yunseo")
	ok(bool(p["ok"]), "친구와 국밥 가능")
	var notes := " ".join(PackedStringArray(p["notes"]))
	ok(notes.contains("각자 부담") and notes.contains("함께한 약속"), "확인에 각자 부담·첫 약속 안내: " + notes)
	var labels: Array = []
	for ln: Array in p["lines"]:
		labels.append(str(ln[0]))
	eq(labels, ["돌아오는 시각", "총비용", "체력", "포만", "코스 행복", "행복 순변화"], "확인 줄: 복귀 시각·총비용·상태 변화·코스 행복·순변화")
	var h0 := s.happy
	var r := _go(s, "gukbap", "yunseo")
	ok(bool(r["first_promise"]) and Bond.has_promise(s, "yunseo"), "첫 동행 = 함께한 약속")
	eq(int(Bond.entry(s, "yunseo")["promise"]), s.clock, "약속 날짜 = 완료 시각")
	eq(str(r["line"]), str(Bond.person("yunseo")["done_with"]), "첫 동행 완료 대사")
	eq(Bond.network(s), 25, "약속까지 인맥 25점")
	ok(s.helper_seen.has("H30"), "첫 약속 해설 H30")
	ok(absf(s.happy - (h0 + 5.0)) < 0.01, "같이 가도 생활 효과는 혼자와 같다")
	var pt := int(Bond.entry(s, "yunseo")["promise"])
	var r2 := _go(s, "gukbap", "yunseo")
	ok(not bool(r2["first_promise"]), "다시 가면 약속은 새로 생기지 않는다")
	eq(int(Bond.entry(s, "yunseo")["promise"]), pt, "약속 날짜는 처음 그대로")
	eq(int(Bond.entry(s, "yunseo")["times"]), 2, "함께한 횟수 2")
	eq(Bond.network(s), 25, "같은 지출 반복으로 실적이 오르지 않음")
	eq(str(r2["line"]), str(Bond.person("yunseo")["again_with"]), "다시 간 대사")


func t_blocks() -> void:
	var s := _life()
	s.regulars = {"cafe": s.clock, "bookstore": s.clock}
	var p := _pv(s, "reading", "dohyun")
	ok(not bool(p["ok"]) and str(p["short"]) == "안부 먼저", "안부 전에는 같이 못 감")
	p = _pv(s, "reading", "yunseo")
	ok(not bool(p["ok"]) and str(p["short"]) == "같이 못 감", "다른 사람 코스는 같이 못 감")
	p = _pv(s, "photo", "yunseo")
	ok(not bool(p["ok"]), "윤서는 사진 산책 동행이 아님")
	s.cash = 59999
	p = _pv(s, "beach")
	ok(not bool(p["ok"]) and str(p["short"]) == "돈 부족", "해변 6만 원에서 1원 모자라면 못 감")
	s.cash = 60000
	s.hp = 11.0
	p = _pv(s, "beach")
	ok(not bool(p["ok"]) and str(p["short"]) == "체력 부족", "체력 11이면 해변(−12) 막힘")
	var c0 := s.cash
	ok(Actions.execute(s, {"t": "bond", "op": "go", "course": "beach", "with": ""}).is_empty() and s.cash == c0, "막히면 돈·시간 그대로")


func t_collapse() -> void:
	var s := _life()
	s.regulars = {"moonlight": s.clock}
	s.hp = 12.0
	s.clock = 2 * DAY + 9 * 60
	var p := _pv(s, "beach")
	ok(bool(p["ok"]) and " ".join(PackedStringArray(p["notes"])).contains("쓰러져"), "체력 정확히 0이 되면 가되 쓰러짐 안내")
	var r := _go(s, "beach")
	ok(r.has("collapse"), "다녀와 쓰러짐(A2)")
	eq(s.clock, 3 * DAY + 6 * 60, "다음 날 06시에 깬다")
	eq(s.hp, 30.0, "쓰러짐 체력 30")


func t_settle_and_expiry() -> void:
	var s := _life()
	s.regulars = {"cafe": s.clock}
	s.clock = s.next_settle - 120
	var p := _pv(s, "beach")
	ok(" ".join(PackedStringArray(p["notes"])).contains("정산이 있어"), "가는 동안 정산이면 중간 청구 표시")
	ok(p.has("expiry_warn"), "무료 숙소 만료를 넘기면 만료 안내도")
	_go(s, "beach")
	ok(not s.pending_settlement.is_empty(), "다녀오는 사이 정산이 처리됨")


func t_helper() -> void:
	var s := _life()
	s.regulars = {"bookstore": s.clock}
	Actions.execute(s, {"t": "bond", "op": "ask", "who": "dohyun"})
	_go(s, "reading", "dohyun")
	eq(Bond.helper_text(s, "H30", Helper.line("H30")), "둘이 보낸 날을 달력에 적었어.", "국밥이 아닌 첫 약속이면 H30 첫 문장만")
	var s2 := _life()
	s2.regulars = {"cafe": s2.clock}
	Actions.execute(s2, {"t": "bond", "op": "ask", "who": "yunseo"})
	_go(s2, "gukbap", "yunseo")
	eq(Bond.helper_text(s2, "H30", Helper.line("H30")), "둘이 보낸 날을 달력에 적었어. 밥값은 각자 냈어.", "국밥 첫 약속이면 H30 두 문장")


func t_save() -> void:
	var s := _life()
	s.regulars = {"cafe": s.clock}
	Actions.execute(s, {"t": "bond", "op": "ask", "who": "yunseo"})
	_go(s, "gukbap", "yunseo")
	var d: Variant = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := GameState.from_dict(d)
	eq(Bond.entry(s2, "yunseo"), Bond.entry(s, "yunseo"), "저장 뒤 인연 그대로(정수)")
	eq(s2.bond_log, s.bond_log, "저장 뒤 휴일 기록 그대로")
	eq(Bond.network(s2), 25, "저장 뒤 인맥 실적 그대로")
	var old: Dictionary = s.to_dict()
	old.erase("bonds")
	old.erase("bond_log")
	var s3 := GameState.from_dict(old)
	ok(s3.bonds.is_empty() and s3.bond_log.is_empty(), "옛 저장은 인연 없음으로 열린다")
