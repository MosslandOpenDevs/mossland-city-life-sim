extends SceneTree
## 무대 장면 확인 사진: 모든 장면을 낮(12:00)·밤(23:00) 두 가지로 한 장의 격자에 찍는다.
## 결과: export/qa/stage_all.png (--only=a,b 를 주면 그 장면만 stage_some.png, --cell=크기 --cols=열 수)
## 실행(창이 떠야 찍힌다): 고도 --path game --position -20000,-20000 -s res://tools/shot_stage.gd -- [--only=cafe,park] [--cell=240] [--cols=6]

const LABEL_H := 22
const GAP := 6


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only: Array = []
	var cell := 240
	var cols := 6
	var name := "stage_all.png"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
			name = "stage_some.png"
		elif a.begins_with("--cell="):
			cell = int(a.trim_prefix("--cell="))
		elif a.begins_with("--cols="):
			cols = int(a.trim_prefix("--cols="))
	UiTheme.apply()
	var view_script: GDScript = load("res://ui/stage/stage_view.gd")
	var paint_script: GDScript = load("res://ui/stage/stage_paint.gd")
	var keys: Array = paint_script.call("scene_keys")
	if not only.is_empty():
		keys = only
	var cells: Array = []
	for k: String in keys:
		cells.append([k, 720])
		cells.append([k, 1380])
	var rows := ceili(float(cells.size()) / cols)
	var w := cols * (cell + GAP) + GAP
	var h := rows * (cell + LABEL_H + GAP) + GAP
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var back := ColorRect.new()
	back.color = Color("0c0c0c")
	back.size = Vector2(w, h)
	vp.add_child(back)
	var i := 0
	for c: Array in cells:
		var x := GAP + (i % cols) * (cell + GAP)
		var y := GAP + (i / cols) * (cell + LABEL_H + GAP)
		var sv: Control = view_script.new()
		sv.position = Vector2(x, y + LABEL_H)
		sv.size = Vector2(cell, cell)
		vp.add_child(sv)
		sv.call("show_scene", c[0], c[1])
		var lb := Label.new()
		lb.text = "%s %s" % [c[0], "낮" if c[1] == 720 else "밤"]
		lb.position = Vector2(x, y)
		lb.add_theme_font_size_override("font_size", 14)
		vp.add_child(lb)
		i += 1
	for n in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://").path_join("../export/qa")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join(name)
	img.save_png(path)
	print("사진: %s (장면 %d개, %dx%d)" % [path, keys.size(), w, h])
	quit()
