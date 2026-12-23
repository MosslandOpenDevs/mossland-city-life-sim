extends Node
## 홈·대화 사진(2026-12-16 밤 화면 예시 스타일). 720×1280 창에서 찍고 원본과 0.54배를 함께 남긴다.
## 결과: test-output/game/first-version-screens/220~_*_회색.png (바탕 숯회색 + 큰 아이콘 알약 확인용)

var main: Node
var out := ""


func _ready() -> void:
	out = ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	get_window().size = Vector2i(720, 1280)
	SaveStore.remove()
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	_find(main.over, "TitleView").started.emit()
	var shot_arrive := false
	var shot_sheet := false
	var shot_choices := false
	for guard in 600:
		await get_tree().create_timer(0.05).timeout
		if int(Game.state.get("money", 0)) > 0:
			break
		var form: Node = _find(main.over, "FormView")
		if form != null:
			await _shot("_skip")
			form._submit()
			continue
		var tv: TalkView = main.talk
		if tv.visible and tv._intro_choices.get_child_count() > 0:
			tv._pick(0)
			continue
		if tv.visible and tv.runner.scene_id == "day1_arrive" and tv._box._text.text.contains("단칸방") and not shot_arrive:
			shot_arrive = true
			await get_tree().create_timer(1.2).timeout
			await _shot("_x")
		var ms: MapScreen = main.board._map_screen if main.board.is_open else null
		if ms != null and ms._sheet_up and ms._go.visible and not main._sliding:
			if not shot_sheet:
				shot_sheet = true
				await get_tree().create_timer(0.6).timeout
				await _shot("_skip")
			ms._go.pressed.emit()
			await get_tree().create_timer(2.0).timeout
			continue
		if tv.visible and tv._box.has_choices and tv._box._choices.get_child_count() > 1:
			if not shot_choices:
				shot_choices = true
				await get_tree().create_timer(0.6).timeout
				await _shot("221_대화_회색")
			tv._box.picked.emit(0)
		elif tv.visible and tv._box.has_choices:
			tv._box.picked.emit(tv._box.single_index())
		elif tv.visible:
			tv._advance()
	for guard in 60:   # 첫 돈 사건 카드
		await get_tree().create_timer(0.05).timeout
		if _find(main, "EventCard") != null:
			await get_tree().create_timer(1.6).timeout
			await _shot("_x")
			break
		var tv: TalkView = main.talk
		if tv.visible and not tv._box.has_choices:
			tv._advance()
	_drain()
	await get_tree().create_timer(1.0).timeout
	await _drain_wait()
	main.board.close()
	await get_tree().create_timer(0.8).timeout
	await _shot("220_홈_회색")
	await _tap(main.frame.bottom.button("here"))
	await get_tree().create_timer(0.8).timeout
	await _shot("_x")
	main.board.close()
	await get_tree().create_timer(0.4).timeout
	await _tap(main.top.cell("energy"))
	await get_tree().create_timer(0.5).timeout
	await _shot("223_세부카드_회색")
	get_tree().quit()


func _tap(c: Control) -> void:
	var pos := c.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		get_viewport().push_input(e, true)
		await get_tree().process_frame


func _drain() -> void:
	_close_cards()


func _drain_wait() -> void:
	for guard in 80:
		_close_cards()
		var tv: TalkView = main.talk
		if not tv.visible and _find(main, "EventCard") == null:
			return
		if tv._box.has_choices:
			tv._box.picked.emit(tv._box._choices.get_child_count() - 1)
		elif tv.visible:
			tv._advance()
		await get_tree().create_timer(0.08).timeout


func _shot(name: String) -> void:
	if name.begins_with("_"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(out)
	img.save_png(out + name + ".png")


func _close_cards() -> void:
	var card: Node = _find(main, "EventCard")
	while card != null:
		card.done.emit()
		card.get_parent().remove_child(card)
		card.queue_free()
		card = _find(main, "EventCard")


func _find(root: Node, cls: String) -> Node:
	for c in root.get_children():
		if (c.get_script() != null and (c.get_script() as Script).get_global_name() == cls):
			return c
		var f := _find(c, cls)
		if f != null:
			return f
	return null
