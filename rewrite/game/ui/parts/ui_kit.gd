class_name UiKit
## 색, 글꼴, 단추·글·줄 만들기. 그림 없이 단색과 글자, 코드로 그린 도형만 쓴다.
## 색과 모양은 테마(data/ui/theme_*.json)에서 읽는다. UiTheme.apply()가 게임 시작 때 한 번 채운다.
## 아래 값은 테마 A(동네 생활, 지금 모습)와 같은 기본값이다.

static var BG := Color("f4f1ea")
static var CARD := Color("ffffff")
static var TEXT := Color("1f2420")
static var SUB := Color("545b55")
static var ACCENT := Color("2e6b4f")
static var ACCENT_SOFT := Color("dcebe2")
static var ON_ACCENT := Color.WHITE       ## 진한 단추 위 글
static var SOFT_TEXT := Color("22503b")   ## 연한 단추 위 글
static var SOFT_BORDER := Color("2e6b4f") ## 연한 단추 테두리(C1은 금색 대신 밝은 회색, 금색은 주 단추·보상만)
static var WARN := Color("9c3f17")
static var LINE := Color("d9d3c6")    ## 흐린 구분선(막대 바닥 등). 단추·카드 경계에는 BORDER를 쓴다
static var BORDER := Color("8a8274")  ## 단추·카드 테두리(바탕 대비 3:1 이상, 조사 3-2)
static var DIM := Color(0, 0, 0, 0.45)
static var BAND := Color("e4dfd2")   ## 맨 아래 고정 메뉴 띠
static var NAV_TEXT := Color("204b37")
static var DIS_BG := Color("ebe7de")
static var DIS_BORDER := Color("b9b2a4")
static var HEAD_BG := Color("ffffff")   ## 상단 카드·장 머리줄 바탕
static var HEAD_TEXT := Color("1f2420")
static var INK := Color("2b2a26")       ## 그림(아이콘) 선
static var RAISED := Color("ffffff")    ## 띄운 표면(확인창·묻는 창)
static var BAR_EMPTY := Color("d9d3c6") ## 막대 빈 부분
static var PRESS_SHIFT := 0.12          ## 누름 바탕: 양수면 어둡게, 음수면 밝게(어두운 테마)
static var TONES: Dictionary = {}       ## 그림 색(장소·상태 갈래별, 테마의 tone)
static var SECONDARY := Color("a7cfaf") ## 보조색(사람 원)
static var MONEY := Color("2e6b4f")     ## 돈 글자(번 돈·남은 현금)
static var BAR := Color("2e6b4f")       ## 상태 막대 채움(30 이하는 WARN)
static var BAR_H := 12                  ## 상태 막대 높이
static var STRIPE := 0                  ## 결과 글 왼쪽 주색 띠 두께(0이면 없음)
static var PERSON_STYLE := "fill"       ## ring: 테두리 원 + 같은 색 글자, fill: 채운 원
static var PLACE_STYLE := "bare"        ## bare: 그림만, chip: 둥근 판 위 그림
static var RADIUS := 14
static var CARD_RADIUS := 16
static var SHEET_RADIUS := 24
static var BW := 2                      ## 단추 테두리 두께
static var CARD_BW := 2                 ## 카드 테두리 두께(0이면 바탕색 차이로만 나눈다)
static var TITLE_EMB := 0.0             ## 제목 글 굵게(0이면 보통)

## 글자 크기 다섯 단계 + 보상(notes/design-mockup-proposals.md 3-1, 720 폭 설계값, 휴대폰에서는 약 0.52배).
const FS_REWARD := 80   ## 보상 화면 전용(정산 남은 현금, 첫 급여)
const FS_BIG := 56      ## 1 · 돈(메인 현금)
const FS_TITLE := 44    ## 2 · 제목(장소 이름, 화면·창 제목)
const FS_BODY := 34     ## 3 · 본문(결과 글, 대사, 단추 글)
const FS_NUM := 30      ## 4 · 숫자(막대 숫자, 시각, 이름, 목표 줄)
const FS_SMALL := 26    ## 5 · 보조(라벨, 둘째 줄, 하단 메뉴). 이보다 작게 쓰지 않는다
const FS_REC := 38      ## 추천 단추 글(단계 밖 하나)
const BTN_H := 88
const REC_H := 120      ## 추천 단추 높이
const GAP := 16
const LINE_K := 0.45    ## 여러 줄 글 줄 사이(크기 × 0.45 → 줄 높이 약 1.45배)

static var _font: Font = null
static var _bold: Font = null
static var _title: Font = null
static var _theme: Theme = null


## 테마를 바꾼 뒤 부른다(만들어 둔 테마·굵은 제목 글꼴을 버린다).
static func reset_cache() -> void:
	_theme = null
	_title = null


## 기본 글꼴. 숫자는 고정 폭(tnum)으로 그려 돈·시각이 세어 올라갈 때 글자가 흔들리지 않게 한다(디자이너 10절).
static func font() -> Font:
	if _font == null:
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/pretendard_subset.otf")
		f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
		_font = f
	return _font


## 굵은 글(현금 같은 핵심 숫자). 글꼴 파일을 늘리지 않고 같은 글꼴을 두껍게 그린다.
static func bold() -> Font:
	if _bold == null:
		var f := FontVariation.new()
		f.base_font = (font() as FontVariation).base_font
		f.opentype_features = (font() as FontVariation).opentype_features
		f.variation_embolden = 0.7
		_bold = f
	return _bold


## 누른 칸 바탕: 밝은 테마는 한 단 어둡게, 어두운 테마는 한 단 밝게.
static func press_of(c: Color, k: float = 1.0) -> Color:
	return c.darkened(PRESS_SHIFT * k) if PRESS_SHIFT >= 0.0 else c.lightened(-PRESS_SHIFT * k)


## 그림 색 하나(없으면 강조색).
static func tone(key: String) -> Color:
	return TONES.get(key, ACCENT)


## 제목 글(테마가 굵게를 정하면 굵게, 아니면 보통 글꼴).
static func title_font() -> Font:
	if TITLE_EMB <= 0.0:
		return font()
	if _title == null:
		var f := FontVariation.new()
		f.base_font = (font() as FontVariation).base_font
		f.opentype_features = (font() as FontVariation).opentype_features
		f.variation_embolden = TITLE_EMB
		_title = f
	return _title


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = FS_BODY
	t.set_color("font_color", "Label", TEXT)
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(st, "Button", box(CARD if st != "pressed" else ACCENT_SOFT, BORDER, BW))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", TEXT)
	t.set_color("font_disabled_color", "Button", SUB)
	t.set_constant("separation", "VBoxContainer", GAP)
	t.set_constant("separation", "HBoxContainer", GAP)
	t.set_stylebox("panel", "PanelContainer", box(CARD, LINE, 0, 0))
	_theme = t
	return t


## radius가 -1이면 테마의 단추 둥글기를 쓴다.
static func box(bg: Color, border: Color = Color.TRANSPARENT, bw: int = 0, radius: int = -1, pad: int = 16) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(bw)
	b.set_corner_radius_all(RADIUS if radius < 0 else radius)
	b.content_margin_left = pad
	b.content_margin_right = pad
	b.content_margin_top = pad * 0.6
	b.content_margin_bottom = pad * 0.6
	return b


static func label(text: String, size: int = FS_BODY, color: Color = TEXT, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size >= FS_TITLE and TITLE_EMB > 0.0:
		l.add_theme_font_override("font", title_font())
	if wrap:
		# 여러 줄 글은 줄 사이를 띄운다(글자 크기의 약 1.4배 줄 높이, 조사 3-1).
		l.add_theme_constant_override("line_spacing", int(size * LINE_K))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## kind: "primary"(진한 초록), "soft"(연한 초록), "plain"(흰 바탕), "flat"(테 없음), "nav"(고정 메뉴 띠 위 글자 단추)
static func button(text: String, kind: String = "plain", h: int = BTN_H, size: int = FS_BODY) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", size)
	b.set_meta("text", text)
	var bg := CARD
	var fg := TEXT
	var border := BORDER
	var bw := BW
	match kind:
		"primary":
			bg = ACCENT
			fg = ON_ACCENT
			border = ACCENT
		"soft":
			bg = ACCENT_SOFT
			border = SOFT_BORDER
			fg = SOFT_TEXT
		"flat":
			bg = Color.TRANSPARENT
			bw = 0
		"nav":
			bg = Color.TRANSPARENT
			bw = 0
			fg = NAV_TEXT
	b.add_theme_stylebox_override("normal", box(bg, border, bw))
	b.add_theme_stylebox_override("hover", box(bg, border, bw))
	# 누르면 바탕이 한 단계 진해진다(테두리는 그대로).
	var down := box(press_of(bg) if bg.a > 0 else (press_of(BAND, 0.7) if kind == "nav" else ACCENT_SOFT), border, bw)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("hover_pressed", down)
	# 꺼진(흐린) 칸: 칸 바탕은 연한 회갈색, 글은 SUB(대비 5:1 이상). 띠 위 글자·테 없는 단추는 바탕 없이 글만 흐리게 한다.
	var flat := kind == "nav" or kind == "flat"
	b.add_theme_stylebox_override("disabled", box(Color.TRANSPARENT if flat else DIS_BG, Color.TRANSPARENT if flat else DIS_BORDER, 0 if flat else bw))
	b.add_theme_color_override("font_disabled_color", SUB)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, fg)
	# 줄바꿈을 켠 단추는 가로 줄(HBox)에서 폭이 0으로 줄어든다(고도 규칙 14). 넓은 세로 목록에서만 wrap()으로 켠다.
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	Motion.hook_press(b)
	# 막힌(흐린) 칸을 누르면 짧게 흔들어 "지금은 못 해"를 손에 알린다. 누름 신호·창·상태는 그대로다.
	b.gui_input.connect(func(e: InputEvent) -> void:
		if b.disabled and e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			Motion.shake(b))
	return b


## 세로 목록의 넓은 단추에서만 긴 글을 줄바꿈한다.
static func wrap(b: Button) -> Button:
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## 이름 - 값 한 줄(값은 오른쪽).
static func row(name: String, value: String, value_color: Color = TEXT) -> HBoxContainer:
	var h := HBoxContainer.new()
	var a := label(name, FS_SMALL, SUB, false)
	a.custom_minimum_size.x = 160
	var b := label(value, FS_BODY, value_color, false)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(b)
	return h


static func card(pad: int = 20) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(CARD, BORDER, CARD_BW, CARD_RADIUS, pad))
	return p


static func vbox(sep: int = GAP) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = GAP) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func fill(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


static func expand(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## 단추 아래쪽에 작은 둘째 줄(예: "30분 · 9만 원")을 붙인다. 단추 글(text)은 그대로 두고 위로 올린다.
## avail이 0보다 크면 그 폭(px)에 들어가도록 글자를 줄인다(최소 18). 흐린 칸의 이유처럼 칸 안에 꼭 들어가야 할 때 쓴다.
static func sub_line(b: Button, sub: String, avail: float = 0.0) -> Button:
	if sub == "":
		return b
	var lines := sub.split("\n")   # 여러 줄이면(칸이 좁을 때 화면이 묶음마다 나눔) 그만큼 아래 여백을 더 둔다
	var extra := FS_SMALL * lines.size() + 4 * (lines.size() - 1)
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := b.get_theme_stylebox(st).duplicate() as StyleBoxFlat
		if sb == null:
			continue
		sb.content_margin_bottom += extra
		b.add_theme_stylebox_override(st, sb)
	var size := FS_SMALL
	if avail > 0.0:
		for ln: String in lines:
			while size > 18 and font().get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > avail:
				size -= 1
	var l := label(sub, size, SUB, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.offset_top = -extra - 14
	l.offset_bottom = -8
	l.name = "Sub"
	b.add_child(l)
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, BTN_H + 8)
	return b


## 단추 왼쪽에 그림(IconView)을 붙이고 글은 그만큼 오른쪽으로 민다. 그림은 누름을 받지 않는다.
static func with_icon(b: Button, icon: Control, gap: int = 12) -> Button:
	var w := icon.custom_minimum_size.x
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := b.get_theme_stylebox(st).duplicate() as StyleBoxFlat
		if sb == null:
			continue
		sb.content_margin_left += w + gap
		b.add_theme_stylebox_override(st, sb)
	icon.name = "Icon"
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_left = 14
	icon.offset_right = 14 + w
	icon.offset_top = -w / 2.0
	icon.offset_bottom = w / 2.0
	b.add_child(icon)
	return b


## 가로 구분선(시안 C는 상자 대신 선으로 나눈다).
static func rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINE
	r.custom_minimum_size.y = 2
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
