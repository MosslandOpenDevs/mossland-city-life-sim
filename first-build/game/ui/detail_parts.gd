class_name DetailParts
extends RefCounted
## 세부 카드(DetailCard) 안 조각: 정보 줄(이름 · 값, 누르면 2단), 단추, 빈 칸. detail_card.gd에서 떼어 냄(300줄 안팎).


## 정보 줄 한 칸: 왼쪽 이름(흐린 글), 오른쪽 값(굵게). more가 있으면 눌러서 2단(on_more).
static func row(r: Dictionary, on_more: Callable) -> Control:
	var more: Dictionary = r.get("more", {})
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE if more.is_empty() else Control.FOCUS_ALL
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE if more.is_empty() else Control.MOUSE_FILTER_STOP
	b.custom_minimum_size = Vector2(0, UiStyle.num("detail_line_h"))
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	var n := UiStyle.label(str(r.get("name", "")), "small", "muted")
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.size_flags_vertical = Control.SIZE_FILL
	hb.add_child(n)
	var v := UiStyle.label(str(r.get("value", "")), "body", str(r.get("color", "text")), true)
	v.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.clip_text = true
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_FILL
	hb.add_child(v)
	if not more.is_empty():
		b.pressed.connect(func() -> void: on_more.call(more))
	return b


## 카드 아래 단추: 금빛(행동) 또는 보통. 안 되는 단추는 흐리게. 누르면 on_press(b, bd).
static func button(bd: Dictionary, on_press: Callable) -> Button:
	var gold := bool(bd.get("gold", false))
	var b := UiStyle.gold_button(str(bd.get("text", ""))) if gold else UiStyle.button(str(bd.get("text", "")), "button")
	b.custom_minimum_size = Vector2(0, maxf(88.0, float(UiStyle.num("hit_min_action"))))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("text", str(bd.get("text", "")))
	if gold:
		b.set_meta("gold", true)
	if not bool(bd.get("ok", true)):
		b.modulate = Color(1, 1, 1, 0.5)
	b.pressed.connect(func() -> void: on_press.call(b, bd))
	return b


static func gap(h: float) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g
