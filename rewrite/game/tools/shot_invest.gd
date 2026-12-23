extends SceneTree
## 4편 사진 도구(게임 시간 시세판): 증권 화면(기준 시각·뉴스와 그 갱신 등락·보유 내역) · 사기 확인창('N원에 사기') ·
## 30일 정산(주식 평가액 한 줄·미납 안내) · 첫날 잠긴 [돈] 안내(탭 위 말풍선)를
## 휴대폰 화면비 375×812의 2배(750×1624)로 찍어 한 장에 붙인다. 결과: export/qa/mockups/4편_수정.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_invest.gd

const W := 750
const H := 1624
const GAP := 24
const ORDER := ["stocks", "confirm", "settle", "lock"]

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
	# 잠긴 돈 탭 안내(첫날)
	game.start_life("somi")
	main.start_play()
	await _frames(5)
	_tap(main.base.find_child("Tab_money", true, false) as Button)
	await _shot("lock")
	var hint: Node = main.fx.get_node_or_null("LockHint")
	if hint != null:
		hint.free()
	# 증권: 계약 뒤 며칠 지나 사 둔 주식
	var s: GameState = game.state
	s.seed = 12345
	s.cash = 3000000
	game.run({"t": "contract", "house": "h01", "type": "monthly"})
	s.clock = 6 * 1440 + 9 * 60
	game.run({"t": "stock", "op": "buy", "id": "naenom", "qty": 4})
	game.run({"t": "stock", "op": "buy", "id": "kubbang", "qty": 6})
	s.clock = 11 * 1440 + 8 * 60
	game.touch()
	main.after_action(null)
	await _frames(3)
	main.open("stocks")
	await _frames(3)
	main.stack.back().call("choose", "naenom")
	await _shot("stocks")
	main.act({"t": "stock", "op": "buy", "id": "kubbang", "qty": 2, "price": Market.price(s, "kubbang")})
	await _shot("confirm")
	main.close_all()
	await _frames(3)
	# 30일 정산: 현금이 모자라 미납이 생기고 주식이 남은 경우
	s.cash = 0
	Life.pass_boundaries(s, s.clock, s.next_settle)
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
	sheet.save_png(out_dir.path_join("4편_수정.png"))
	print("사진: 4편_수정.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	quit()


func _tap(b: Button) -> void:
	if b == null:
		return
	var pos := b.get_global_rect().get_center()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		root.push_input(e, true)


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func _frames(n: int) -> void:
	for k in n:
		await process_frame
