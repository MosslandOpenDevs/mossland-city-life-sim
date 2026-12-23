extends SceneTree
## 5편 사진 도구: 가게 후보(세 장면) · 개업 확인창 · 영업 중 장부 · 잠에서 깬 메인(띠에 마감 한 줄) · 휴업 장부 · 30일 정산 '내 가게'를
## 휴대폰 화면비 375×812의 2배(750×1624)로 찍어 한 장에 붙인다. 결과: export/qa/mockups/5편.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_shop.gd

const W := 750
const H := 1624
const GAP := 24
const ORDER := ["choices", "confirm", "ledger", "main", "off", "settle"]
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
	game.start_life("narae")
	main.start_play()
	await _frames(3)
	var s: GameState = game.state
	s.seed = 2468
	s.cash = 6200000
	game.run({"t": "contract", "house": "h01", "type": "monthly"})
	s.clock = 3 * DAY + 11 * 60
	game.touch()
	main.after_action(null)
	await _frames(3)
	main.open("shop")
	await _shot("choices")
	main.act({"t": "shop", "op": "open", "id": "toast"})
	await _shot("confirm")
	main.close_all()
	await _frames(2)
	game.run({"t": "shop", "op": "open", "id": "toast"})
	_pass(s, 9 * DAY + 13 * 60)   # 5일 06시 영업 시작, 6~10일 06시 마감(5번째는 손님 적은 날)
	main.after_action(null)
	await _frames(3)
	main.open("shop")
	await _shot("ledger")
	main.close_all()
	s.location = Life.home_place(s)
	s.clock = 9 * DAY + 22 * 60
	s.last_wake = 9 * DAY + 6 * 60
	s.hp = 40.0
	game.run({"t": "act", "id": "sleep"})
	main.after_action(null)
	await _shot("main")
	game.run({"t": "shop", "op": "out", "amount": Shop.balance(s) - 200000})
	_pass(s, s.clock + DAY)
	main.after_action(null)
	await _frames(3)
	main.open("shop")
	await _shot("off")
	main.close_all()
	game.run({"t": "shop", "op": "in", "amount": 500000})
	_pass(s, s.next_settle)
	main.after_action(null)
	await _frames(3)
	await _shot("settle")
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
	sheet.save_png(out_dir.path_join("5편.png"))
	print("사진: 5편.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	quit()


func _pass(s: GameState, t1: int) -> void:
	var t0 := s.clock
	s.clock = t1
	Life.pass_boundaries(s, t0, t1)
	game.touch()


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func _frames(n: int) -> void:
	for k in n:
		await process_frame
