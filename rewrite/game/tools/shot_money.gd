extends SceneTree
## 3편 사진 도구: 매매 집 상세(대출 조건) · 대출 이사 확인창 · 무대 반응(대출 도장, 뜰안아파트 장면) · 돈 탭(대출·차)을
## 휴대폰 화면비 375×812의 2배(750×1624)로 찍어 한 장에 붙인다. 결과: export/qa/mockups/3편.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_money.gd

const W := 750
const H := 1624
const GAP := 24
const ORDER := ["detail", "confirm", "react", "money"]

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
	var s: GameState = game.state
	s.cash = 20000000
	game.run({"t": "contract", "house": "h01", "type": "monthly"})
	game.run({"t": "car", "op": "buy", "id": "mwoning"})
	s.clock += 9 * 60   # 오후 빛
	game.touch()
	main.after_action(null)
	await _frames(3)
	main.go_tab("money")
	main.push(load("res://ui/screens/house_detail_page.gd").new("h03", "sale"))
	await _shot("detail")
	main.close_all()
	var spec := {"t": "contract", "house": "h03", "type": "sale", "loan": Bank.loan_limit(Db.house("h03"))}
	main.confirm(spec)
	await _shot("confirm")
	main.close_all()
	Motion.set_enabled(true)
	main.run_action(spec, null)
	s.location = s.home   # 사진에는 새 집(뜰안아파트) 장면 위의 도장이 보이게
	main.base.refresh()
	await _frames(14)
	await _shot("react")
	Motion.finish_all()
	Motion.set_enabled(false)
	await _frames(3)
	main.go_tab("money")
	await _shot("money")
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
	sheet.save_png(out_dir.path_join("3편.png"))
	print("사진: 3편.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	quit()


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func _frames(n: int) -> void:
	for k in n:
		await process_frame
