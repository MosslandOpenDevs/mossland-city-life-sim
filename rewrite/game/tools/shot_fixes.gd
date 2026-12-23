extends SceneTree
## 1~3편 플레이 테스트 수정 사진 도구: 4개 화면을 375×812의 2배(750×1624)로 찍어 한 장에 붙인다.
##   지도의 [부동산] 길 · 매매 집 상세 견적(대출 없이 / 대출 가정) · 큰 금액 상단(1,095만 원) · 일 목록 '끝나면 쓰러져'
## 결과: export/qa/mockups/테스트수정.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_fixes.gd

const W := 750
const H := 1624
const GAP := 24
const ORDER := ["map", "house_detail", "big_cash", "jobs_warn"]

var shots: Dictionary = {}
var main: Control
var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(W, H)
	game = root.get_node("Game")
	game.save_path = "user://test_shot.json"
	game.settings["skip_intro"] = true
	Motion.set_enabled(false)
	main = load("res://ui/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	game.start_life("somi")
	main.start_play()
	main.go_tab("map")
	await _shot("map")
	main.close_all()
	game.state.cash = 20000000
	main.push(load("res://ui/screens/house_detail_page.gd").new("h03", "sale"))
	await _shot("house_detail")
	main.close_all()
	game.state.cash = 10956944
	game.touch()
	main.after_action(null)
	await _shot("big_cash")
	game.state.cash = 100000
	game.state.hp = WorkCalc.hp_cost(game.state, Db.job("cafe")) - 3.0
	game.state.full = 100.0
	main.after_action(null)
	main.go_tab("work")
	await _shot("jobs_warn")
	var sheet := Image.create(GAP + ORDER.size() * (W + GAP), H + GAP * 2, false, Image.FORMAT_RGB8)
	sheet.fill(UiKit.BG.darkened(0.3))
	var i := 0
	for name: String in ORDER:
		if shots.has(name):
			var img: Image = shots[name]
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, mini(W, img.get_width()), mini(H, img.get_height())), Vector2i(GAP + i * (W + GAP), GAP))
		i += 1
	var out_dir := ProjectSettings.globalize_path("res://").path_join("../export/qa/mockups")
	DirAccess.make_dir_recursive_absolute(out_dir)
	sheet.save_png(out_dir.path_join("테스트수정.png"))
	print("사진: 테스트수정.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	quit()


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func _frames(n: int) -> void:
	for k in n:
		await process_frame
