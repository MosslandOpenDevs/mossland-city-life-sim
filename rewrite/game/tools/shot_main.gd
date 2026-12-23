extends SceneTree
## 단순화 메인 사진 도구(2026-12-21 메인 B): 4개 화면을 휴대폰 화면비 375×812의 2배(750×1624)로 찍어 한 장에 붙인다.
##   첫날 집 메인 · 밖 메인(첫 급여 뒤 카페) · 해설자 말풍선 · 근무 중 무대(재생 55%)
## 결과: export/qa/mockups/단순화.png (낱장은 남기지 않는다).
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_main.gd

const W := 750
const H := 1624
const GAP := 24
const ORDER := ["home_day1", "outside", "helper", "work_stage"]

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
	await _shot("home_day1")
	main.base.call("_on_help")
	await _shot("helper")
	(main.base.stage.bubble as Control).visible = false
	# 근무 중 무대: 연출을 켜고 실행한 뒤 55%에서 멈춰 찍는다
	Motion.set_enabled(true)
	main.run_action({"t": "work", "id": "cafe"}, null)
	await _frames(2)
	var fx: Control = main.base.stage.fx
	fx.set_process(false)
	fx.set("_t", float(fx.get("_len")) * 0.55)
	fx.call("_apply", 0.55)
	await _shot("work_stage")
	fx.set_process(true)
	fx.call("skip")
	fx.call("skip")
	for i in 60:
		if not main.playing:
			break
		await _frames(1)
	Motion.finish_all()
	Motion.set_enabled(false)
	main.after_action(null)
	await _shot("outside")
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
	sheet.save_png(out_dir.path_join("단순화.png"))
	print("사진: 단순화.png (화면 %d장)" % shots.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shot.json"))
	quit()


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func _frames(n: int) -> void:
	for k in n:
		await process_frame
