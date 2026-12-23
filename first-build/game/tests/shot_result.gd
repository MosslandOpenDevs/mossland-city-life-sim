extends Node
## 결과 카드(첫 돈 카드) 사진: 닫기 ✕, 숫자 상자, 까닭 펼침 전·후 카드 크기. 결과: test-output/game/first-version-screens/180_*.png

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
	_find(main.over, "TitleView").started.emit()
	var card: Node = null
	for guard in 200:
		await get_tree().create_timer(0.05).timeout
		card = _find(main, "EventCard")
		if card != null and card.find_child("Close", true, false) != null and int(Game.state.get("money", 0)) > 0:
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
	await get_tree().create_timer(2.0).timeout
	card = _find(main, "EventCard")
	print("카드 ", card != null, " 닫기 ", card != null and card.find_child("Close", true, false) != null)
	if card == null:
		get_tree().quit()
		return
	var panel: Control = card.get_child(1).get_child(0)
	var r0 := panel.get_global_rect()
	await _shot("180_결과카드_접힘.png")
	var rows: Array = card.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("text"))
	print("줄 ", rows.size())
	if rows.size() > 1:
		(rows[1] as Button).pressed.emit()
		await get_tree().create_timer(0.3).timeout
		await _shot("181_결과카드_펼침.png")
		print("크기 변화 ", panel.get_global_rect().size - r0.size, " 위치 변화 ", panel.get_global_rect().position - r0.position)
	var cb: Button = card.find_child("Close", true, false)
	print("닫기 이름 ", cb.name, " 크기 ", cb.size, " 막힘 ", cb.disabled)
	get_tree().quit()


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + name)


func _find(root: Node, cls: String) -> Node:
	for c in root.get_children():
		if (c.get_script() != null and (c.get_script() as Script).get_global_name() == cls):
			return c
		var f := _find(c, cls)
		if f != null:
			return f
	return null
