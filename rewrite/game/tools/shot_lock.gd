extends SceneTree
## 잠긴 탭 사진(2026-12-21): 첫날 메인에서 잠긴 [돈]을 누른 뒤 안내가 뜬 모습을 한 장 찍는다.
## 실행: 고도 --path game --position -20000,-20000 -s res://tools/shot_lock.gd -- <폭> <높이> <저장 파일.png>

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(int(a[0]), int(a[1]))
	create_timer(60.0).timeout.connect(func() -> void: quit(1))
	var game := root.get_node("Game")
	game.save_path = "user://test_shot_lock.json"
	game.settings["skip_intro"] = true
	Motion.set_enabled(false)
	var main: Control = load("res://ui/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	game.start_life("somi")
	main.start_play()
	for k in 5:
		await process_frame
	var b := main.base.find_child("Tab_money", true, false) as Button
	var pos := b.get_global_rect().get_center()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		root.push_input(e, true)
	for k in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[2])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot_lock.json"))
	quit()
