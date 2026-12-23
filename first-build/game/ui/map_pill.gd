class_name MapPill
extends RefCounted
## 지도 시트의 알약(탈것, 동네 지도 장소의 할 수 있는 것). MapScreen에서 떼어 냄.


## 탈것 알약: 아이콘 + 이름 + 체력·돈 한 줄. 고른 것은 초록 테, 못 타면 흐림(누르면 까닭).
static func make(c: Dictionary, on_cmd: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 96)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sel := bool(c.get("sel", false))
	var ok := bool(c.get("ok", true))
	var bx := UiStyle.box(UiStyle.color("card_hi") if sel else UiStyle.color("card"), UiStyle.color("moss") if sel else Color.TRANSPARENT, UiStyle.num("r2"), 2 if sel else 0)   # 탈것 칸 셋(시안_도시지도): 둥근 칸, 고른 것만 테
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, bx)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -10
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var ic := TextureRect.new()
	ic.texture = UiStyle.icon(str(c.get("icon", "")))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(44, 44)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var t := UiStyle.label(str(c.get("title", "")), "body", "moss" if sel else "text", true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.clip_text = true
	col.add_child(t)
	var s := UiStyle.label(str(c.get("sub", "")) if ok else str(c.get("reason", "")), "small", "muted")
	s.autowrap_mode = TextServer.AUTOWRAP_OFF
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS   # 칸 밖으로 넘치지 않게(QA 7번), 다 못 보인 까닭은 누르면 시트 한 줄
	s.clip_text = true
	col.add_child(s)
	b.modulate.a = 1.0 if ok else 0.5
	b.pressed.connect(func() -> void:
		if not ok:
			Juice.deny(b)
			Toast.show_text(str(c.get("reason", "")))
		else:
			on_cmd.call(c.get("cmd", {})))
	Juice.press(b)
	return b
