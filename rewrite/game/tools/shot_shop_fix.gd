extends SceneTree
## 5편 QA 후속 사진 도구(DECISIONS 2026-12-22 '5편 QA 후속'): 후보(비용·비 오면·처분가) · 개업 확인(순자산 감소) · 휴업 장부와 입금 칸(남을 현금·정산 부족)
## · 입금 뒤 '다음 마감에 다시 열어' · 30일 정산 '정산 당시 순자산' · 폐업 확인(받는 돈·가게 전체 결과) · 폐업 뒤 최근 결과와 지난 가게를
## 휴대폰 화면비 375×812의 2배(750×1624)로 찍어 한 장에 붙인다. 결과: export/qa/mockups/5편_수정.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_shop_fix.gd

const W := 750
const H := 1624
const GAP := 24
const ORDER := ["choices", "confirm", "off", "reopen", "settle", "shut", "after"]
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
	s.cash = 4900000
	game.run({"t": "contract", "house": "h01", "type": "monthly"})
	s.cash = 4500000   # 개업(420만) 뒤 30만: 입금하면 다음 정산 부족 경고가 보이게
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
	_pass(s, 7 * DAY + 13 * 60)
	game.run({"t": "shop", "op": "out", "amount": Shop.balance(s) - 200000})
	_pass(s, s.clock + DAY)
	main.after_action(null)
	await _frames(3)
	main.open("shop")
	await _frames(3)
	await _scroll_to("ShopNext")
	await _shot("off")
	var need := int(Shop.next_info(s)["short"])
	game.run({"t": "shop", "op": "in", "amount": need + 10000})
	main.close_all()
	await _frames(2)
	main.open("shop")
	await _shot("reopen")
	main.close_all()
	_pass(s, s.next_settle)
	main.after_action(null)
	await _frames(3)
	await _scroll_to("SettleWorth")
	await _shot("settle")
	game.state.pending_settlement = {}
	main.close_all()
	await _frames(2)
	main.open("shop")
	await _frames(2)
	main.act({"t": "shop", "op": "shut"})
	await _shot("shut")
	main.close_all()
	await _frames(2)
	main.open("shop")
	await _frames(2)
	main.act({"t": "shop", "op": "shut"})
	await _frames(2)
	main.run_action({"t": "shop", "op": "shut"}, main.stack.back())   # [폐업하고 N원 받기]를 누른 것과 같은 길
	await _shot("after")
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
	sheet.save_png(out_dir.path_join("5편_수정.png"))
	print("사진: 5편_수정.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	quit()


## 맨 위 장에서 이름으로 칸을 찾아 스크롤을 그 칸까지 내린다.
func _scroll_to(name: String) -> void:
	var page: Control = main.stack.back()
	var c := page.find_child(name, true, false) as Control
	var sc := page.get("scroll") as ScrollContainer
	if c != null and sc != null:
		sc.ensure_control_visible(c)
	await _frames(2)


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
