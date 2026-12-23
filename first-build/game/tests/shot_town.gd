extends Node
## 동네 지도 사진(창을 띄워 찍음). 400×780 창. 결과: test-output/game/first-version-screens/61~65_*.png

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
	await get_tree().create_timer(0.5).timeout
	main.refresh(true)
	Game.set_flag("day1_roomed", true)
	Game.state["place"] = "bungeoppang_stall"
	main.refresh(true)
	main.open_board("map")
	await get_tree().create_timer(0.8).timeout
	await _shot("61_동네지도_NPC골목.png")
	await _pick("gukbap")
	await _shot("62_장소시트_국밥집.png")
	await _pick("pharmacy")
	await _shot("63_닫힌곳_약국.png")
	main.board.close()
	await get_tree().create_timer(0.4).timeout
	main.open_board("map", "city_gate")
	await get_tree().create_timer(0.6).timeout
	await _shot("64_세계지도_동네보기.png")
	main.board._cmd({"page": ["town", "city_gate"]})
	await get_tree().create_timer(0.8).timeout
	await _shot("65_동네지도_시티게이트.png")
	await _pick("convenience")
	await _shot("66_다른동_장소시트_편의점.png")
	await _pick("realty")
	await _shot("67_닫힌곳_부동산.png")
	get_tree().quit()


func _pick(id: String) -> void:
	main.board.map_view.picked.emit(id)
	await get_tree().create_timer(0.6).timeout


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute((out + name).get_base_dir())
	img.save_png(out + name)


## 앱 첫 안내 대화가 뜨면 넘긴다(사진은 앱 화면만).
func _drain() -> void:
	var tv: TalkView = main.talk
	for guard in 20:
		if not tv.visible:
			return
		if tv._box.has_choices:
			tv._box.picked.emit(0)
		else:
			tv._advance()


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
