class_name UiStyle
extends RefCounted
## 화면 모양(디자인 토큰은 data/ui/style.json, 17_화면_첫판.md 3번). 테마와 자주 쓰는 부품을 만든다.
## 디자인 언어(2026-12-16 밤 화면 예시): 따뜻한 갈색·크림·주황 한 벌, 진한 갈색 테두리, 그림자 없음(2026-12-17), 금빛 실행 단추.

const FONT_MAIN := "res://assets/fonts/Pretendard-Medium.otf"
const FONT_BOLD := "res://assets/fonts/Pretendard-Bold.otf"
const MASK := preload("res://ui/round_mask.gdshader")
const FADE := preload("res://ui/fade_down.gdshader")

const CREAM_BG := ["cream", "cream_press", "bubble_bg"]

static var _theme: Theme = null
static var _bold: Font = null


static func cfg() -> Dictionary:
	return Data.dict("ui/style")


static func color(key: String) -> Color:
	var colors: Dictionary = cfg().get("colors", {})
	if not colors.has(key):
		push_warning("색 없음: " + key)
		return Color.MAGENTA
	return Color.html(str(colors[key]))


static func fsize(key: String) -> int:
	var sizes: Dictionary = cfg().get("font_sizes", {})
	return int(sizes.get(key, 22))


static func num(key: String) -> int:
	var sizes: Dictionary = cfg().get("sizes", {})
	return int(sizes.get(key, 0))


static func bold() -> Font:
	if _bold == null:
		_bold = load(FONT_BOLD) as Font
	return _bold


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = load(FONT_MAIN) as Font
	t.default_font_size = fsize("body")
	var r := num("radius_button")
	t.set_stylebox("normal", "Button", box(color("card_press"), Color.TRANSPARENT, r, 0))   # 테두리 없음(2026-12-16 UI 점검 회의 1-3)
	t.set_stylebox("hover", "Button", box(color("card_press"), Color.TRANSPARENT, r, 0))
	t.set_stylebox("pressed", "Button", box(press_bg(color("card_press")), Color.TRANSPARENT, r, 0))   # 누름은 한 단 어둡게(밝게 번쩍이지 않게)
	t.set_stylebox("disabled", "Button", box(color("card"), Color.TRANSPARENT, r, 0))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(k, "Button", color("text"))
	t.set_color("font_disabled_color", "Button", color("lock"))
	t.set_color("font_color", "Label", color("text"))
	t.set_stylebox("panel", "PanelContainer", box(color("card"), Color.TRANSPARENT, num("radius_card"), 0))
	t.set_stylebox("normal", "LineEdit", box(color("page"), color("line"), r, 2, 14))
	t.set_stylebox("focus", "LineEdit", box(color("page"), color("moss"), r, 2, 14))
	t.set_color("font_color", "LineEdit", color("text"))
	t.set_color("caret_color", "LineEdit", color("moss"))
	t.set_color("font_placeholder_color", "LineEdit", color("muted"))
	_theme = t
	return t


## 누르는 순간 바탕 한 가지(2026-12-17 사용자 "누르면 박스·이상한 효과"): 테두리·밝아짐·커짐 없이 한 단 어둡게만.
## 투명 바탕(아이콘만 있는 칸)은 옅은 검정 동그라미.
static func press_bg(c: Color) -> Color:
	if c.a < 0.05:
		return Color(0, 0, 0, 0.18)
	var d := c.darkened(0.18)
	d.a = maxf(c.a, 0.9)
	return d


static func box(bg: Color, border: Color, radius: int, border_w: int = 0, pad: int = -1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(num("pad") if pad < 0 else pad)
	sb.anti_aliasing = true
	return sb


static func label(text: String, size_key: String = "body", color_key: String = "text", is_bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fsize(size_key))
	l.add_theme_color_override("font_color", color(color_key))
	if is_bold:
		l.add_theme_font_override("font", bold())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## 보통 단추(카드 색). 손맛(누름·튕김·누름 소리)이 붙는다.
static func button(text: String, size_key: String = "button") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, num("button_min_h"))
	b.add_theme_font_size_override("font_size", fsize(size_key))
	b.add_theme_font_override("font", bold())
	Juice.press(b)
	return b


## 금빛 큰 단추(판마다 하나, 실행). 단색(그라데이션·광택·두꺼운 아래 테두리 없음, 2026-12-15 사용자).
static func gold_button(text: String) -> Button:
	var b := button(text, "button")
	b.custom_minimum_size = Vector2(0, num("button_main_h"))   # 금빛 실행 단추 높이 한 값(80)
	var r := num("radius_button")
	var normal := box(color("gold"), color("gold"), r, 0)
	var pressed := box(color("gold_2"), color("gold_2"), r, 0)
	var off := box(color("lock"), color("line"), r, 0)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", off)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, color("gold_text"))
	b.add_theme_color_override("font_disabled_color", color("muted"))
	return b


## 아이콘 그림(assets/art/icons/<id>.png, 그림 담당이 뽑는 중). 없으면 null이고 글자만 쓴다.
static func icon(id: String) -> Texture2D:
	if id == "":
		return null
	var alias: Dictionary = cfg().get("icon_alias", {})
	return tex("res://assets/art/icons/%s.png" % str(alias.get(id, id)))   # 2026-12-17 사용자가 2D 웹툰 벌 고름(옛 판·3D 말랑은 아트/원본/)


## 화면 가장자리 단추(아래 바·오른쪽 줄): 아이콘이 있으면 위에 아이콘, 아래 두 글자. 고른 단추는 초록 테.
static func edge_button(text: String, icon_id: String) -> Button:
	var b := button(text, "small")
	var t := icon(icon_id)
	if t != null:
		b.icon = t
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", num("icon"))
	set_edge_on(b, false)
	return b


static func set_edge_on(b: Button, on: bool) -> void:
	var r := num("radius_button")
	var normal := box(color("card_hi") if on else color("card"), color("moss"), r, 2 if on else 0, 6)   # 고른 것만 초록 테 2
	for k in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(k, normal)
	b.add_theme_stylebox_override("pressed", box(press_bg(normal.bg_color), color("moss"), r, 2 if on else 0, 6))
	var fc := color("moss") if on else color("text")
	for k in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(k, fc)


static func chip(text: String, bg_key: String = "card_hi", fg_key: String = "text") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color(bg_key), Color.TRANSPARENT, 999, 0, 8))
	(p.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 14
	(p.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 14
	var l := label(text, "small", fg_key, true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(l)
	return p


static func card(pad: int = -1) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color("card"), Color.TRANSPARENT, num("radius_card"), 0, pad))
	return p


static func tex(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## 둥근 모서리(또는 원)로 그림을 자르는 재질. size는 그리는 칸 크기.
static func mask(radius: float, circle: bool = false, box_size: Vector2 = Vector2(100, 100)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MASK
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("circle", circle)
	m.set_shader_parameter("box_size", box_size)
	return m


## 화자 얼굴 원: 전신 그림 위쪽(speakers.json face 칸)을 잘라 원으로.
static func face(who: String, size: int) -> Control:
	var sp := ScriptDB.speaker(who)
	var t := tex(str(sp.get("art", "")))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(size, size)
	if t == null:
		return holder
	var at := AtlasTexture.new()
	at.atlas = t
	var r: Array = sp.get("face", [0, 0, 260, 260])
	at.region = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", box(color("card_hi"), Color.TRANSPARENT, 999, 0))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(bg)
	var img := TextureRect.new()
	img.texture = at
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img.material = mask(0, true)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(img)
	return holder


## 짧은 돈: 40000 -> "4만", 3000 -> "3천", 15000 -> "1만 5천", 1500 -> "1,500"
static func short_money(n: int) -> String:
	return Fmt.money(n).trim_suffix(" 원").trim_suffix("원")


## 아래로 짙어지는 띠(그림 위 글을 읽히게). top: 띠가 시작하는 세로 위치(0~1). 부모에 붙이기 전에 부른다.
static func fade_band(top: float) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.anchor_top = top
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = FADE
	m.set_shader_parameter("tint", Color(color("page"), 0.92))
	r.material = m
	return r


## 탭 알약(판·휴대폰 앱의 [여기][다른 곳]): 높이 72, 글자 26, 고름 moss 바탕 + page 글자, 안 고름 card 바탕 + muted.
static func tab(text: String, on: bool) -> Button:
	var b := button(text, "button")
	b.custom_minimum_size = Vector2(0, 72)
	var st := box(color("moss") if on else color("card"), Color.TRANSPARENT, 999, 0, 12)
	st.content_margin_left = 24
	st.content_margin_right = 24
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, st)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, color("page") if on else color("muted"))
	return b


## 그림을 화면(w×h)에 덮게(cover) 늘린 자리. focus_y: 세로로 자를 기준(0 위 ~ 1 아래). 홈 장면과 대화 배경이 같은 값을 쓴다.
static func cover_rect(tex_size: Vector2, w: float, h: float, focus_y: float) -> Rect2:
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return Rect2(0, 0, w, h)
	var s := maxf(w / tex_size.x, h / tex_size.y)
	var sz := tex_size * s
	return Rect2(Vector2((w - sz.x) * 0.5, (h - sz.y) * focus_y), sz)


## 주민 서는 틀 하나(홈·대화 같은 값, 2026-12-16 밤 화면 예시 스타일): 화면 w×h 전체 기준.
## 높이 = 화면 높이의 stand_h_pct%, 위 끝 = 화면 높이의 stand_top_pct%, 가운데 x = 폭의 stand_x_pct%. 폭은 그림 비율대로(아래는 화면 밖으로 잘림).
static func stand_rect(tex_size: Vector2, w: float, h: float) -> Rect2:
	var sh := h * float(num("stand_h_pct")) / 100.0
	var sw := sh * (tex_size.x / tex_size.y if tex_size.y > 0.0 else 0.67)
	var cx := w * float(num("stand_x_pct")) / 100.0
	return Rect2(Vector2(cx - sw * 0.5, h * float(num("stand_top_pct")) / 100.0), Vector2(sw, sh))


## 테두리 있는 판 한 모양(화면 예시): 바탕 색 키, 진한 갈색 테(edge_w), 그림자 없음(2026-12-17 사용자 「게임 안 모든 그림자 삭제」). radius 999면 알약.
static func edge_box(bg_key: String, radius: int, pad: int = 0) -> StyleBoxFlat:
	return box(color(bg_key), color("edge" if CREAM_BG.has(bg_key) else "edge_dk"), radius, num("edge_w"), pad)   # 크림 판은 갈색 테, 어두운 판은 회색 테


## 날씨 덧칠 색(장면에만, 단색 한 겹). 덧칠하지 않는 그림(실내)이거나 맑은 날이면 투명.
static func weather_tint(weather: String, art_key: String) -> Color:
	var wt: Dictionary = cfg().get("weather_tint", {})
	if (wt.get("no_weather_art", []) as Array).has(art_key) or not wt.has(weather):
		return Color(0, 0, 0, 0)
	return Color.html(str(wt[weather]))


## 띄어쓰기에서 줄을 끊되 줄 길이를 고르게(한 낱말만 남는 줄 "먹어.", "가득" 없게). 낱말 가운데서는 안 끊는다.
## 줄 수는 폭 w로 끊은 것과 같게 두고, 그 줄 수가 유지되는 가장 좁은 폭으로 다시 끊는다. font가 null이면 테마 글꼴.
static func wrap_even(text: String, font: Font, fs: int, w: float) -> String:
	if font == null:
		font = theme().default_font
	w *= 0.97   # 글자 칸(Label) 폭과 잰 폭의 작은 차이로 한 번 더 꺾이지 않게
	var out: PackedStringArray = []
	for para in text.split("\n"):
		var words := str(para).split(" ", false)
		var lines := _greedy(words, font, fs, w)
		if lines.size() >= 2:
			var lo := w * 0.4
			var hi := w
			for i in 12:   # 줄 수가 그대로인 가장 좁은 폭
				var mid := (lo + hi) * 0.5
				if _greedy(words, font, fs, mid).size() <= lines.size():
					hi = mid
				else:
					lo = mid
			lines = _greedy(words, font, fs, hi)
		out.append_array(lines)
	return "\n".join(out)


static func _greedy(words: PackedStringArray, font: Font, fs: int, w: float) -> PackedStringArray:
	var lines: PackedStringArray = []
	var cur := ""
	for word in words:
		var t: String = word if cur == "" else cur + " " + word
		if cur != "" and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			lines.append(cur)
			cur = word
		else:
			cur = t
	lines.append(cur)
	return lines
