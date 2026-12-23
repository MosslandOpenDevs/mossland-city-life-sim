extends SceneTree
## 7편 마무리 사진 도구(notes/playtest-chapter-7.md 수정 확인): 1,800일 22:00 메인(머리띠 시계) · 일 탭 전체 공고('! 마지막 날 넘음') ·
## 은퇴 검토(미반영 0원 숨김) · 결말(약속 친구와 마지막 사진) · 제목 화면(끝난 인생 [이어하기]) · 캐릭터 시작 창(남는 것 한 줄) ·
## 둘째 인생 앨범([지난 인생 보기])을 375×812의 2배(750×1624)로 찍어 한 장에 붙인다.
## 결과: export/qa/mockups/7편_수정.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_life_fix.gd

const CliLife = preload("res://tools/cli_life.gd")
const W := 750
const H := 1624
const GAP := 24
const ORDER := ["clock", "jobs", "retire", "ending", "title", "select", "album"]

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
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot_album.json"))
	game.settings["skip_intro"] = true
	Motion.set_enabled(false)
	main = load("res://ui/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	game.start_life("somi")
	var s: GameState = game.state
	game.run({"t": "work", "id": "cafe"})
	game.run({"t": "act", "id": "eat_out"})
	s.cash = 3000000
	game.run({"t": "contract", "house": "h01", "type": "monthly"})
	CliLife.skip(s, 1799)
	s.clock = Ending.end_at(s) - 480
	s.cash = 5000000
	s.bonds = {"yunseo": {"friend": s.clock - 9000, "promise": s.clock - 3000}}
	game.touch()
	main.start_play()
	await _shot("clock")
	main.open("jobs")
	var jp: Control = main.stack.back()
	jp.set("now_only", false)
	jp.call("refresh")
	await _shot("jobs")
	main.close_all()
	main.confirm({"t": "life", "op": "retire"})
	await _shot("retire")
	main.close_all()
	game.run({"t": "life", "op": "retire"})
	main.after_action(null)
	await _shot("ending")
	main.show_base(load("res://ui/screens/title_screen.gd").new())
	await _shot("title")
	main.show_base(load("res://ui/screens/char_select_screen.gd").new(true))
	await _frames(2)
	main.base.find_child("Char_narae", true, false).emit_signal("pressed")
	await _shot("select")
	game.start_life("narae")
	main.start_play()
	await _frames(2)
	main.open("album")
	await _frames(2)
	var page: Control = main.stack.back()
	page.scroll.scroll_vertical = 100000
	await _shot("album")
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
	sheet.save_png(out_dir.path_join("7편_수정.png"))
	print("사진: 7편_수정.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot_album.json"))
	quit()


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func _frames(n: int) -> void:
	for k in n:
		await process_frame
