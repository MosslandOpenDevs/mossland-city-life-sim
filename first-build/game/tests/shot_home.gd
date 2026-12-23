extends Node
## 기본 화면 사진(390x844). 인자 = hud 색 알파 두 자리(예 66, 없으면 E6).
## 실행: 고도 --path . res://tests/shot_home.tscn -- E6
## 결과: test-output/game/first-version-screens/반투명_<알파>.png. 두 번째 인자 "state" = 체력이 가득이 아니고 외상·타이머가 뜬 상태 사진 상단_A확정_상태.png.

var main: Node


func _ready() -> void:
	var dir := "E6"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		dir = args[0]
	var state := args.size() > 1 and args[1] == "state"
	(UiStyle.cfg()["colors"] as Dictionary)["hud"] = "#2B2A28" + dir
	get_window().size = Vector2i(390, 844)
	SaveStore.remove()
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	_find(main.over, "TitleView").started.emit()
	for guard in 400:
		await get_tree().create_timer(0.05).timeout
		var form: Node = _find(main.over, "FormView")
		if form != null:
			await get_tree().create_timer(0.5).timeout
			form._submit()
			continue
		var tv: TalkView = main.talk
		if tv.visible and tv.runner.scene_id == "day1_arrive":
			break
		if tv.visible and tv._box.has_choices:
			tv._box.picked.emit(tv._box.single_index())
		elif tv.visible:
			tv._advance()
	var tv2: TalkView = main.talk
	for guard in 200:   # 대화를 끝까지 넘겨 대화 없는 기본 화면까지
		if not tv2.visible:
			break
		if tv2._box.has_choices:
			tv2._box.picked.emit(tv2._box.single_index())
		else:
			tv2._advance()
		await get_tree().create_timer(0.05).timeout
	await get_tree().create_timer(1.0).timeout
	main.board.close()   # 첫 지도 판이 열려 있으면 닫아 대화 없는 기본 홈
	await get_tree().create_timer(1.0).timeout
	var out := ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	DirAccess.make_dir_recursive_absolute(out)
	var file := "반투명_%s.png" % dir
	if state:   # 체력 74(가득 시각이 뜸) + 외상 + 쓰러져 쉬는 중 타이머
		Game.state["energy"] = 74.0
		Game.state["owed"] = 123000
		Game.state["blocked_until"] = Clock.now() + 3.0 * 3600.0
		main.top.refresh()
		await get_tree().create_timer(0.5).timeout
		file = "상단_A확정_상태.png"
	get_viewport().get_texture().get_image().save_png(out + file)
	print("SHOT ", file)
	get_tree().quit()


func _find(root: Node, cls: String) -> Node:
	if root.get_class() == cls or (root.get_script() != null and root.get_script().get_global_name() == cls):
		return root
	for c in root.get_children():
		var f := _find(c, cls)
		if f != null:
			return f
	return null
