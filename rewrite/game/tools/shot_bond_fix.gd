extends SceneTree
## 6편 QA 후속 사진 도구: 사람 화면 위(현금·체력 줄·연락처 일부와 남은 연락처 안내) · 코스 카드(사진 산책 동행 여럿·해변 다회권)
## · 해변 쓰러짐 확인창(깨는 때·체력·포만·코스 행복·자연 감소·쓰러짐·순변화) · 행복 100 국밥 확인창(+0 최대)
## · 메인 거처 6칸(공부 두 줄·잠 행복 보너스 +3)을 휴대폰 화면비 375×812의 2배(750×1624)로 찍어 한 장에 붙인다.
## 결과: export/qa/mockups/6편_수정.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_bond_fix.gd

const W := 750
const H := 1624
const GAP := 24
const ORDER := ["top", "courses", "fall", "max", "main"]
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
	s.clock = 8 * DAY + 23 * 60
	s.regulars = {"cafe": s.clock, "moonlight": s.clock, "market": s.clock, "plaza": s.clock}
	s.place_counts = {"cafe": 5, "moonlight": 5, "market": 5, "plaza": 5}
	for pid: String in ["bom", "boss", "rahee"]:
		Bond.ask(s, pid)
	s.course_done = {"beach": 1}
	s.hp = 12.0
	s.happy = 74.0
	Happy.sync(s)
	game.touch()
	main.after_action(null)
	await _frames(3)
	main.go_tab("people")
	await _shot("top")
	var page: Control = main.stack.back()
	var card := page.find_child("Course_beach", true, false) as Control
	if card != null:
		page.scroll.scroll_vertical = int(card.position.y + card.get_parent().position.y)
	await _shot("courses")
	main.act({"t": "bond", "op": "go", "course": "beach", "with": "bom"})
	await _shot("fall")
	main.close_all()
	s.hp = 80.0
	s.happy = 100.0
	s.clock = 9 * DAY + 12 * 60
	game.touch()
	main.go_tab("people")
	await _frames(2)
	main.act({"t": "bond", "op": "go", "course": "gukbap", "with": ""})
	await _shot("max")
	main.close_all()
	s.happy = 85.0
	s.hp = 40.0
	s.clock = 9 * DAY + 21 * 60
	s.last_wake = s.clock - 15 * 60
	s.location = Life.home_place(s)
	s.employment = {}
	s.last_settle = s.clock - DAY   # 첫 정산 뒤(공부·운동 칸이 열림)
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
	sheet.save_png(out_dir.path_join("6편_수정.png"))
	print("사진: 6편_수정.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	quit()


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func _frames(n: int) -> void:
	for k in n:
		await process_frame
