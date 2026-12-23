class_name InfoPeople
extends RefCounted
## 내 정보 판의 "아는 사람" 줄: 만난 주민 얼굴 원 + 하트 칸(호감). 아직 아무도 없으면 흐린 빈 원 + 빈 상태 글.
## 호감은 저장 likes(Game.add_like, 대본 "like 누구 +n"). 하트 한 칸 = info.heart_step 점(잠정), 반 칸까지, 최대 info.hearts 칸.


## 만난 사람: likes에 있고 화자 그림이 있는 사람, 호감 큰 차례.
static func known(d: Dictionary) -> Array:
	var likes: Dictionary = d.get("likes", {})
	var out: Array = []
	for who in likes:
		if str(ScriptDB.speaker(str(who)).get("art", "")) != "":
			out.append({"who": str(who), "like": int(likes[who])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["like"]) > int(b["like"]))
	return out


## 호감 -> 하트 칸 수(0.5 단위).
static func hearts_of(like: int) -> float:
	var step := maxf(1.0, InfoParts.n("heart_step", 10))
	return clampf(roundf(float(like) / step * 2.0) * 0.5, 0.0, InfoParts.n("hearts", 5))


## 하트 줄(채운 칸 + 빈 칸).
static func hearts(v: float, px: float) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in int(InfoParts.n("hearts", 5)):
		var h := Heart.new()
		h.fill = clampf(v - i, 0.0, 1.0)
		h.custom_minimum_size = Vector2(px, px)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(h)
	return hb


## 주민 얼굴 원(speakers.json face 칸을 원으로 자름). who가 빈 글이면 흐린 빈 원.
static func face(who: String, px: float) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(px, px)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("orange_soft") if who != "" else InfoParts.track(), Color.TRANSPARENT, 999, 0))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	if who == "":
		return holder
	var sp := ScriptDB.speaker(who)
	var t := UiStyle.tex(str(sp.get("art", "")))
	if t == null:
		return holder
	var at := AtlasTexture.new()
	at.atlas = t
	var r: Array = sp.get("face", [0, 0, 260, 260])
	at.region = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var img := InfoParts.pic(at, px, true)
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(img)
	return holder


## 한 사람: 얼굴 / 이름(작게) / 하트.
static func person(who: String, like: int, px: float) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 4)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(face(who, px))
	var l := InfoParts.text(str(ScriptDB.speaker(who).get("name", who)), "tag", "ink", true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(l)
	c.add_child(hearts(hearts_of(like), InfoParts.n("heart", 18)))
	return c


## 얼굴 줄. 아무도 없으면 흐린 빈 원 셋 + 글.
static func row(d: Dictionary, px: float) -> Control:
	var list := known(d)
	var hb := HFlowContainer.new()   # 사람이 많아지면 다음 줄로
	hb.add_theme_constant_override("h_separation", int(InfoParts.n("people_gap", 20)))
	hb.add_theme_constant_override("v_separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if list.is_empty():
		for i in 3:
			hb.add_child(face("", px * 0.8))
		var c := VBoxContainer.new()
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.add_theme_constant_override("separation", 0)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(InfoParts.text(Data.text("info.people_none"), "small", "ink", true))
		c.add_child(InfoParts.text(Data.text("info.people_hint"), "tag", "ink_muted"))
		hb.add_child(c)
		return hb
	for p in list:
		hb.add_child(person(str(p["who"]), int(p["like"]), px))
	return hb


class Heart extends Control:
	var fill := 0.0

	func _shape() -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 40:
			var t := TAU * i / 40.0
			pts.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))))
		var k := minf(size.x, size.y) / 34.0
		var out := PackedVector2Array()
		for p in pts:
			out.append(size * 0.5 + Vector2(p.x, p.y + 2.5) * k)
		return out

	func _draw() -> void:
		var h := _shape()
		draw_colored_polygon(h, InfoParts.track())
		if fill <= 0.0:
			return
		var c := InfoParts.col("heart_color", "#E5483A")
		if fill >= 1.0:
			draw_colored_polygon(h, c)
			return
		var half := PackedVector2Array([Vector2(-1, -1), Vector2(size.x * fill, -1), Vector2(size.x * fill, size.y + 1), Vector2(-1, size.y + 1)])
		for part in Geometry2D.intersect_polygons(h, half):
			draw_colored_polygon(part, c)
