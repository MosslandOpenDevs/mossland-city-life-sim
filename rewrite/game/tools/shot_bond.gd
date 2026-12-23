extends SceneTree
## 6편 사진 도구: 연락처 처음(세 사람 단골 일터 사람·휴일 코스) · 안부 뒤(첫 답장·친구 도장) · 국밥 확인창 · 첫 약속 뒤(국밥 장면·행복 튐·약속 도장)
## · 최봄과 해변 여행 · 메인(첫 단골 뒤 취미 칸)을 휴대폰 화면비 375×812의 2배(750×1624)로 찍어 한 장에 붙인다.
## 결과: export/qa/mockups/6편.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_bond.gd

const W := 750
const H := 1624
const GAP := 24
const ORDER := ["open", "meet", "confirm", "promise", "beach", "main"]
const DAY := 1440

var shots: Dictionary = {}
var main: Control
var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(W, H)
	create_timer(120.0).timeout.connect(func() -> void: quit(1))
	game = root.get_node("Game")
	game.save_path = "user://test_shot.json"
	game.settings["skip_intro"] = true
	Motion.set_enabled(false)
	main = load("res://ui/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	game.start_life("somi")
	main.start_play()
	await _frames(3)
	var s: GameState = game.state
	s.seed = 1357
	s.cash = 420000
	s.clock = 8 * DAY + 10 * 60
	s.regulars = {"cafe": s.clock, "bookstore": s.clock, "moonlight": s.clock}
	s.place_counts = {"cafe": 5, "bookstore": 5, "moonlight": 5}
	game.touch()
	main.after_action(null)
	await _frames(3)
	main.go_tab("people")
	await _shot("open")
	main.act({"t": "bond", "op": "ask", "who": "yunseo"})
	await _frames(4)
	await _shot("meet")
	game.run({"t": "bond", "op": "ask", "who": "bom"})
	main.close_all()
	main.go_tab("people")
	await _frames(2)
	main.act({"t": "bond", "op": "go", "course": "gukbap", "with": "yunseo"})
	await _shot("confirm")
	var sheet_btn: Node = main.stack.back().find_child("Execute", true, false)
	if sheet_btn != null:
		(sheet_btn as Button).pressed.emit()
	await _frames(4)
	await _shot("promise")
	main.close_all()
	main.go_tab("people")
	await _frames(2)
	main.act({"t": "bond", "op": "go", "course": "beach", "with": "bom"})
	await _frames(4)
	(main.stack.back().find_child("Execute", true, false) as Button).pressed.emit()
	await _frames(4)
	await _shot("beach")
	main.close_all()
	s.location = Life.home_place(s)
	game.touch()
	main.after_action(null)
	await _shot("main")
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
	sheet.save_png(out_dir.path_join("6편.png"))
	print("사진: 6편.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	quit()


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func _frames(n: int) -> void:
	for k in n:
		await process_frame
