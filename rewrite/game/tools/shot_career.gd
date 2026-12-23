extends SceneTree
## 2편 사진 도구: 정규직 공고(취업) · 지원 결과 · 승진 확인 · 직장 앞 메인을 휴대폰 화면비 375×812의 2배(750×1624)로 찍어 한 장에 붙인다.
## 결과: export/qa/mockups/2편.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_career.gd

const W := 750
const H := 1624
const GAP := 24
const ORDER := ["apply", "result", "promote", "at_work"]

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
	s.contract = {"house": "h17", "type": "monthly", "start": s.clock, "deposit": 1680000, "rent_period": 280000}
	s.home = "house:h17"
	s.careers["서비스"] = 62 * 60
	Career.mark_tip(s)
	game.touch()
	await _frames(3)
	main.open("careers")
	await _shot("apply")
	main.close_all()
	game.run({"t": "career", "op": "apply", "career": "hotel"})
	main.after_action(null)
	await _shot("result")
	s.abilities["화술"] = 50.0
	s.careers["서비스"] = 480 * 60
	game.touch()
	main.confirm({"t": "career", "op": "promote"})
	await _shot("promote")
	main.close_all()
	s.hp = 100.0
	s.full = 80.0
	game.run({"t": "move", "to": "hotel"})
	main.after_action(null)
	await _shot("at_work")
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
	sheet.save_png(out_dir.path_join("2편.png"))
	print("사진: 2편.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	quit()


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func _frames(n: int) -> void:
	for k in n:
		await process_frame
