extends Node
## 이민 서류 팝업 사진(창을 띄워 찍음). 390x844 폰 크기. 실행: 고도 --path . res://tests/shot_form.tscn
## 결과: test-output/game/first-version-screens/서류_B_확정.png

var main: Node
var out := ""


func _ready() -> void:
	out = ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	get_window().size = Vector2i(390, 844)
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2:
		var f: Dictionary = UiStyle.cfg()["form"]
		f["side"] = float(args[0])
		f["bottom"] = float(args[1])
	SaveStore.remove()
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	var title: Node = _find(main.over, "TitleView")
	title.started.emit()
	var form: Node = null
	for guard in 80:
		await get_tree().create_timer(0.05).timeout
		form = _find(main.over, "FormView")
		if form != null:
			break
		var tv: TalkView = main.talk
		if tv.visible and tv._box.has_choices:
			tv._box.picked.emit(0)
		elif tv.visible:
			tv._advance()
	print("FORM found=", form != null, " form.size=", form.size, " over=", main.over.size, " talkvis=", main.talk.visible, " talkmode=", main.talk._mode)
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(out)
	img.save_png(out + ("서류_여백_%s.png" % OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() >= 2 else "서류_B_확정.png"))
	print("SHOT ", img.get_size())
	get_tree().quit()


func _find(root: Node, cls: String) -> Node:
	for c in root.get_children():
		if (c.get_script() != null and (c.get_script() as Script).get_global_name() == cls):
			return c
		var f := _find(c, cls)
		if f != null:
			return f
	return null
