class_name ConfirmCard
extends Control
## 확인 카드(17번 5번, 2026-12-16 UI 점검 회의 다-6): 되돌릴 수 없는 일 앞에서 한 번 멈춘다.
## 제목 한 줄, 설명 한 줄, [그만두기](보통) + [하기](경고 글자, 금빛 아님). 바깥 어둠을 누르면 그만두기.

signal answered(yes: bool)


func open(title: String, line: String, no_text: String, yes_text: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = UiStyle.color("dim")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_answer(false))
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("layer_3"), Color.TRANSPARENT, UiStyle.num("radius_board"), 0, UiStyle.num("pad_card")))
	card.custom_minimum_size = Vector2(UiStyle.num("confirm_w"), 0)   # 참고 확인 창: 폭 650, 세로로 쌓은 단추 76, 간격 16
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	card.add_child(col)
	var head := HBoxContainer.new()   # 제목 + 오른쪽 위 닫기(그만두기와 같음, 2026-12-16 사용자 "끄는 것도 없음")
	col.add_child(head)
	var tl := UiStyle.label(title, "title", "text", true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tl)
	var x := UiKit.close_button("card")
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(func() -> void: _answer(false))
	head.add_child(x)
	col.add_child(UiStyle.label(line, "body", "muted"))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", UiStyle.num("confirm_gap"))
	col.add_child(row)
	var no := UiStyle.button(no_text)
	no.custom_minimum_size.y = UiStyle.num("confirm_btn_h")
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(func() -> void: _answer(false))
	row.add_child(no)
	var yes := UiStyle.button(yes_text)
	yes.custom_minimum_size.y = UiStyle.num("confirm_btn_h")
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := UiStyle.box(UiStyle.color("card"), UiStyle.color("warn"), UiStyle.num("radius_button"), 2, 12)   # 위험: 경고 테 2 + 경고 글자
	for k in ["normal", "hover", "pressed", "focus"]:
		yes.add_theme_stylebox_override(k, st)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		yes.add_theme_color_override(k, UiStyle.color("warn"))
	yes.pressed.connect(func() -> void: _answer(true))
	row.add_child(yes)
	await get_tree().process_frame
	Juice.pop_in(card, 1.0, 0.2)


func _answer(yes: bool) -> void:
	answered.emit(yes)
	queue_free()
