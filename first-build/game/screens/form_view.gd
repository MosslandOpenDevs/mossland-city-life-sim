class_name FormView
extends Control
## 이민 서류(16 2-2): 이름(미리 "이주민")과 나이(미리 25, − + 로 20~39). [이주하기] 한 번이면 넘어간다.
## 모양은 "모아가 건네는 서류"(아래에서 뜨는 크림 판 + 위에 모아 말풍선). 수치는 style.json form 칸, 글은 ui_ko.json form.
## 뒤 장면(모아가 선 밤 그림)은 그대로 두고 어둡게만 덮는다. 꼭 트리에 붙인 뒤에 build()를 부른다(전체 크기를 부모에서 받음).

signal submitted(player_name: String, age: int)

var _name: LineEdit
var _age := 25
var _age_label: Label


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # 뒤 장면 누름을 먹는다
	var s := Rules.start()
	_age = int(s.get("age_default", 25))
	var dim := ColorRect.new()
	dim.color = Color(UiStyle.color("side"), _f("dim"))
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_build_sheet()


## 안쪽 여백 넷(왼 위 오른 아래).
func _margins(sb: StyleBoxFlat, l: int, t: int, r: int, b: int) -> void:
	sb.content_margin_left = l
	sb.content_margin_top = t
	sb.content_margin_right = r
	sb.content_margin_bottom = b


func _f(key: String) -> float:
	var form: Dictionary = UiStyle.cfg().get("form", {})
	return float(form.get(key, 0))


func _fc(key: String) -> Color:
	var form: Dictionary = UiStyle.cfg().get("form", {})
	return Color.html(str((form.get("colors", {}) as Dictionary).get(key, "#FF00FF")))


# ---- 모아가 건네는 서류(아래에서 뜨는 판) ----

func _build_sheet() -> void:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", int(_f("sheet_gap")))
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(group)
	var talk_row := VBoxContainer.new()   # 모아 이름표 + 한 줄
	talk_row.add_theme_constant_override("separation", -14)   # 이름표가 말풍선 윗선에 걸쳐 얹힘(대화창 이름표와 같게)
	talk_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(talk_row)
	var tag := PanelContainer.new()
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var tsb := UiStyle.edge_box("orange", 999, 0)
	_margins(tsb, 22, 4, 22, 4)
	tag.add_theme_stylebox_override("panel", tsb)
	var tag_l := UiStyle.label(Data.text("form.moa_name"), "small", "cream", true)
	tag_l.autowrap_mode = TextServer.AUTOWRAP_OFF   # 두 글자가 세로로 쌓이지 않게
	tag.add_child(tag_l)
	var tag_wrap := MarginContainer.new()
	tag_wrap.add_theme_constant_override("margin_left", 24)
	tag_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_wrap.z_index = 1   # 2026-12-17 사용자 "모아가 안에 들어가 있잖아, 위로 얹혀지게": 말풍선보다 위에 그림
	tag_wrap.add_child(tag)
	talk_row.add_child(tag_wrap)
	var bubble := PanelContainer.new()
	var bsb := UiStyle.edge_box("bubble_bg", 26, 0)
	_margins(bsb, 28, 18, 28, 18)
	bubble.add_theme_stylebox_override("panel", bsb)
	var line := UiStyle.label(Data.text("form.moa_line"), "bubble", "bubble_text", true)
	bubble.add_child(line)
	var bub_wrap := MarginContainer.new()
	bub_wrap.add_theme_constant_override("margin_left", 16)
	bub_wrap.add_theme_constant_override("margin_right", 16)
	bub_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bub_wrap.add_child(bubble)
	talk_row.add_child(bub_wrap)
	var sheet := PanelContainer.new()
	var ssb := UiStyle.edge_box("cream", int(_f("r")), 0)   # 2026-12-17 사용자 "그림자는 빼 줘"
	var side := _f("side")   # 2026-12-17 사용자 "양옆이 꽉 차": 양옆·아래 여백을 두고 떠 있는 판으로
	if side <= 0.0:
		ssb.corner_radius_bottom_left = 0
		ssb.corner_radius_bottom_right = 0
		ssb.border_width_bottom = 0
	var ew := int(UiStyle.num("edge_w"))   # 2026-12-17 사용자 "사이즈 안 맞음": 초록 머리가 테두리를 덮지 않게 테 두께만큼 안쪽에
	_margins(ssb, ew, ew, ew, 0 if side <= 0.0 else ew)
	sheet.add_theme_stylebox_override("panel", ssb)
	group.add_child(sheet)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	sheet.add_child(col)
	col.add_child(_head())
	_body(col)
	var w := size.x - side * 2.0
	group.size = Vector2(w, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	group.size = Vector2(w, group.get_combined_minimum_size().y)
	var y := size.y - group.size.y - _f("bottom")
	group.position = Vector2(side, y)
	if not Juice.reduce_motion:
		group.position.y = size.y
		var tw := create_tween()
		tw.tween_property(group, "position:y", y, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


# ---- 공통 부품 ----

## 초록 띠 머리.
func _head() -> PanelContainer:
	var head := PanelContainer.new()
	var r := int(_f("r")) - int(UiStyle.num("edge_w"))   # 바깥 판 모서리 안쪽에 딱 맞게
	var sb := UiStyle.box(_fc("green"), _fc("green"), r, 0, 0)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	_margins(sb, int(_f("pad")), 0, int(_f("pad")) - 6, 0)
	head.add_theme_stylebox_override("panel", sb)
	head.custom_minimum_size = Vector2(0, _f("head_h"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	head.add_child(row)
	var t := UiStyle.label(Data.text("form.title"), "title", "cream", true)
	t.add_theme_color_override("font_color", _fc("green_text"))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(t)
	return head


## 종이 본문: 안내 한 줄 + 칸 + 단추.
func _body(col: VBoxContainer) -> void:
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, int(_f("pad")))
	col.add_child(m)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 16)
	m.add_child(inner)
	inner.add_child(UiStyle.label(Data.text("form.sub"), "small", "ink_muted"))
	_fields(inner)


## 이름 칸 + 나이 줄 + [이주하기] (밑줄 글씨칸·크림 단추).
func _fields(col: VBoxContainer) -> void:
	var s := Rules.start()
	var muted := "ink_muted"
	col.add_child(UiStyle.label(Data.text("form.name"), "small", muted, true))
	_name = LineEdit.new()
	_name.text = str(s.get("name_default", "이주민"))
	_name.placeholder_text = Data.text("form.name_hint")
	_name.max_length = int(s.get("name_max", 8))
	_name.custom_minimum_size = Vector2(0, _f("field_h"))
	_name.add_theme_font_size_override("font_size", UiStyle.fsize("dialogue"))
	_name.select_all_on_focus = true
	var ul := UiStyle.box(Color(0, 0, 0, 0), UiStyle.color("ink"), 0, 0, 8)
	ul.border_width_bottom = 3
	var ul_f := ul.duplicate() as StyleBoxFlat
	ul_f.border_color = UiStyle.color("orange")
	_name.add_theme_stylebox_override("normal", ul)
	_name.add_theme_stylebox_override("focus", ul_f)
	_name.add_theme_color_override("font_color", UiStyle.color("ink"))
	_name.add_theme_color_override("font_placeholder_color", UiStyle.color("ink_muted"))
	_name.add_theme_color_override("caret_color", UiStyle.color("orange"))
	_name.add_theme_color_override("selection_color", UiStyle.color("orange_soft"))
	col.add_child(_name)
	col.add_child(UiStyle.label(Data.text("form.age"), "small", muted, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var minus := _step_button(Fmt.MINUS)
	minus.pressed.connect(func() -> void: _step(-1))
	row.add_child(minus)
	_age_label = UiStyle.label("", "big", "ink", true)
	_age_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_age_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_age_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_age_label)
	var plus := _step_button("+")
	plus.pressed.connect(func() -> void: _step(1))
	row.add_child(plus)
	_step(0)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap)
	var go := UiStyle.gold_button(Data.text("form.go"))
	go.pressed.connect(_submit)
	col.add_child(go)


func _step_button(text: String) -> Button:
	var b := UiStyle.button(text)
	b.custom_minimum_size = Vector2(88, _f("field_h"))
	var r := UiStyle.num("radius_button")
	b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.color("cream_press"), UiStyle.color("edge"), r, 2, 0))
	b.add_theme_stylebox_override("hover", UiStyle.box(UiStyle.color("cream_press"), UiStyle.color("edge"), r, 2, 0))
	b.add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.color("orange_soft"), UiStyle.color("edge"), r, 2, 0))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, UiStyle.color("ink"))
	return b


func _step(d: int) -> void:
	var s := Rules.start()
	_age = clampi(_age + d, int(s.get("age_min", 20)), int(s.get("age_max", 39)))
	_age_label.text = str(_age)


func _submit() -> void:
	var n := _name.text.strip_edges()
	if n == "":
		n = str(Rules.start().get("name_default", "이주민"))
	submitted.emit(n, _age)
