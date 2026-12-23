extends Node
## QA_1217 고침 확인 사진(창을 띄워 찍음, 390×844). 결과: test-output/game/QA_1217/고침_<번호>.png
## 실행: 고도 --path . res://tests/shot_qa1217.tscn

var main: Node
var out := ""


func _ready() -> void:
	out = ProjectSettings.globalize_path("res://").path_join("../test-output/game/QA_1217/")
	get_window().size = Vector2i(390, 844)
	SaveStore.path = "user://shot_qa1217.json"
	SaveStore.remove()
	Sfx.muted = true
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	_find(main.over, "TitleView").started.emit()
	await _to_home()
	# 1 대화 중 설정 판: 판이 대화창·선택지 위에서 끝남
	await _play_test_talk(true)
	for i in 10:
		if main.talk._box.has_choices:
			break
		main.talk._advance()
		await _wait(0.1)
	main.top._gear.pressed.emit()
	await _wait(0.6)
	await _shot("고침_1")
	main.board.close()
	await _finish_talk()
	# 2 사건 카드가 대화창 위 / 휴대폰 안내: 기기가 대화창 위, 닫기는 기기 안
	await _play_test_talk()
	(main.talk as TalkView).show_card("res://assets/art/events/ev_first_pay.webp", [{"kind": "line", "who": "narration", "style": "card_title", "text": "첫 알바비가 들어왔다!", "scene": "qa_talk"}, {"kind": "line", "who": "narration", "text": "카드 아래 줄이 가리지 않는지 보는 시험 줄.", "scene": "qa_talk"}], false)
	await _wait(0.8)
	await _shot("고침_2_카드")
	var card: Node = _find(main, "EventCard")
	if card != null:
		card.done.emit()
		card.queue_free()
	await _finish_talk()
	Game.set_flag("ui_phone_button", true)
	Game.set_flag("phone_opened", false)
	main.refresh(true)
	main.open_board("phone")
	await _wait(0.8)
	await _shot("고침_2_휴대폰안내")
	await _finish_talk()
	await _wait(0.5)
	await _shot("고침_2_휴대폰")
	main.board.close()
	await _wait(0.5)
	# 3 [처음부터]: 기본 화면에서만, 바탕 있음
	await _shot("고침_3_기본화면")
	main.open_board("map")
	await _wait(0.6)
	await _shot("고침_3_지도")
	main.board.close()
	await _wait(0.4)
	# 4 누름 칸(빨간 테 = 누름 칸, 보이는 크기는 그대로)
	await _play_test_talk(true)
	for i in 10:
		if main.talk._box.has_choices:
			break
		main.talk._advance()
		await _wait(0.1)
	await _wait(0.3)
	var marks := _mark_hits()
	await _shot("고침_4_누름칸")
	for m in marks:
		m.queue_free()
	await _finish_talk()
	# 5 판이 열린 채 다른 도구 줄 칸 한 번 -> 새 판
	main.toggle("bag")
	await _wait(0.5)
	main.frame.rail.button("map").pressed.emit()
	await _wait(0.6)
	await _shot("고침_5_가방에서지도한번")
	main.board.close()
	await _wait(0.4)
	# 6 내일 가득
	Game.state["energy"] = 54.0
	main.top.refresh()
	main.top._gauge("energy", 54, 0.54, Data.text("hud.full_at_next", {"t": "01:06"}))
	await _wait(0.3)
	await _shot("고침_6_내일가득")
	# 7 세는 중 돈
	Game.state["money"] = int(Game.state.get("money", 0)) + 46000
	main.top._on_money(46000)
	await _wait(0.12)
	await _shot("고침_7_세는중")
	await _wait(0.8)
	# 8 오늘 1번 했어요(일 세부 카드)
	main.cards.open("job", "job.stall", main.frame.bottom.button("work").get_global_rect())
	await _wait(0.6)
	await _shot("고침_8_오늘횟수")
	print("SHOT 끝")
	SaveStore.remove()
	get_tree().quit()


func _mark_hits() -> Array:
	var list: Array = []
	var box: DialogueBox = main.talk._box
	var targets: Array = []
	for k in DialogueBox.TOOLS:
		targets.append(box._tools[k])
	targets.append_array(box._choices.get_children())
	for id in BottomBar.IDS:
		targets.append(main.frame.bottom.button(id))
	for t in targets:
		var c := t as Control
		var r := ReferenceRect.new()
		r.border_color = Color(1, 0, 0)
		r.border_width = 2.0
		r.editor_only = false
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.z_index = 10
		main.frame.stage.add_child(r)
		r.global_position = c.get_global_rect().position
		r.size = c.get_global_rect().size / main.frame.stage.get_global_transform().get_scale()
		list.append(r)
	return list


func _play_test_talk(with_choices: bool = false) -> void:
	var lines := []
	for i in 6:
		lines.append({"who": "narration" if i % 2 == 0 else "me", "text": "시험 줄 %d. 대화 중에도 판 단추가 눌리는지 본다." % (i + 1)})
	var sc := {"screen": "place", "place": "", "display": "dialogue", "speakers": [], "lines": lines}
	if with_choices:
		sc["choices"] = [{"text": "하나", "next": "hub"}, {"text": "둘", "next": "hub"}, {"text": "셋", "next": "hub"}]
	ScriptDB._scenes["qa_talk"] = sc
	main.talk.play("qa_talk")
	await _wait(0.3)


func _to_home() -> void:
	for guard in 600:
		await _wait(0.03)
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
			if int(Game.state.get("money", 0)) > 0:
				break
			continue
		if tv._intro_choices.get_child_count() > 0:
			tv._pick(int(tv._intro_choices.get_child(0).get_meta("index")))
		elif tv._box.has_choices:
			tv._box.picked.emit(maxi(0, tv._box.single_index()))
		elif not tv._waiting:
			tv._advance()
	await _wait(0.5)
	main.board.close()
	main.cards.close()
	await _wait(0.8)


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
	await _wait(0.3)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("SHOT ", name)


func _find(root: Node, cls: String) -> Node:
	for c in root.find_children("*", "", true, false):
		var sc: Script = c.get_script()
		if sc != null and sc.get_global_name() == cls:
			return c
	return null
