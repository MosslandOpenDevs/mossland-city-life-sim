extends Node
## [이동] 흐름 사진 줄(창을 띄워 찍음). 400×780 창, 0.05초마다 40장. 결과: test-output/game/first-version-screens/이동_<SHOT_TAG>/

var main: Node
var out := ""


func _ready() -> void:
	out = ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	get_window().size = Vector2i(400, 780)
	SaveStore.remove()
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	var title: Node = _find(main.over, "TitleView")
	title.started.emit()
	for guard in 80:
		await get_tree().create_timer(0.05).timeout
		if int(Game.state.get("money", 0)) > 0:
			break
		var form: Node = _find(main.over, "FormView")
		if form != null:
			form._submit()
			continue
		var tv: TalkView = main.talk
		if tv.visible and tv._intro_choices.get_child_count() > 0:
			tv._pick(0)
		elif tv.visible and tv._box.has_choices:
			tv._box.picked.emit(0)
		elif tv.visible:
			tv._advance()
	await get_tree().create_timer(1.5).timeout
	# 첫 일 뒤 장면을 모두 넘기고 집세 이야기를 바로 튼다
	for guard in 40:
		_close_cards()
		var tv: TalkView = main.talk
		if not tv.visible:
			break
		if tv._box.has_choices:
			tv._box.picked.emit(tv._box._choices.get_child_count() - 1)
		else:
			tv._advance()
		await get_tree().create_timer(0.05).timeout
	_close_cards()
	main.board.close()
	var tag := OS.get_environment("SHOT_TAG") if OS.get_environment("SHOT_TAG") != "" else "전"
	main.open_board("map", "city_gate")
	await get_tree().create_timer(0.8).timeout
	main.run_cmd({"travel": "city_gate", "vehicle": "walk"})
	for i in 40:
		await _shot("이동_%s/%02d.png" % [tag, i])
		await get_tree().create_timer(0.05).timeout
	get_tree().quit()


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute((out + name).get_base_dir())
	img.save_png(out + name)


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
