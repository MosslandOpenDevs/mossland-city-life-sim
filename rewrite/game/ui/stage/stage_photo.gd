class_name StagePhoto
## 7편: 메인 무대에서 앨범 사진이 찍히는 순간(셔터 번쩍 → 작은 사진이 위에서 떨어져 기울어 선다 → 장면 이름이 튄다).
## 사진은 PhotoView(코드 도형)로 그린다. 연출을 끄면 아무것도 띄우지 않는다(띠와 앨범에 남는다). 계산하지 않는다.


static func snap(fx: Control, id: String, text: String) -> void:
	if not Motion.moving() or not fx.is_inside_tree():
		return
	var flash := ColorRect.new()
	flash.color = Color(UiKit.TEXT, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(UiKit.fill(flash))
	var tf := Motion.tween_for(flash, "flash")
	tf.tween_property(flash, "color:a", 0.85, 0.05)
	tf.tween_property(flash, "color:a", 0.0, 0.35)
	tf.tween_callback(flash.queue_free)
	var px := minf(fx.size.x, fx.size.y) * 0.42
	var pv := PhotoView.new({"id": id, "who": [Game.state.name] if Game.state != null else []}, px)
	pv.name = "StagePhoto"
	fx.add_child(pv)
	pv.size = pv.custom_minimum_size
	pv.pivot_offset = pv.size / 2.0
	var rest := Vector2(fx.size.x * 0.5 - pv.size.x / 2.0, fx.size.y * 0.5 - pv.size.y / 2.0)
	pv.position = rest - Vector2(0, fx.size.y * 0.6)
	pv.rotation = deg_to_rad(-14.0)
	pv.juice_snap(0.1)
	var t := Motion.tween_for(pv, "drop")
	t.set_parallel(true)
	t.tween_property(pv, "position", rest, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(pv, "rotation", deg_to_rad(-4.0), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.set_parallel(false)
	t.tween_interval(1.4)
	t.tween_property(pv, "modulate:a", 0.0, 0.3)
	t.tween_callback(pv.queue_free)
	var l := UiKit.label(text, UiKit.FS_NUM, UiKit.ACCENT, false)
	l.add_theme_font_override("font", UiKit.bold())
	l.add_theme_color_override("font_outline_color", UiKit.BG)
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(l)
	var sz := l.get_combined_minimum_size()
	l.position = Vector2(fx.size.x * 0.5 - sz.x / 2.0, rest.y + pv.size.y + 8)
	l.modulate.a = 0.0
	var tl := Motion.tween_for(l, "label")
	tl.tween_interval(0.5)
	tl.tween_property(l, "modulate:a", 1.0, 0.2)
	tl.tween_interval(1.2)
	tl.tween_property(l, "modulate:a", 0.0, 0.3)
	tl.tween_callback(l.queue_free)
