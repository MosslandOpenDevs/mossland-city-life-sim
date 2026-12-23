class_name PhoneNotice
extends Control
## 모스폰 알림 목록(2026-12-16 사용자: 종을 누르면 실제 폰 알림 센터처럼 위에서 내려옴). 내용은 PagesPhone.news(앱별 묶음, 상대 시각, ×n).
## 휴대폰 화면(PhoneScreen._screen) 안에 얹히고 그 크기에 맞춰 자란다. 내려옴 0.2초(감속, 넘침 없음), 올라감 0.18초.
## 닫기 ✕(이름 "Close", 오른쪽 위), 뒤 어두운 막을 눌러도 닫힘. 목록의 [가기]는 닫고 나서 cmd로 알린다.

signal cmd(c: Dictionary)
signal closed


var is_open := false
var _scrim: ColorRect
var _panel: Panel
var _col: VBoxContainer
var _title: Label
var _body: VBoxContainer
var _scroll: ScrollContainer
var _tween: Tween = null
var _open_app := ""   # n개 더 보기를 누른 앱(그 묶음은 접지 않음)
var _top := 52.0      # 상태 줄 높이(그 아래부터 제목)


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim = ColorRect.new()
	_scrim.color = Color(0, 0, 0, 0.5)
	_scrim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			close())
	add_child(_scrim)
	_panel = Panel.new()
	var sb := PhoneParts.flat(UiStyle.color("phone_screen"), 0)
	sb.corner_radius_bottom_left = 35
	sb.corner_radius_bottom_right = 35
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 0)
	_panel.add_child(_col)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, _top)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(gap)
	var head := HBoxContainer.new()
	head.custom_minimum_size = Vector2(0, 88)
	_col.add_child(head)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(28, 0)
	head.add_child(pad)
	_title = PhoneParts.label(Data.text("phone.notices"), 30, Color.WHITE, true)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	var x := PhoneParts.close_button()
	x.pressed.connect(close)
	head.add_child(x)
	var edge := Control.new()   # 동그라미 오른쪽 끝이 화면 안쪽 20에 오도록
	edge.custom_minimum_size = Vector2(4, 0)
	head.add_child(edge)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_col.add_child(_scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 20)
	m.add_theme_constant_override("margin_bottom", 28)
	_scroll.add_child(m)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	m.add_child(_body)


func _panel_h() -> float:
	return roundf(size.y * float(UiStyle.cfg().get("phone_ui", {}).get("notice_h_pct", 0.78)))


## 화면 크기에 맞춤(열려 있으면 제자리, 닫혀 있으면 위쪽 밖).
func fit(inner: Vector2) -> void:
	position = Vector2.ZERO
	size = inner
	_scrim.size = inner
	var h := _panel_h()
	_panel.size = Vector2(inner.x, h)
	_col.size = Vector2(inner.x, h)
	if _tween == null or not _tween.is_running():
		_panel.position = Vector2(0, 0 if is_open else -h)


func open() -> void:
	if is_open:
		return
	is_open = true
	_open_app = ""
	_build()
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll.scroll_vertical = 0
	var h := _panel_h()
	if _tween != null:
		_tween.kill()
	if Juice.reduce_motion:
		_panel.position.y = 0
		_scrim.modulate.a = 1.0
		return
	_panel.position.y = -h
	_scrim.modulate.a = 0.0
	var sec := float(UiStyle.cfg().get("phone_ui", {}).get("notice_sec", 0.2))
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_panel, "position:y", 0.0, sec)
	_tween.tween_property(_scrim, "modulate:a", 1.0, sec)


func close() -> void:
	if not is_open:
		return
	is_open = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE   # 올라가는 동안 아래 칸 누름을 먹지 않게
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _tween != null:
		_tween.kill()
	if Juice.reduce_motion:
		_finish_close()
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(_panel, "position:y", -_panel_h(), 0.18)
	_tween.tween_property(_scrim, "modulate:a", 0.0, 0.18)
	_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	visible = false
	closed.emit()


func _build() -> void:
	for k in _body.get_children():
		_body.remove_child(k)
		k.queue_free()
	for r in PagesPhone.news(Game.state, _open_app).get("news", []):
		_body.add_child(PhoneParts.news_row(r, _on_row))


func _on_row(c: Dictionary) -> void:
	if not is_open:
		return
	if c.has("page"):   # n개 더 보기: 그 앱 묶음을 펼쳐 다시 그림
		var arg := str((c["page"] as Array)[1])
		_open_app = arg.trim_prefix("news:")
		var keep := _scroll.scroll_vertical
		_build()
		_scroll.scroll_vertical = keep
		return
	if c.is_empty():
		return
	close()
	cmd.emit(c)
