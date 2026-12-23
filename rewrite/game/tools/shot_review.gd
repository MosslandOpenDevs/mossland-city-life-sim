extends SceneTree
## UI 검토 사진 도구(2026-12-21): 전 화면을 한 크기로 낱장 찍어 지정한 폴더에 둔다. 전후 붙이기는 tools/join_review.py.
##   제목 · 캐릭터 고르기 · 첫날 안내 · 집 메인 · 해설 말풍선 · 밖 메인 · 지도 · 일 · 돈 · 사람 · 나 · 확인창 · 정산
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_review.gd -- <폭> <높이> <폴더>
##   폭·높이는 휴대폰 pt의 2배로 준다(375×812 → 750 1624, 360×640 → 720 1280).

var main: Control
var game: Node
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(int(a[0]), int(a[1]))
	out = a[2]
	create_timer(90.0).timeout.connect(func() -> void: quit(1))   # 오류로 멈추면 저절로 끝낸다
	DirAccess.make_dir_recursive_absolute(out)
	game = root.get_node("Game")
	game.save_path = "user://test_shot_review.json"
	game.settings["skip_intro"] = true
	Motion.set_enabled(false)
	main = load("res://ui/main.tscn").instantiate()
	root.add_child(main)
	await _shot("01_title")
	main.show_base(load("res://ui/screens/char_select_screen.gd").new())
	await _shot("02_select")
	game.start_life("somi")
	main.show_base(load("res://ui/screens/intro_screen.gd").new())
	await _shot("03_intro")
	main.start_play()
	await _shot("04_home")
	main.base.call("_on_help")
	await _shot("05_helper")
	(main.base.stage.bubble as Control).visible = false
	main.run_action({"t": "work", "id": "cafe"}, null)
	Motion.finish_all()
	main.after_action(null)
	await _shot("06_outside")
	main.go_tab("map")
	await _shot("07_map")
	main.go_tab("work")
	await _shot("08_work")
	main.close_all()
	main.push(load("res://ui/screens/money_page.gd").new())
	await _shot("09_money")
	main.close_all()
	main.push(load("res://ui/screens/people_page.gd").new())
	await _shot("10_people")
	main.close_all()
	main.open("me")
	await _shot("11_me")
	main.close_all()
	game.state.cash = 3000000
	main.confirm({"t": "contract", "house": "h01", "type": "monthly"})
	await _shot("12_confirm")
	main.close_all()
	Life._settle(game.state, game.state.clock)
	main.after_action(null)
	await _shot("13_settle")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot_review.json"))
	print("사진 %s" % out)
	quit()


func _shot(name: String) -> void:
	for k in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
