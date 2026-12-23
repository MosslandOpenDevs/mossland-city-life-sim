class_name InfoParts
extends RefCounted
## 내 정보 판(MeInfo)의 조각: 그림, 알약, 표정 얼굴 원, 정산 막대, 집·일·신용 줄. 크림 판 위 색(ink·cream_press)으로 직접 칠한다.
## 그림자·그라데이션·화살표 없음. 아는 사람 얼굴 줄과 하트는 InfoPeople.
## 그림(표정 얼굴 5·집·일)은 assets/art/info/<이름>.png, 없으면 비슷한 기존 아이콘(FALLBACK).

const ART_DIR := "res://assets/art/info/"
const FALLBACK := {"home": "room_key", "job": "work"}

static var _cache: Dictionary = {}


## 그림 하나. 표정 얼굴(face_*)이 없으면 주인공 얼굴.
static func art(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var t := UiStyle.tex(ART_DIR + id + ".png")
	if t == null:
		t = UiStyle.icon(str(FALLBACK.get(id, id)))
	if t == null and id.begins_with("face_"):
		t = UiStyle.tex("res://assets/art/people/player_face.png")
	_cache[id] = t
	return t


static func cfgd() -> Dictionary:
	return UiStyle.cfg().get("info", {})


static func n(key: String, fallback: float) -> float:
	return float(cfgd().get(key, fallback))


## 색: info 칸의 #hex 또는 색 키.
static func col(key: String, fallback: String) -> Color:
	var v := str(cfgd().get(key, fallback))
	return Color.html(v) if v.begins_with("#") else UiStyle.color(v)


static func pic(t: Texture2D, px: float, round_mask: bool = false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if round_mask:
		r.material = UiStyle.mask(px * 0.5, true, Vector2(px, px))
	return r


static func text(t: String, size_key: String, color_key: String, is_bold: bool = false) -> Label:
	var l := UiStyle.label(t, size_key, color_key, is_bold)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 알약: [그림] 글. bg·fg는 색 키.
static func pill(t: Texture2D, words: String, bg: String = "cream_press", fg: String = "ink", h: float = 56.0, size_key: String = "small") -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiStyle.box(UiStyle.color(bg), Color.TRANSPARENT, 999, 0, 0)
	sb.content_margin_left = 10 if t != null else 16
	sb.content_margin_right = 16
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(0, h)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(hb)
	if t != null:
		hb.add_child(pic(t, h - 14.0))
	hb.add_child(text(words, size_key, fg, true))
	return p


## 둥근 칸 바탕(크림 위 한 단 진한 칸).
static func card(pad: int = 16, bg: String = "cream_press", r: int = 20) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color(bg), Color.TRANSPARENT, r, 0, pad))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 표정 얼굴 원(옅은 주황 원 위에 얼굴 그림). ring > 0이면 갈색 테.
static func mood_face(mood: String, px: float, ring: int = 0) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(px, px)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("orange_soft"), UiStyle.color("edge"), 999, ring))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	var inner := px - ring * 2.0
	var r := pic(art("face_" + mood), inner, true)
	r.position = Vector2(ring, ring)
	r.size = Vector2(inner, inner)
	holder.add_child(r)
	return holder


## 굵은 가로 막대(바탕 옅은 갈색, 채움은 색 키).
static func bar(key: String, frac: float, h: float) -> Control:
	var c := Bar.new()
	c.key = key
	c.frac = clampf(frac, 0.0, 1.0)
	c.custom_minimum_size = Vector2(0, h)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func track() -> Color:
	return Color(UiStyle.color("ink"), 0.12)


# ---- 정산 ----

static func settle_frac(d: Dictionary) -> float:
	return clampf(float(d.get("money", 0)) / maxf(1.0, float(d.get("settle_total", 0))), 0.0, 1.0)


static func settle_done(d: Dictionary) -> bool:
	return int(d.get("money", 0)) >= int(d.get("settle_total", 0))


## 정산 막대(다 모으면 초록).
static func settle_bar(d: Dictionary, h: float) -> Control:
	return bar("energy" if settle_done(d) else "gold", settle_frac(d), h)


## 다 모았으면 "다 모았어요" 알약, 아니면 null(남은 날은 위 카드에 있다).
static func settle_done_pill(d: Dictionary) -> PanelContainer:
	return pill(null, Data.text("info.settle_done"), "orange_soft", "ink", 36, "tag") if settle_done(d) else null


## 정산 숫자 줄: 모은 돈(왼쪽, 굵게) ... 낼 돈(오른쪽, 흐리게).
static func settle_nums(d: Dictionary) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(text(Fmt.money(int(d.get("money", 0))), "small", "ink", true))
	hb.add_child(spacer())
	hb.add_child(text(Fmt.money(int(d.get("settle_total", 0))), "small", "ink_muted"))
	return hb


# ---- 집·일·신용 줄 ----

static func credit_grade(d: Dictionary) -> int:
	return clampi(10 - int(float(d.get("credit", 0)) / maxf(1.0, n("credit_step", 100))), 1, 10)


## 신용 배지: 초록 원 안에 등급 숫자.
static func grade_badge(g: int, px: float) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.box(col("grade_bg", "#3F7D52"), Color.TRANSPARENT, 999, 0, 0))
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := text(str(g), "big" if px >= 56 else ("line" if px >= 40 else "small"), "ink", true)
	l.add_theme_color_override("font_color", col("grade_text", "#F1FBEA"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## 줄 하나: 그림(없으면 흐리게) + 값 한 줄. 이름 글은 없다(그림이 뜻을 말함).
static func fact(pic_node: Control, value: String, empty: bool) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if empty:
		pic_node.modulate.a = 0.35
	hb.add_child(pic_node)
	var v := text(value, "small", "ink_muted" if empty else "ink", not empty)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hb.add_child(v)
	return hb


## 집·일·신용 한 칸(줄 셋). icon_px는 그림 크기. 외상은 위 카드에 있어 여기 넣지 않는다.
static func facts(d: Dictionary, icon_px: float) -> PanelContainer:
	var p := card(10, "cream_press", 18)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 6)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)
	var home := str(d.get("home", ""))
	c.add_child(fact(pic(art("home"), icon_px), home if home != "" else Data.text("info.none"), home == ""))
	var job := str(d.get("job", ""))
	var jt := UiStyle.icon(str(d.get("job_id", "")).trim_prefix("job."))
	c.add_child(fact(pic(jt if jt != null else art("job"), icon_px), job if job != "" else Data.text("info.none"), job == ""))
	var g := credit_grade(d)
	c.add_child(fact(grade_badge(g, icon_px), Data.text("info.grade", {"n": g}), false))
	return p


class Bar extends Control:
	var key := ""
	var frac := 0.0

	func _draw() -> void:
		var r := int(size.y * 0.5)
		draw_style_box(UiStyle.box(InfoParts.track(), Color.TRANSPARENT, r, 0, 0), Rect2(Vector2.ZERO, size))
		if frac > 0.0:
			var w := maxf(size.y, size.x * frac)
			draw_style_box(UiStyle.box(UiStyle.color(key), Color.TRANSPARENT, r, 0, 0), Rect2(0, 0, w, size.y))
