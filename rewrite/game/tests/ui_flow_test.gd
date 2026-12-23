extends SceneTree
## 화면 흐름 시험: 실제 누름(마우스 누름·뗌)으로 시작부터 첫 급여·귀가·다시 열기·만료·정산까지 간다(메인 B, 2026-12-21 단순화).
## 실행: 고도 --headless --path game -s res://tests/ui_flow_test.gd
## 연출(Motion)은 기본으로 끄고 돈다. 연출을 켠 채로 돌리려면 끝에 `-- --motion`을 붙인다.
## 창을 띄워(--headless 없이) 돌리면 export/qa/에 화면 사진을 남긴다.

var passed := 0
var failed := 0
var main: Control
var shots := false
var shot_dir := ""
var motion := false
var progress_taps := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("실패: " + what)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.save_path = "user://test_life.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_life.json"))
	game.settings["skip_intro"] = false
	motion = OS.get_cmdline_user_args().has("--motion")
	Motion.set_enabled(motion)
	print("연출: " + ("켬" if motion else "끔"))
	shots = DisplayServer.get_name() != "headless"
	shot_dir = ProjectSettings.globalize_path("res://").path_join("../export/qa")
	if shots:
		DirAccess.make_dir_recursive_absolute(shot_dir)
		root.size = Vector2i(720, 1280)
	main = load("res://ui/main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	ok(await click("새 인생 시작"), "새 인생 시작 누름")
	ok(find_text("한지한") != null and find_text("배유리") != null, "8명 카드가 한 화면에 보임")
	ok(await click_name("Char_somi"), "박소미 카드 누름")
	ok(await click("박소미로 시작"), "박소미로 시작")
	ok(await click("숙소로 가기"), "숙소로 가기")
	var s: GameState = game.state
	await settle()
	# 메인 B 첫날: 목표 한 줄, 탭 5칸(잠금 2), 행동칸 3개, [?] 점, 누를 곳 12
	ok(goal() == "첫 방까지 125만 원", "시작 목표 줄: " + goal())
	for t: String in ["Tab_now", "Tab_map", "Tab_work"]:
		ok(find_name(t) != null, "첫날 탭 " + t)
	for t: String in ["Tab_money", "Tab_people"]:
		var tb := find_name(t) as Button
		ok(tb != null and tb.disabled and tb.modulate.a == 1.0 and tb.get_node_or_null("LockMark") != null, "잠긴 탭은 흐린 글자 + 자물쇠 " + t)
	ok(_cell(0) == "잠 8시간" and _cell(1) == "시간 보내기" and _cell(2) == "집밥" and find_name("Cell_3") == null, "숙소 행동칸 3개: %s/%s/%s" % [_cell(0), _cell(1), _cell(2)])
	var slp := find_name("Cell_0") as Button
	ok(slp.disabled and (slp.get_node("Sub") as Label).text == "20:00부터", "첫날 잠은 흐리고 칸 안 이유 20:00부터")
	ok(((find_name("Cell_1") as Button).get_node("Sub") as Label).text == "1시간 · 포만 감소", "시간 보내기 칸에 시간과 포만 감소")
	ok(find_name("HelpBtn") != null and Helper.has_dot(s), "[?]에 점")
	for gone: String in ["OthersBtn", "DetailBtn", "WaitBtn", "CashBtn", "GoalBtn"]:
		ok(find_name(gone) == null, "없어진 단추 " + gone)
	var n := _tappable()
	ok(n == 12, "첫날 누를 곳 12 (잠긴 탭 2 포함) (%d)" % n)
	ok(find_name("Stage") != null and find_name("TalkBtn") != null, "무대와 인물 실루엣")
	await shot("u01_main_home")
	# 흐린 칸은 눌러도 아무 일 없음
	var before := JSON.stringify(s.to_dict())
	ok(await click_name("Cell_0"), "흐린 잠 칸 누름")
	ok(JSON.stringify(s.to_dict()) == before and find_name("Execute") == null, "흐린 칸은 상태도 창도 그대로")
	# [?] 해설자
	ok(await click_name("HelpBtn"), "[?] 누름")
	var bubble := find_name("HelperBubble")
	ok(bubble != null and find_contains(Helper.line("H1").substr(0, 10)), "해설 말풍선에 H1")
	ok(bubble != null and bubble.get_global_rect().size.y < 500.0 and root.get_visible_rect().encloses(bubble.get_global_rect()), "말풍선이 화면 안에 알맞은 높이로 (%s)" % str(bubble.get_global_rect() if bubble else ""))
	ok(not Helper.has_dot(s), "읽으면 점 사라짐")
	await shot("u02_helper")
	ok(await click_name("HelperBubble"), "말풍선 눌러 닫기")
	ok(find_name("HelperBubble") == null, "말풍선 닫힘")
	# 근무: 일 탭 → 카페 공고 한 번 누르면 바로 일한다(확인창 없음)
	ok(await click_name("Tab_work"), "[일] 탭")
	ok(await click_name("Job_cafe"), "골목 카페 공고 누름")
	await settle()
	ok(find_name("Execute") == null, "일상 근무에는 확인창 없음")
	ok(s.cash == 630000 and s.location == "cafe" and Fmt.hhmm(s.clock) == "15:00", "카페 근무 끝: 63만 · 15:00 (%d %s)" % [s.cash, Fmt.hhmm(s.clock)])
	ok(main.stack.is_empty(), "근무 뒤 메인으로")
	ok(goal() == "첫 방까지 117만 원", "급여 뒤 목표: " + goal())
	ok(find_name("BandBtn") != null and ((find_name("BandBtn") as Button).get_child(0) as Label).text == "! 배가 고파", "띠에 배고픔 경고")
	ok(_cell(0) == "근무" and _cell(1) == "사 먹기" and _cell(2) == "집으로", "밖 행동칸: %s/%s/%s" % [_cell(0), _cell(1), _cell(2)])
	await shot("u03_main_out")
	# 다시 열기
	game.state = null
	ok(game.load_life(), "저장에서 다시 열기")
	main.start_play()
	await frames(3)
	s = game.state
	ok(s.cash == 630000 and s.location == "cafe", "다시 열어도 카페 · 63만")
	# 사 먹기 → 집으로(둘 다 바로, 이동 무료)
	ok(await click_name("Cell_1"), "사 먹기")
	await settle()
	ok(s.cash == 625000 and Fmt.hhmm(s.clock) == "15:10", "사 먹기 5천 · 10분")
	ok(await click_name("Cell_2"), "집으로")
	await settle()
	ok(s.location == "lodging" and Fmt.hhmm(s.clock) == "15:55" and s.cash == 625000, "숙소 도착 15:55 · 이동 무료")
	# 띠를 누르면 기록
	ok(await click_name("BandBtn"), "띠 누름")
	ok(find_contains("첫 급여를 받았다"), "기록 화면")
	await back()
	# 지도: 공원으로
	ok(await click_name("Tab_map"), "[지도] 탭")
	ok(await click_name("Place_park"), "중앙공원 고름")
	await settle()
	ok(s.location == "park" and find_name("Execute") == null, "공원 도착(확인창 없음)")
	# 숙소 만료를 넘는 행동만 한 번 묻는다
	s.clock = s.lodging_until - 10
	game.touch()
	await frames(2)
	var meal_i := _cell_index("무료 급식")
	ok(meal_i >= 0, "공원 행동칸에 무료 급식")
	ok(await click_name("Cell_%d" % meal_i), "무료 급식 누름")
	ok(find_name("Execute") != null and find_name("Cancel") != null, "만료를 넘는 행동은 [취소][계속]")
	ok(await click_name("Execute"), "계속")
	await settle()
	ok(s.home == "bench", "만료 뒤 거처 벤치")
	ok(find_text("30일 정산") != null, "정산 화면이 뜸")
	ok(find_text("사용 가능 현금") != null and find_text("반환 예정 보증금") != null and find_text("정산 당시 순자산") != null, "정산에 현금·반환 예정 보증금·정산 당시 순자산")
	ok(find_text("집의 이점") == null and find_text("벤치보다") == null, "정산에 정답 안내(집의 이점) 없음")
	await shot("u04_settlement")
	ok(await click_name("SettleOk"), "정산 확인")
	ok(_cell(0) == "잠 10시간", "벤치 잠은 10시간(규칙 값)")
	ok(goal() == "첫 방까지 117.5만 원", "벤치에서도 목표는 이어짐: " + goal())
	if motion:
		ok(progress_taps >= 1, "무대 재생을 눌러 건너뜀 (%d번 누름)" % progress_taps)
	print("화면 시험 결과: 통과 %d / 실패 %d" % [passed, failed])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_life.json"))
	main.queue_free()
	await frames(2)
	quit(1 if failed > 0 else 0)


func _cell(i: int) -> String:
	var b := find_name("Cell_%d" % i) as Button
	return str(b.get_meta("text", b.text)) if b != null else ""   # 긴 이름은 칸 안에서 두 줄로 나뉜다(UI 간격 검토)


func _cell_index(label: String) -> int:
	for i in 6:
		if _cell(i) == label:
			return i
	return -1


## 메인에서 누를 수 있는 것(보이는 단추, 누름을 받는 것)의 수.
func _tappable() -> int:
	var all: Array = []
	_visible_controls(main.base, all)
	var n := 0
	for c: Control in all:
		if c is BaseButton and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			n += 1
	return n


## 연출을 켠 채로 돌 때: 세는 숫자가 끝날 때까지 기다린다(최대 3초).
## 무대 재생 중이면 사람처럼 화면을 눌러 건너뛴다(끝 값으로).
func settle() -> void:
	for i in 180:
		if main.playing:
			progress_taps += 1
			await _tap(Vector2(360, 600))
			continue
		if not Motion.busy():
			return
		await process_frame


func _tap(pos: Vector2) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		e.position = pos
		e.global_position = pos
		root.push_input(e, true)
	await frames(2)


func goal() -> String:
	var l := find_name("GoalText") as Label
	return l.text if l else ""


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(name: String) -> void:
	if not shots:
		return
	await frames(2)
	root.get_texture().get_image().save_png(shot_dir.path_join(name + ".png"))


func _visible_controls(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and (not (c as Control).is_visible_in_tree() or c.has_meta("closing")):
			continue
		if c is Control:
			out.append(c)
		_visible_controls(c, out)


func find_text(t: String) -> Control:
	var all: Array = []
	_visible_controls(main, all)
	for c: Control in all:
		if (c is Label or c is Button) and c.text == t:
			return c
	return null


func find_prefix_exists(t: String) -> bool:
	var all: Array = []
	_visible_controls(main, all)
	for c: Control in all:
		if (c is Label or c is Button) and c.text.begins_with(t):
			return true
	return false


func find_contains(t: String) -> bool:
	var all: Array = []
	_visible_controls(main, all)
	for c: Control in all:
		if (c is Label or c is Button) and c.text.contains(t):
			return true
	return false


func _texts_with(part: String) -> String:
	var all: Array = []
	_visible_controls(main, all)
	for c: Control in all:
		if c is Label and c.text.contains(part):
			return c.text
	return ""


func find_name(n: String) -> Control:
	var all: Array = []
	_visible_controls(main, all)
	for i in range(all.size() - 1, -1, -1):
		if all[i].name == n:
			return all[i]
	return null


func _press(c: Control) -> bool:
	if c == null:
		return false
	if motion:
		await settle()   # 사람도 창이 다 올라온 뒤 누른다(들어오는 움직임은 누름으로 건너뛰지 않음)
	var pos := c.get_global_rect().get_center()
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	root.push_input(mv, true)
	await frames(1)
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		e.position = pos
		e.global_position = pos
		root.push_input(e, true)
	await frames(2)
	if motion:
		await settle()   # 행동을 실행했으면 진행 화면을 눌러 넘긴다
	return true


func click(t: String) -> bool:
	return await _press(_last(func(c: Control) -> bool: return c is Button and c.text == t))


func click_prefix(t: String) -> bool:
	return await _press(_last(func(c: Control) -> bool: return c is Button and c.text.begins_with(t)))


func click_name(n: String) -> bool:
	return await _press(find_name(n))


func back() -> void:
	await click("‹ 뒤로")


## 맨 위에 그려진(나중에 붙은) 것을 고른다.
func _last(f: Callable) -> Control:
	var all: Array = []
	_visible_controls(main, all)
	for i in range(all.size() - 1, -1, -1):
		if f.call(all[i]):
			return all[i]
	return null
