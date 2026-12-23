class_name PanelStyle
extends RefCounted
## 뜨는 판 모양 한 벌(2026-12-17 사용자가 컨셉 A 고름): 크림 시트 + 초록 머리띠, 아래 바 위에서 양옆 띄워 올라옴, 그림자 없음.
## 이민 서류 B와 같은 모양. 대상: 판(Board: 일·밥·쉬기·가방·설정·오늘·나·지갑)과 세부 카드(DetailCard: 수첩·묻기·위 줄 칸·지도 아래 칸).
## 휴대폰·지도 본체는 빼고. 수치·색은 style.json panel(색은 색 키 또는 #hex). 닫기 ✕는 머리띠 오른쪽 같은 자리·크기(누름 88).
## 크림 바탕이라 판 안 어두운 칸·밝은 글은 recolor가 밝은 판 색으로 바꾸고, 글은 대비 4.5:1이 될 때까지 어둡게(readable).

const MIN_CONTRAST := 4.5


static func cfgd() -> Dictionary:
	return UiStyle.cfg().get("panel", {})


static func n(key: String, fallback: float = 0.0) -> float:
	return float(cfgd().get(key, fallback))


static func col(key: String, fallback: String = "clear") -> Color:
	var v := str(cfgd().get(key, fallback))
	return Color.html(v) if v.begins_with("#") else UiStyle.color(v)


## 판·카드 자리. area = 쓸 수 있는 칸(위 상태 아래 ~ 아래 바 위), full_w = 화면 폭, h = 원하는 높이. 아래 바 위에서 bottom 띄움.
static func place(area: Rect2, full_w: float, h: float) -> Rect2:
	var side := n("side")
	var hb := minf(h, area.size.y - n("bottom") - n("top_gap", 16.0))
	return Rect2(side, area.end.y - n("bottom") - hb, full_w - side * 2.0, hb)


## 판 바탕 상자: 테 두께만큼 안쪽 여백(머리띠가 테를 덮지 않게).
static func frame_box() -> StyleBoxFlat:
	var ew := int(n("edge_w"))
	return UiStyle.box(col("bg", "cream"), col("edge", "edge"), int(n("r", 28)), ew, ew)


## 머리띠 상자(위 모서리만 판 안쪽에 맞게 둥글게). left는 글이 시작하는 여백.
static func band_box(left: float) -> StyleBoxFlat:
	var r := maxi(0, int(n("r", 28)) - int(n("edge_w")))
	var sb := UiStyle.box(col("head", "moss"), Color.TRANSPARENT, r, 0, 0)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_left = left
	sb.content_margin_right = 4
	return sb


## 머리 줄 글자·닫기 색을 머리띠에 맞춘다.
static func paint_head(labels: Array, x: Button) -> void:
	for l in labels:
		(l as Label).add_theme_color_override("font_color", col("head_text", "text"))
	if x == null:
		return
	for c in x.get_children():
		if c is Line2D:
			(c as Line2D).default_color = col("head_text", "text")
		elif c is Panel:
			(c as Panel).add_theme_stylebox_override("panel", UiStyle.box(col("x_bg", "card_hi"), Color.TRANSPARENT, 28, 0, 0))


## 머리띠 한 줄: [‹] [아이콘] 꼬리표/제목 [✕]. 판(Board)은 자기 노드를 쓰고, 세부 카드가 이것을 쓴다.
## face(화자 id)가 있으면 아이콘 대신 얼굴 원.
static func head_row(tag_text: String, title_text: String, icon_id: String, face: String, on_back: Callable, on_close: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(0, UiStyle.num("board_head_h"))
	if on_back.is_valid():
		var bk := Board.shape_button("back")
		bk.pressed.connect(on_back)
		row.add_child(bk)
		paint_head([], bk)
	if face != "":
		var fc := UiStyle.face(face, 56)
		fc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(fc)
	elif UiStyle.icon(icon_id) != null:
		var ic := UiKit.icon_rect(icon_id, 48)
		ic.custom_minimum_size = Vector2(48, 48)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
	var tcol := VBoxContainer.new()
	tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tcol.alignment = BoxContainer.ALIGNMENT_CENTER
	tcol.add_theme_constant_override("separation", 0)
	row.add_child(tcol)
	var tag := UiStyle.label(tag_text, "small", "muted")
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.visible = tag_text != ""
	tcol.add_child(tag)
	var title := UiStyle.label(title_text, "title", "text", true)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tcol.add_child(title)
	var x := UiKit.close_button("card_hi")
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(on_close)
	row.add_child(x)
	paint_head([tag, title], x)
	return row


## 판 안 내용의 어두운 색을 크림 판 색으로 바꾼다(어두운 칸 -> cream_press, 밝은 글 -> ink, 흐린 글 -> ink_muted, 색 글은 대비 맞춤).
static func recolor(root: Node) -> void:
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		if nd.has_meta("keep_color"):   # 크림 판용으로 직접 칠한 묶음(내 정보 컨셉)은 통째로 건너뜀
			continue
		stack.append_array(nd.get_children())
		if nd is Label:
			var l := nd as Label
			l.add_theme_color_override("font_color", _ink(l.get_theme_color("font_color")))
		elif nd is Button:
			var b := nd as Button
			for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				b.add_theme_color_override(k, _ink(b.get_theme_color(k)))
			for s in ["normal", "hover", "focus", "disabled", "pressed"]:
				if b.has_theme_stylebox_override(s):
					b.add_theme_stylebox_override(s, _light_box(b.get_theme_stylebox(s), s == "pressed"))
		elif nd is PanelContainer or nd is Panel:
			var c := nd as Control
			if c.has_theme_stylebox_override("panel"):
				c.add_theme_stylebox_override("panel", _light_box(c.get_theme_stylebox("panel"), false))
		elif nd is ColorRect:
			var cr := nd as ColorRect
			if cr.color.get_luminance() < 0.4:
				cr.color = Color(UiStyle.color("edge"), 0.25)
		elif nd is Line2D:
			var ln := nd as Line2D
			ln.default_color = _ink(ln.default_color)


static func _ink(c: Color) -> Color:
	if c.is_equal_approx(UiStyle.color("muted")):
		return UiStyle.color("ink_muted")
	if c.get_luminance() > 0.8 and c.s < 0.25:
		return UiStyle.color("ink")
	if c.is_equal_approx(UiStyle.color("gold_text")):   # 금빛 단추 위 글은 단추 색 기준이라 그대로
		return c
	return readable(c, UiStyle.color("cream_press"))


## 바탕 bg 위에서 대비 4.5:1이 될 때까지 같은 빛깔로 어둡게(금색·초록 같은 밝은 색 글).
static func readable(c: Color, bg: Color) -> Color:
	var out := c
	for i in 16:
		if contrast(out, bg) >= MIN_CONTRAST:
			break
		out = out.darkened(0.08)
	return out


## 상대 밝기 대비(WCAG): (밝은 + 0.05) / (어두운 + 0.05).
static func contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _lum(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


static func _light_box(sb: StyleBox, pressed: bool) -> StyleBox:
	if not (sb is StyleBoxFlat):
		return sb
	var f := (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
	if f.bg_color.a > 0.3 and f.bg_color.get_luminance() < 0.4:
		var base := UiStyle.color("cream_press")
		f.bg_color = UiStyle.press_bg(base) if pressed else base
	if f.border_color.get_luminance() < 0.4 and f.border_width_left > 0:
		f.border_color = UiStyle.color("edge")
	return f
