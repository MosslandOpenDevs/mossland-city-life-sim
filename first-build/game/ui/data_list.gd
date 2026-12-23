class_name DataList
extends RefCounted
## 표처럼 빽빽한 줄 목록(2026-12-17 사용자가 밥 판 컨셉 A 고름, 밥·일·쉬기 판이 같이 씀).
## 줄 = 작은 그림 + 이름(아래 꼬리표: 장소 / 못 하면 까닭) + 돈 열 + 효과 열(체력·배고픔·스트레스).
## 남은 시간(잠·쓰러진 뒤)은 위쪽 줄 타이머 알약에 있으니 줄에 다시 넣지 않는다(UI규칙 1).
## 열 머리는 아이콘만(위쪽 줄과 같은 아이콘·색, UI규칙 3). 목록에 한 번도 안 나오는 열은 뺀다.
## 판 틀은 크림 시트(PanelStyle) 그대로, 이것은 본문만(크림용으로 직접 칠해 keep_color). 수치 style.json data_list, 글 ui_ko.json data_list.
## 내용은 PagesList(core/pages_list.gd)의 data_list {rows}. 그림자·그라데이션·화살표·튀는 움직임 없음. 누름 칸 56 이상.

const HEAD_ICON := {"money": "money", "energy": "stamina", "hunger": "hunger", "stress": "stress"}


static func n(key: String, fallback: float = 0.0) -> float:
	return float((UiStyle.cfg().get("data_list", {}) as Dictionary).get(key, fallback))


static func s(key: String, fallback: String) -> String:
	return str((UiStyle.cfg().get("data_list", {}) as Dictionary).get(key, fallback))


static func build(d: Dictionary, on_cmd: Callable) -> Control:
	var root := VBoxContainer.new()
	root.set_meta("keep_color", true)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 0)
	var rows: Array = d.get("rows", [])
	var cols := _cols(rows)
	root.add_child(_head(cols))
	for r in rows:
		root.add_child(_line())
		root.add_child(_row(r, cols, on_cmd))
	return root


static func ink(key: String) -> Color:
	return UiStyle.color(key)


## 효과 글 색: 막대 색(체력 초록, 배고픔 주황, 스트레스 분홍)을 바탕 위 대비 4.5:1까지 어둡게.
static func fx_color(k: String, bg: Color) -> Color:
	return PanelStyle.readable(UiStyle.color(k), bg)


## 열: 돈(한 줄이라도 값이 있으면) + 효과(체력 → 배고픔 → 스트레스 중 나오는 것만).
static func _cols(rows: Array) -> Array:
	var out: Array = []
	if rows.any(func(r: Dictionary) -> bool: return str(r.get("money_text", "")) != ""):
		out.append("money")
	for k in PagesList.FX_KEYS:
		if rows.any(func(r: Dictionary) -> bool: return (r["fx"] as Array).any(func(f: Dictionary) -> bool: return str(f["k"]) == k)):
			out.append(k)
	return out


static func _col_w(k: String) -> float:
	return n("money_w", 104) if k == "money" else n("fx_w", 76)


## trim: 말줄임(넓이를 넘으면 …). 말줄임 Label은 최소 폭이 0이라 늘어나는 칸(EXPAND)에만 쓴다.
static func _lbl(text: String, size_key: String, c: Color, is_bold: bool = false, trim: bool = false) -> Label:
	var l := UiStyle.label(text, size_key, "text", is_bold)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	if trim:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _icon(id: String, sz: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = UiStyle.icon(id) if UiStyle.icon(id) != null else UiStyle.icon("meal")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(sz, sz)
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func _head(cols: Array) -> Control:
	var hb := HBoxContainer.new()
	hb.custom_minimum_size = Vector2(0, n("head_h", 36))
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(n("icon", 32) + 8, 0)
	hb.add_child(pad)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	for k in cols:
		var box := HBoxContainer.new()
		box.custom_minimum_size = Vector2(_col_w(k), 0)
		box.alignment = BoxContainer.ALIGNMENT_END
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(_icon(HEAD_ICON[k], n("head_icon", 26)))
		hb.add_child(box)
	var end := Control.new()
	end.custom_minimum_size = Vector2(8, 0)
	hb.add_child(end)
	return hb


static func _line() -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(ink("edge"), 0.15)
	c.custom_minimum_size = Vector2(0, 2)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 누르는 줄 하나(누름은 한 단 어둡게만). 안 되는 줄은 흐리게 + 누르면 흔들림과 까닭 한 줄.
static func _row_button(r: Dictionary, on_cmd: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, maxf(56.0, n("row_h", 60)))
	b.set_meta("list_id", str(r.get("id", "")))
	var normal := StyleBoxEmpty.new()
	for k in ["normal", "hover", "focus", "disabled"]:
		b.add_theme_stylebox_override(k, normal)
	b.add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.press_bg(ink("cream_press")), Color.TRANSPARENT, 10, 0, 0))
	var ok := bool(r.get("ok", true))
	var cmd: Dictionary = r.get("cmd", {})
	b.pressed.connect(func() -> void:
		if not ok or cmd.is_empty():
			Juice.deny(b)
			Toast.show_text(str(r.get("reason", "")))
			return
		on_cmd.call(cmd))
	Juice.press(b)
	return b


static func _row(r: Dictionary, cols: Array, on_cmd: Callable) -> Button:
	var bg := ink("cream")
	var b := _row_button(r, on_cmd)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 8
	hb.offset_right = -8
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	hb.add_child(_icon(str(r.get("icon", "")), n("icon", 32)))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(col)
	col.add_child(_lbl(str(r.get("name", "")), "body", ink("ink"), true, true))
	col.add_child(_tag_line(r, bg))
	for k in cols:
		hb.add_child(_money(r) if k == "money" else _fx_cell(r, k, bg))
	if not bool(r.get("ok", true)):
		b.modulate.a = 0.5
	return b


## 꼬리표 줄: 안 되면 까닭(경고색), 하면 쓰러지면 경고, 되면 장소(여기면 초록).
static func _tag_line(r: Dictionary, bg: Color) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := s("tag_font", "name")
	var text := str(r.get("tag", ""))
	var c := PanelStyle.readable(ink("ink_muted"), bg)
	var is_bold := false
	if not bool(r.get("ok", true)):
		text = str(r.get("reason", ""))
		c = PanelStyle.readable(ink("warn"), bg)
		is_bold = true
	elif bool(r.get("warn", false)):
		text = Data.text("board.collapse_warn")
		c = PanelStyle.readable(ink("warn"), bg)
		is_bold = true
	elif int(r.get("near", 3)) == 0:
		c = PanelStyle.readable(Color(s("here_color", "#3F7D52")), bg)
		is_bold = true
	var l := _lbl(text, fs, c, is_bold, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	return hb


## 돈 칸: 잠금이면 자물쇠, 아니면 값 글(밥은 값, 일은 +수입).
static func _money(r: Dictionary) -> Control:
	var w := _col_w("money")
	if bool(r.get("lock", false)):
		var lk := _icon("lock", 28)
		lk.custom_minimum_size = Vector2(w, 28)
		return lk
	var l := _lbl(str(r.get("money_text", "")), "body", ink("ink"), true)
	l.custom_minimum_size = Vector2(w, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


static func _fx_cell(r: Dictionary, k: String, bg: Color) -> Label:
	var v := ""
	for f in r["fx"]:
		if str(f["k"]) == k:
			v = ActionRow.delta(int(f["n"]))
	var l := _lbl(v, "body", fx_color(k, bg), true)
	l.custom_minimum_size = Vector2(_col_w(k), 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l
