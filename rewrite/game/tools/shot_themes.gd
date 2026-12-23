extends SceneTree
## 시안 비교 사진 도구: 테마마다 7개 화면(제목·선택·메인·진행·확인창·일자리·정산)을 휴대폰 화면비 375×812의 2배(750×1624)로 찍어
## 한 장에 나란히 붙인다. 결과: export/qa/mockups/시안<아이디 대문자>.png(--name=C1 이면 시안C1.png). 낱장은 남기지 않는다.
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_themes.gd -- [아이디 ...]
## 아이디를 안 주면 data/ui/themes.json의 list 전부.

const Tour = preload("res://tests/theme_tour.gd")
const W := 750
const H := 1624
const GAP := 24

var shots: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids: Array = []
	var label := ""   ## --name=C1 이면 파일 이름을 시안C1.png로(테마 아이디와 시안 이름이 다를 때)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--name="):
			label = a.trim_prefix("--name=")
		elif not a.begins_with("--"):
			ids.append(a)
	if ids.is_empty():
		ids = UiTheme.ids()
	var out_dir := ProjectSettings.globalize_path("res://").path_join("../export/qa/mockups")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(W, H)
	for id: String in ids:
		shots.clear()
		await Tour.new().run(self, id, _shot)
		var sheet := Image.create(GAP + Tour.ORDER.size() * (W + GAP), H + GAP * 2, false, Image.FORMAT_RGB8)
		sheet.fill(UiKit.BG.darkened(0.3))
		var i := 0
		for name: String in Tour.ORDER:
			if shots.has(name):
				var img: Image = shots[name]
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(0, 0, mini(W, img.get_width()), mini(H, img.get_height())), Vector2i(GAP + i * (W + GAP), GAP))
			i += 1
		var path := out_dir.path_join("시안%s.png" % (label if label != "" and ids.size() == 1 else id.to_upper()))
		sheet.save_png(path)
		print("사진: %s (화면 %d장)" % [path, shots.size()])
	quit()


func _shot(name: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()
