class_name UiKit
extends RefCounted
## 촘촘한 홈(2026-12-16 시안_홈2, 기획 19번)에서 함께 쓰는 작은 부품: 누름 칸, 둥근 모서리 덮개, 인물 자르기, 2판 토큰.
## 누를 수 있는 것은 바탕이 있는 칸(19번 0-7). 판정은 뗄 때(18px 안, 끌면 취소), 눌림은 0.96 + 한 단 밝게.

const TAP_PX := 18.0


static func h2(key: String, fallback: float = 0.0) -> float:
	return float((UiStyle.cfg().get("home2", {}) as Dictionary).get(key, fallback))


## 바탕 있는 누름 칸(Button, 글은 자식 Label). on_tap(칸)은 뗄 때. name은 접근성 이름.
static func cell(bg_key: String = "card", name: String = "") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	var r := UiStyle.num("r2")
	var normal := UiStyle.box(UiStyle.color(bg_key), Color.TRANSPARENT, r, 0, 0)
	var down := UiStyle.box(UiStyle.press_bg(UiStyle.color(bg_key)), Color.TRANSPARENT, r, 0, 0)
	for k in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(k, normal)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())   # focus 상자는 normal 위에 한 번 더 그려져 누른 뒤 칸이 진해졌다
	b.add_theme_stylebox_override("pressed", down)
	b.tooltip_text = ""
	b.set_meta("aname", name)
	Juice.press(b)
	return b


## 눈에 보이는 알약은 낮고(vis_h) 누름 칸은 56 이상인 단추(2026-12-16 밤 화면 예시의 얇은 게이지·타이머·대화창 작은 단추).
## 단추 자체는 투명, 자식 Panel "Pill"이 세로 가운데에 알약을 그린다. 글·아이콘은 단추 좌표로 넣는다.
static func hit_pill(bg_key: String, vis_h: float, aname: String = "") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE   # 누른 뒤 사각 포커스 테두리가 알약과 겹치지 않게(QA 2026-12-16)
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	for k in ["normal", "hover", "focus", "disabled", "pressed"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.tooltip_text = ""
	b.set_meta("aname", aname)
	var pill := Panel.new()
	pill.name = "Pill"
	pill.add_theme_stylebox_override("panel", UiStyle.edge_box(bg_key, 999, 0))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pill)
	b.resized.connect(func() -> void:
		pill.position = Vector2(0, (b.size.y - vis_h) * 0.5)
		pill.size = Vector2(b.size.x, vis_h))
	b.button_down.connect(func() -> void: (pill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UiStyle.press_bg(UiStyle.color(bg_key)))
	b.button_up.connect(func() -> void: (pill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UiStyle.color(bg_key))
	Juice.press(b)
	return b


## 알약 단추에서 눈에 보이는 알약(Pill 자식)만의 전역 사각형(세부 카드의 고른 표시 테가 알약 모양으로 따라가게).
static func pill_rect(b: Button) -> Rect2:
	var p := b.get_node_or_null("Pill") as Control
	return p.get_global_rect() if p != null else b.get_global_rect()


## 단추의 아이콘 그림 바꾸기(날씨 칸).
static func set_pill_icon(b: Button, icon_id: String) -> void:
	(b.get_node("Icon") as TextureRect).texture = UiStyle.icon(icon_id)


## 칸 안에 글 한 줄(Label, 누름은 칸이 받음).
static func put_label(parent: Control, text: String, size_key: String, color_key: String, is_bold: bool, at: Vector2, w: float, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := UiStyle.label(text, size_key, color_key, is_bold)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = at
	l.size = Vector2(w, 0)
	parent.add_child(l)
	return l


## 글 실제 폭. clip_text나 말줄임을 켠 Label은 get_minimum_size().x가 0이라 글꼴로 잰다.
static func text_w(l: Label) -> float:
	return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x


## 글이 폭 w에 안 들어가면 글자 크기를 18까지 한 단씩 줄여 맞춘다(처음 크기는 meta로 기억해 다시 늘림).
static func fit_font(l: Label, w: float, min_fs: int = 18) -> void:
	if not l.has_meta("base_fs"):
		l.set_meta("base_fs", l.get_theme_font_size("font_size"))
	var fs := int(l.get_meta("base_fs"))
	while fs > min_fs and l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)


## 다른 글(text)을 이 Label의 글꼴·크기로 쟀을 때 폭(자리 계산용: 값이 바뀌어도 칸이 안 흔들리게 가장 긴 글로 잰다).
static func text_w_of(l: Label, text: String) -> float:
	return l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x


static func icon_rect(id: String, sz: float) -> TextureRect:
	var ic := TextureRect.new()
	ic.texture = UiStyle.icon(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size = Vector2(sz, sz)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic


## 그림 카드의 둥근 모서리: 바깥을 바탕색으로 덮는 테(clip_contents는 네모로만 자르니까). 그림·이름표 위 맨 위에 둔다.
static func corner_cover(radius: int, bg_key: String = "page") -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.bg_color = Color.TRANSPARENT
	sb.border_color = UiStyle.color(bg_key)
	sb.set_border_width_all(radius)
	sb.set_corner_radius_all(radius * 2)
	sb.set_expand_margin_all(float(radius))
	sb.anti_aliasing = true
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return p


## 인물 자르기(speakers.json crop.<장면>: scale 그림 배율, cx 가운데 x, top 그림 위 끝 y — 기준 카드 폭 ref_w 688 픽셀).
## 카드 폭 w가 다르면 같은 비율로. 값이 없으면 home 값, 그것도 없으면 가운데·0.74배.
static func crop_rect(who: String, scene: String, tex_size: Vector2, w: float) -> Rect2:
	var sp := ScriptDB.speaker(who)
	var all: Dictionary = sp.get("crop", {})
	var c: Dictionary = all.get(scene, all.get("home", {}))
	var ref := float(c.get("ref_w", 688.0))
	var k := w / ref
	var sc := float(c.get("scale", 0.74)) * k
	var sz := tex_size * sc
	var cx := float(c.get("cx", ref * 0.5)) * k
	var top := float(c.get("top", 24.0)) * k
	return Rect2(Vector2(cx - sz.x * 0.5, top), sz)


## 짧은 돈(“5만 2천”, 원 없이): 작은 칸 값.
static func short(n: int) -> String:
	return (Fmt.MINUS if n < 0 else "") + UiStyle.short_money(absi(n))


## 닫기 단추 한 모양(2026-12-16 사용자 "팝업 끄는 것도 없음"): 누름 칸 88, 둥근 단색 동그라미 56, 그 안에 코드로 그린 ✕(글꼴 기호 아님).
## 뜨는 창마다 오른쪽 위 같은 자리. 이름 "Close"(시험이 찾음).
static func close_button(bg_key: String = "card_hi") -> Button:
	var b := Board.shape_button("x")
	b.name = "Close"
	b.size = b.custom_minimum_size
	b.set_meta("aname", Data.text("h2.close"))
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color(bg_key), Color.TRANSPARENT, 28, 0, 0))
	disc.position = Vector2(16, 16)
	disc.size = Vector2(56, 56)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(disc)
	b.move_child(disc, 0)   # 선 아래에 바탕
	return b


## (안 씀) "누르면 세부가 열린다" › 도형. 2026-12-16 밤 사용자 "버튼에 화살표 지워"로 홈·판·카드에서 뺐다. 옛 home_view.gd만 부른다.
## 칸 크기가 바뀌면 따라간다. 글꼴 기호를 쓰지 않는다.
static func add_chevron(b: Control, color_key: String = "muted") -> Line2D:
	var l := Line2D.new()
	l.name = "Chevron"
	l.width = 3
	l.default_color = UiStyle.color(color_key)
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.points = PackedVector2Array([Vector2(-5, -9), Vector2(4, 0), Vector2(-5, 9)])
	b.add_child(l)
	var put := func() -> void: l.position = Vector2(b.size.x - 16.0, b.size.y * 0.5)
	b.resized.connect(put)
	put.call()
	return l
