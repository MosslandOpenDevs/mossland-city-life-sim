extends SceneTree
## 7편 사진 도구: 마지막 날 메인(띠 '! 마지막 날') · 은퇴 검토 · 결말(마지막 사진) · 앨범 성적표 · 앨범 사진 네 칸을
## 휴대폰 화면비 375×812의 2배(750×1624)로 찍어 한 장에 붙인다. 규칙대로 근무 → 사 먹기(저녁) → 월세 계약(입주) → 첫 정산 납부(달력)
## 뒤 시험용 빠른 길(글자 판 '건너뛰기'와 같은 일반 대기)로 마지막 날까지 간다.
## 결과: export/qa/mockups/7편.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_life.gd

const CliLife = preload("res://tools/cli_life.gd")
const W := 750
const H := 1624
const GAP := 24
const ORDER := ["last", "retire", "ending", "report", "photos"]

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
	main.start_play()
	await _frames(3)
	var s: GameState = game.state
	game.run({"t": "work", "id": "cafe"})
	game.run({"t": "act", "id": "eat_out"})
	s.cash = 3000000
	game.run({"t": "contract", "house": "h01", "type": "monthly"})
	s.cash = 120000000
	CliLife.skip(s, 1799)
	s.happy = 72.0
	game.touch()
	main.start_play()
	await _shot("last")
	main.confirm({"t": "life", "op": "retire"})
	await _shot("retire")
	main.close_all()
	game.run({"t": "life", "op": "pass"})
	main.after_action(null)
	await _shot("ending")
	main.push(load("res://ui/screens/album_page.gd").new(game.state.ended, false, "report"))   # 이름으로 부르면 오토로드 의존 컴파일 오류(고도 규칙 320)
	await _shot("report")
	var page: Control = main.stack.back()
	var ph := page.find_child("AlbumPhotosTitle", true, false) as Control
	if ph != null:
		page.scroll.scroll_vertical = int(ph.position.y)
	await _shot("photos")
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
	sheet.save_png(out_dir.path_join("7편.png"))
	print("사진: 7편.png (화면 %d장)" % shots.size())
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
