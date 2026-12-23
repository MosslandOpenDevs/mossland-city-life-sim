extends Node
## 대화 중 누름 시험(2026-12-17 QA_1217 고침). 실제 누름(push_input)으로 본다.
## 실행: 고도 --headless --path . res://tests/talk_input_test.tscn
## 1 대화 중 톱니 -> 설정 판, 판 줄·판 ✕가 눌리고 대사는 그대로. 판과 대화창(선택지 포함)이 겹치지 않음.
## 2 대화 중 도구 줄 -> 판 열림(대사 그대로), 판이 열린 채 다른 도구 줄 칸 -> 한 번에 그 판. 3 장면 누름은 넘김.
## 4 사건 카드가 대화창 위. 5 휴대폰 위 안내: 기기가 대화창 위에서 끝나고 닫기는 기기 안. 6 [처음부터] 바탕·숨김.
## 7 누름 칸 56(게임 단위). 8 글: 내일 가득, 세는 중 돈 표기, 오늘 한 횟수.

var main: Node
var passed := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  실패: " + what)


func _ready() -> void:
	SaveStore.path = "user://test_talk_input.json"
	SaveStore.remove()
	Clock.dev_offset = 0.0
	Sfx.muted = true
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	_find(main.over, "TitleView").started.emit()
	await _to_home()
	print("== 1 대화 중 설정 판")
	await _settings_during_talk()
	print("== 2 도구 줄·판 바꾸기")
	await _rail_during_talk()
	print("== 3 사건 카드 층")
	await _card_layer()
	print("== 4 휴대폰 위 안내")
	await _phone_talk()
	print("== 5 [처음부터]")
	await _reset_button()
	print("== 6 누름 칸")
	await _hit_sizes()
	print("== 7 글")
	_texts()
	print("시험 결과: 통과 %d / 실패 %d" % [passed, failed])
	SaveStore.remove()
	main.queue_free()
	Toast.host = null
	Toast._current = null
	UiStyle._theme = null
	UiStyle._bold = null
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if failed == 0 else 1)


## 첫 장면들을 넘겨 대화 없는 기본 화면까지.
func _to_home() -> void:
	for guard in 600:
		await get_tree().create_timer(0.03).timeout
		var form: Node = _find(main.over, "FormView")
		if form != null:
			form._submit()
			continue
		var card: EventCard = _find(main, "EventCard") as EventCard
		if card != null:
			card.done.emit()
			card.queue_free()
			continue
		var tv: TalkView = main.talk
		if not tv.visible:
			if Game.has_flag("day1_roomed") or int(Game.state.get("money", 0)) > 0:
				break
			continue
		if tv._intro_choices.get_child_count() > 0:
			tv._pick(int(tv._intro_choices.get_child(0).get_meta("index")))
		elif tv._box.has_choices:
			tv._box.picked.emit(maxi(0, tv._box.single_index()))
		elif not tv._waiting:
			tv._advance()
	await get_tree().create_timer(0.5).timeout
	main.board.close()
	main.cards.close()
	await get_tree().create_timer(0.5).timeout
	ok(main.hud.visible and not main.talk.visible, "기본 화면에 닿음")


## 시험용 장소 대화(줄 여섯, 화자 번갈아): 넘길 때마다 글이 바뀐다.
func _play_test_talk(with_choices: bool = false) -> void:
	var lines := []
	for i in 6:
		lines.append({"who": "narration" if i % 2 == 0 else "me", "text": "시험 줄 %d" % (i + 1)})
	var sc := {"screen": "place", "place": "", "display": "dialogue", "speakers": [], "lines": lines}
	if with_choices:
		sc["choices"] = [{"text": "하나", "next": "hub"}, {"text": "둘", "next": "hub"}, {"text": "셋", "next": "hub"}]
	ScriptDB._scenes["qa_talk"] = sc
	ok(main.talk.play("qa_talk"), "시험 대화 틂")
	await _frames(4)


func _talk_text() -> String:
	return (main.talk as TalkView)._box._text.text


func _settings_during_talk() -> void:
	await _play_test_talk()
	var t0 := _talk_text()
	await get_tree().create_timer(0.4).timeout
	await _click(main.top._gear)
	await _frames(3)
	ok(main.board.is_open and main.board.current() == "settings", "대화 중 톱니 -> 설정 판")
	ok(_talk_text() == t0, "톱니를 눌러도 대사 그대로")
	_no_overlap("설정 판")
	var sound := _row_button(main.board, Data.text("board.set_sound"))
	var was := Sfx.muted
	if sound != null:
		await _click(sound)
		await _frames(3)
		ok(Sfx.muted != was, "대화 중 설정 줄(소리)이 눌림")
		ok(_talk_text() == t0, "설정 줄을 눌러도 대사 그대로")
		Sfx.muted = true
	else:
		ok(false, "설정 판에서 소리 줄을 못 찾음")
	var x: Button = main.board.find_child("Close", true, false)
	await _click(x)
	await _frames(12)
	ok(not main.board.is_open, "대화 중 판 X -> 판 닫힘")
	ok(_talk_text() == t0, "판 X를 눌러도 대사 그대로")
	# 장면(빈 곳)을 누르면 넘어간다
	await get_tree().create_timer(0.4).timeout
	var st: Control = main.frame.talk_tap
	ok(st.visible, "장면 누름 칸이 대화 중에 켜짐")
	await _click(st, Vector2(main.frame.stage.get_global_rect().position.x + 120.0, 400.0))
	await _frames(3)
	ok(_talk_text() != t0, "장면 빈 곳을 누르면 대사 넘김")
	# 선택지가 있는 대화: 판이 선택지까지 비킴
	await _finish_talk()
	await _play_test_talk(true)
	for i in 10:
		if main.talk._box.has_choices:
			break
		await get_tree().create_timer(0.35).timeout
		await _click(main.talk._box._panel)
		await _frames(2)
	ok(main.talk._box.has_choices, "선택지까지 넘김")
	main.toggle("settings")
	await _frames(4)
	_no_overlap("선택지 + 설정 판")
	main.board.close()
	await _finish_talk()


func _rail_during_talk() -> void:
	await _play_test_talk()
	var t0 := _talk_text()
	await get_tree().create_timer(0.4).timeout
	await _click(main.frame.rail.button("bag"))
	await _frames(3)
	ok(main.board.is_open and main.board.owner_id == "bag", "대화 중 도구 줄 가방 -> 가방 판")
	ok(_talk_text() == t0, "도구 줄을 눌러도 대사 그대로")
	_no_overlap("가방 판")
	var mb: Control = main.frame.rail.button("map")
	if not main.board._panel.get_global_rect().has_point(mb.get_global_rect().get_center()):   # 대화창을 비키느라 판이 올라와 도구 줄을 덮으면 그 칸은 안 보임(판이 받음)
		await _click(mb)
		await _frames(4)
		ok(main.board.is_open and main.board.owner_id == "map", "가방 판이 열린 채 지도 -> 한 번에 지도 판")
	main.board.close()
	await _frames(12)
	await _finish_talk()
	# 대화 없을 때도 같은지
	main.toggle("bag")
	await _frames(3)
	await _click(main.frame.rail.button("map"))
	await _frames(4)
	ok(main.board.is_open and main.board.owner_id == "map", "(대화 없음) 판이 열린 채 다른 도구 줄 칸 -> 한 번에 그 판")
	main.board.close()
	await _frames(12)
	main.toggle("work")
	await _frames(3)
	await _click(main.frame.bottom.button("food"))
	await _frames(3)
	ok(main.board.is_open and main.board.owner_id == "food", "판이 열린 채 아래 바 다른 칸 -> 한 번에 그 판")
	main.board.close()
	await _frames(12)


func _card_layer() -> void:
	await _play_test_talk()
	var tv: TalkView = main.talk
	tv.show_card("", [{"kind": "line", "who": "narration", "text": "카드 줄", "scene": "qa_talk"}], false)
	await _frames(3)
	var card: EventCard = _find(main, "EventCard") as EventCard
	ok(card != null and card.z_index >= tv.z_index and card.get_index() > tv.get_index() and card.get_parent() == tv.get_parent(), "사건 카드가 대화창과 같은 층·뒤에 붙음(위에 그려지고 누름도 먼저)")
	if card != null:
		card.done.emit()
		card.queue_free()
	await _frames(3)
	await _finish_talk()


func _phone_talk() -> void:
	Game.set_flag("ui_phone_button", true)
	Game.set_flag("phone_opened", false)
	main.refresh(true)
	main.open_board("phone")
	await get_tree().create_timer(0.6).timeout
	var tv: TalkView = main.talk
	var ph: PhoneScreen = main.board._phone
	ok(ph != null and tv.visible and tv.entered.has("phone_first_open"), "휴대폰 첫 안내가 휴대폰 위에 뜸")
	if ph != null:
		var dev := ph._device.get_global_rect()
		var box_top := tv._box.get_global_rect().position.y - DialogueBox.TAB_H * 0.62
		ok(dev.end.y <= box_top + 1.0, "휴대폰 기기 아래 끝(%.0f)이 대화창 위(%.0f)" % [dev.end.y, box_top])
		var xr: Rect2 = ph._close.get_global_rect()
		ok(dev.encloses(xr), "휴대폰 닫기가 기기 안")
		ok(xr.end.y <= main.frame.bottom.get_global_rect().position.y, "휴대폰 닫기가 아래 바 위")
	await _finish_talk()
	await _frames(4)
	if ph != null and is_instance_valid(ph):
		ok(is_equal_approx(ph._group.scale.x, 1.0), "안내가 끝나면 휴대폰 원래 크기")
		var xr2: Rect2 = ph._close.get_global_rect()
		ok(ph._device.get_global_rect().encloses(xr2) and xr2.size.y >= 56.0, "닫기 기기 안·누름 칸 56 이상")
		await _click(ph._close)
		await get_tree().create_timer(0.4).timeout
		ok(not main.board.is_open, "휴대폰 닫기 누름 -> 닫힘")


func _reset_button() -> void:
	var rb: Button = main.frame.reset_btn
	await _frames(3)
	ok(rb != null and rb.visible, "[처음부터]가 기본 화면에서 보임")
	if rb == null:
		return
	var pill: Control = rb.get_node("Pill")
	ok(pill.size.x == rb.size.x and pill.size.y > 40.0, "[처음부터] 알약 바탕이 그려짐(%s)" % str(pill.size))
	ok(rb.size.y >= 56.0, "[처음부터] 누름 칸 56 이상")
	main.toggle("food")
	await _frames(2)
	ok(not rb.visible, "판이 열리면 [처음부터] 숨김")
	main.board.close()
	await _frames(12)
	ok(rb.visible, "판을 닫으면 다시 보임")
	await _play_test_talk()
	ok(not rb.visible, "대화 중에는 숨김")
	await _finish_talk()
	main.cards.open("today", "", main.top.get_global_rect())
	await _frames(3)
	ok(not rb.visible, "세부 카드가 뜨면 숨김")
	main.cards.close()
	await get_tree().create_timer(0.4).timeout


## 게임 단위(720 폭) 누름 칸. QA 수치(24·44·48·28·52)는 390 폭 사진 픽셀이라 ×1.85.
func _hit_sizes() -> void:
	await _play_test_talk(true)
	for i in 10:
		if main.talk._box.has_choices:
			break
		await get_tree().create_timer(0.35).timeout
		await _click(main.talk._box._panel)
		await _frames(2)
	var box: DialogueBox = main.talk._box
	for k in DialogueBox.TOOLS:
		var r := (box._tools[k] as Control).get_global_rect()
		ok(r.size.y >= 56.0, "대화창 %s 누름 칸 %.0f" % [k, r.size.y])
	for c in box._choices.get_children():
		ok((c as Control).size.y >= 56.0, "선택지 누름 칸 %.0f" % (c as Control).size.y)
	await _finish_talk()
	for id in BottomBar.IDS:
		var b: Button = main.frame.bottom.button(id)
		ok(b.size.y >= 56.0, "아래 바 %s 누름 칸 %.0f" % [id, b.size.y])
	main.toggle("settings")
	await _frames(3)
	var x: Button = main.board.find_child("Close", true, false)
	ok(x.size.y >= 56.0 and x.size.x >= 56.0, "판 X 누름 칸 %s" % str(x.size))
	main.board.close()
	await _frames(12)


func _texts() -> void:
	ok(Data.text("hud.full_at_next", {"t": "01:06"}) == "내일 01:06 가득", "내일 가득 글")
	var seen := []
	var tw := Juice.count(self, 0, 46000, 0.3, func(v: int) -> void: seen.append(Fmt.money(v)), Fmt.money_step(0, 46000))
	tw.custom_step(0.1)
	tw.custom_step(0.07)
	tw.custom_step(0.2)
	var mixed := seen.filter(func(s: String) -> bool: return s.contains("만") and s.contains(","))
	ok(seen.size() >= 2 and mixed.is_empty(), "세는 중 돈 표기에 만+쉼표 섞임 없음 %s" % str(seen))
	var txt := JSON.stringify(DetailsAct.job(Game.state, "job.stall"))
	ok(not txt.contains("한 번수") and (txt.contains("했어요") or txt.contains(Data.text("h2.times_none"))), "오늘 한 횟수 문구 자연스럽게 " + txt.substr(txt.find(Data.text("h2.today_times")), 40))


func _no_overlap(what: String) -> void:
	var box: DialogueBox = main.talk._box
	var br := box.get_global_rect()
	var top := br.position.y - box.extent() + br.size.y
	var panel: Control = main.board._panel
	var pr := panel.get_global_rect()
	ok(pr.end.y <= top + 1.0, "%s 아래 끝(%.0f)이 대화창·선택지 위(%.0f)" % [what, pr.end.y, top])


func _finish_talk() -> void:
	for guard in 60:
		var tv: TalkView = main.talk
		if not tv.visible:
			break
		if tv._box.has_choices:
			tv._box.picked.emit(maxi(0, tv._box.single_index()))
		elif not tv._waiting:
			tv._advance()
		await get_tree().process_frame
	await _frames(3)


func _row_button(root: Node, want: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		var bt := b as Button
		if not bt.is_visible_in_tree():
			continue
		var t := str(bt.get_meta("text", bt.text))
		for l in bt.find_children("*", "Label", true, false):
			t += "|" + (l as Label).text
		if want != "" and t.contains(want):
			return bt
		if want == "" and t.contains("소리"):
			return bt
	return null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _click(c: Control, at: Vector2 = Vector2(-1, -1)) -> void:
	if c == null:
		ok(false, "누를 칸 없음")
		return
	var pos := c.get_global_rect().get_center() if at.x < 0.0 else at
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		get_viewport().push_input(e, true)
		await get_tree().process_frame


func _find(root: Node, cls: String) -> Node:
	for c in root.find_children("*", "", true, false):
		var sc: Script = c.get_script()
		if sc != null and sc.get_global_name() == cls:
			return c
	return null
