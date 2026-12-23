class_name BoardParts
## 판(Board) 안의 조각: 값 칸(stat), 카드(card), 목록 줄(row). 누르면 on_cmd(cmd)를 부른다.

## 보기만 하는 값 칸: 누르는 카드와 다르게 테두리·바탕 없이 글만(2026-12-16 디렉터).
static func stat(s: Dictionary) -> Control:
	var p := MarginContainer.new()
	p.add_theme_constant_override("margin_left", 4)
	p.add_theme_constant_override("margin_top", 2)
	p.add_theme_constant_override("margin_bottom", 2)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	p.add_child(col)
	col.add_child(UiStyle.label(str(s.get("label", "")), "small", "muted"))
	var v := UiStyle.label(str(s.get("value", "")), "body", str(s.get("color", "text")), true)
	v.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(v)
	return p


## 한 칸 줄 카드(폭 688 × 높이 96, 아이콘 56, 이름 26 / 둘째 줄 22): 일·밥·쉬기·가방·설정·선택지가 같은 부품.
## 안 되는 카드는 흐리게, 누르면 까닭 한 줄. sub_color로 둘째 줄 색(잠긴 선택지는 lock).
static func card(c: Dictionary, on_cmd: Callable, tall: bool = false) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, UiStyle.num("board_card_h"))
	var sel := bool(c.get("sel", false))
	# 테두리 없음: 누르는 카드는 한 단 밝은 단색(card_press), 고른 것만 초록 테 2(2026-12-16 UI 점검 회의 1-3)
	var bx := UiStyle.box(UiStyle.color("card_hi") if sel else UiStyle.color("layer_2"), UiStyle.color("moss"), UiStyle.num("radius_card"), 2 if sel else 0)   # 판 위 카드: 한 단 밝게, 그림자 없음
	for k in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(k, bx)
	b.add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.press_bg(bx.bg_color), UiStyle.color("moss"), UiStyle.num("radius_card"), 2 if sel else 0))   # 눌림: 그림자 없이 한 단 어둡게(테는 고른 것만, 누를 때 새 테 없음)
	var row: BoxContainer = VBoxContainer.new() if tall else HBoxContainer.new()   # 3열(탈것)은 아이콘 위, 글 아래
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8 if tall else 16
	row.offset_right = -8 if tall else -12
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2 if tall else 12)
	if tall:
		b.custom_minimum_size = Vector2(0, 150)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var ic := UiStyle.icon(str(c.get("icon", "")))
	if ic != null:
		var tr := TextureRect.new()
		tr.texture = ic
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(UiStyle.num("icon"), UiStyle.num("icon"))
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.add_child(tr)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	if not tall:
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var ok := bool(c.get("ok", true))
	var t := UiStyle.label(str(c.get("title", "")), "body", "moss" if sel else "text", true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tall:
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var sub_text := str(c.get("sub", "")) if ok else str(c.get("reason", c.get("sub", "")))
	if sub_text != "":
		var s := UiStyle.label(sub_text, "small", str(c.get("sub_color", "warn" if bool(c.get("warn", false)) else "muted")))
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if tall:
			s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(s)
	if not ok and not c.has("sub_color"):
		b.modulate.a = 0.55
	var cmd: Dictionary = c.get("cmd", {})
	b.pressed.connect(func() -> void:
		if not ok:
			Juice.deny(b)
			Toast.show_text(str(c.get("reason", "")))
			return
		on_cmd.call(cmd))
	Juice.press(b)
	return b


static func row(r: Dictionary, on_cmd: Callable) -> Control:
	var p := PanelContainer.new()   # 보기만 하는 줄: 바탕 단색(테두리 없음)
	p.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("card"), Color.TRANSPARENT, UiStyle.num("radius_card"), 0, 16))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	p.add_child(col)
	if str(r.get("when", "")) != "":
		col.add_child(UiStyle.label(str(r["when"]), "small", "muted"))
	col.add_child(UiStyle.label(str(r.get("text", "")), "body", "text"))
	var cmd: Dictionary = r.get("cmd", {})
	if not cmd.is_empty():
		var b := UiStyle.button(str(r.get("cmd_text", "")), "small")
		b.pressed.connect(func() -> void: on_cmd.call(cmd))
		col.add_child(b)
	return p


## 판 본문(그림·머리·값 칸·카드·줄·덧말)을 body에 채운다. 휴대폰 앱 화면도 같은 것을 쓴다.
static func fill_body(body: VBoxContainer, pg: Dictionary, on_cmd: Callable) -> void:
	if pg.has("me"):   # 내 정보 판(MeInfo)
		body.add_child(MeInfo.build(pg["me"]))
		return
	if pg.has("data_list"):   # 밥·일·쉬기 표 줄 목록
		body.add_child(DataList.build(pg["data_list"], on_cmd))
	if str(pg.get("art", "")) != "":
		var art := TextureRect.new()
		art.texture = UiStyle.tex(str(pg["art"]))
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.custom_minimum_size = Vector2(0, 220)
		art.material = UiStyle.mask(16, false, Vector2(600, 220))
		body.add_child(art)
	if str(pg.get("head", "")) != "":
		var hr := HBoxContainer.new()
		hr.add_theme_constant_override("separation", 12)
		var hl := UiStyle.label(str(pg["head"]), "title", "text", true)
		hl.autowrap_mode = TextServer.AUTOWRAP_OFF
		hr.add_child(hl)
		var hs := UiStyle.label(str(pg.get("head_sub", "")), "small", "muted")
		hs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hr.add_child(hs)
		body.add_child(hr)
	elif str(pg.get("head_sub", "")) != "":   # 제목 없이 한 줄(일·밥 판 "여기 · 붕어빵 노점")
		body.add_child(UiStyle.label(str(pg["head_sub"]), "small", "muted"))
	_grid(body, pg.get("stats", []), 2, stat)
	var cols := int(pg.get("cols", 1))   # 한 칸 줄이 기본, 탈것만 3칸
	_grid(body, pg.get("cards", []), cols, func(c: Dictionary) -> Control: return card(c, on_cmd, cols >= 3))
	for r in pg.get("rows", []):
		body.add_child(row(r, on_cmd))
	var w := body.size.x if body.size.x > 100.0 else minf(body.get_viewport_rect().size.x, float(UiStyle.num("stage_w"))) - float(UiStyle.num("margin")) * 2.0
	for ln in pg.get("lines", []):
		var l := UiStyle.label("", "small", "muted")
		l.text = UiStyle.wrap_even(str(ln), l.get_theme_font("font"), UiStyle.fsize("small"), w)   # 한 낱말만 남는 줄 없게
		body.add_child(l)


static func _grid(body: VBoxContainer, items: Array, cols: int, make: Callable) -> void:
	if items.is_empty():
		return
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", UiStyle.num("gap"))
	g.add_theme_constant_override("v_separation", UiStyle.num("gap"))
	for it in items:
		var c: Control = make.call(it)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(c)
	body.add_child(g)
