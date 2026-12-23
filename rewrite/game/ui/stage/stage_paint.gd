class_name StagePaint
## 무대 장면 그리기(정적 함수). 장면 자료(data/ui/scenes.json)를 읽어 CanvasItem에 단색 도형으로 그린다.
## 그림 파일 없이 다각형만 쓴다. 좌표는 0~1 정사각형이고, 그릴 때 한 번 칸 크기로 늘린다. 움직임 계산은 StageMotion.

const DATA_PATH := "res://data/ui/scenes.json"
const OVAL_N := 20
const STARS: Array = [Vector2(0.18, 0.06), Vector2(0.42, 0.13), Vector2(0.63, 0.05), Vector2(0.88, 0.16), Vector2(0.31, 0.27), Vector2(0.76, 0.33)]

static var _data: Dictionary = {}
static var _loaded := false
static var _rope := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## 장면 자료 전체. 처음 부를 때 읽고 도형을 미리 다각형으로 바꿔 둔다.
static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if parsed is Dictionary:
			_data = parsed
			_prepare_all()
		else:
			push_error("무대 장면 자료를 읽지 못했다: " + DATA_PATH)
	return _data


## 장소 key에 맞는 장면. 별칭(bench)과 대체(house:* → 일반 방, 그 밖 → 일반 거리)를 거친다.
static func scene_for(key: String) -> Dictionary:
	var scenes: Dictionary = data().get("scenes", {})
	var alias: Dictionary = data().get("alias", {})
	var k: String = String(alias.get(key, key))
	if scenes.has(k):
		return scenes[k]
	var fb: Dictionary = data().get("fallback", {})
	var fk: String = String(fb.get("house", "_room")) if k.begins_with("house:") else String(fb.get("other", "_street"))
	return scenes.get(fk, {})


static func scene_keys() -> Array:
	return (data().get("scenes", {}) as Dictionary).keys()


# ---------- 준비(한 번)

static func _prepare_all() -> void:
	var scenes: Dictionary = _data.get("scenes", {})
	for k: String in scenes:
		var sc: Dictionary = scenes[k]
		for sh: Dictionary in sc.get("shapes", []):
			_prep_shape(sh)
		for g: Dictionary in sc.get("motion", []):
			for sh: Dictionary in g.get("shapes", []):
				_prep_shape(sh)


static func _prep_shape(sh: Dictionary) -> void:
	var a: Array = sh.get("a", [])
	var pts := PackedVector2Array()
	match String(sh.get("t", "r")):
		"r":
			var x := float(a[0])
			var y := float(a[1])
			var w := float(a[2])
			var h := float(a[3])
			pts = PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
		"p":
			for i in range(0, a.size() - 1, 2):
				pts.append(Vector2(float(a[i]), float(a[i + 1])))
		"o":
			var c := Vector2(float(a[0]), float(a[1]))
			var rx := float(a[2])
			var ry := float(a[3]) if a.size() > 3 else rx
			for i in OVAL_N:
				var ang := TAU * float(i) / OVAL_N
				pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
		"l":
			var p1 := Vector2(float(a[0]), float(a[1]))
			var p2 := Vector2(float(a[2]), float(a[3]))
			var d := (p2 - p1).normalized()
			var n := Vector2(-d.y, d.x) * float(sh.get("w", 0.012)) * 0.5
			pts = PackedVector2Array([p1 + n, p2 + n, p2 - n, p1 - n])
	sh["_pv"] = pts


# ---------- 색

## 장면에서 쓰는 색 이름표. 팔레트 + 장소 색(tone, tone_d, tone_l). UiTheme.apply() 뒤에 부른다.
static func make_colors(sc: Dictionary) -> Dictionary:
	var cols: Dictionary = {}
	var pal: Dictionary = data().get("palette", {})
	for k: String in pal:
		cols[k] = Color(String(pal[k]))
	var tv: Variant = UiKit.TONES.get(String(sc.get("tone", "park")))
	var tc := Color("a6a39e")
	if tv is Color:
		tc = tv
	cols["tone"] = tc
	cols["tone_d"] = tc.darkened(0.4)
	cols["tone_l"] = tc.lightened(0.3)
	return cols


static func col(cols: Dictionary, key: String) -> Color:
	var c: Variant = cols.get(key)
	if c is Color:
		return c
	if Color.html_is_valid(key):
		var hc := Color.html(key)
		cols[key] = hc
		return hc
	return Color(1, 0, 1)


## 시각(0~1439)에 따른 하늘 색과 어둠. 시간대 경계 앞 blend분 동안 앞 시간대에서 서서히 바뀐다.
static func env_at(minute: int) -> Dictionary:
	var sk: Dictionary = data().get("sky", {})
	var slots: Array = sk.get("slots", [])
	var blend := float(sk.get("blend", 30))
	var m := clampi(minute, 0, 1439)
	var cur := -1
	for i in slots.size():
		var s: Dictionary = slots[i]
		var f := int(s["from"])
		var e := int(s["to"])
		if (f < e and m >= f and m < e) or (f > e and (m >= f or m < e)):
			cur = i
	if cur < 0:
		return {"sky": Color("7fb0c8"), "dim": 0.0, "night": 0.0}
	var c: Dictionary = slots[cur]
	var p: Dictionary = slots[(cur + slots.size() - 1) % slots.size()]
	var w := clampf(float((m - int(c["from"]) + 1440) % 1440) / maxf(blend, 1.0), 0.0, 1.0)
	return {
		"sky": Color(String(p["sky"])).lerp(Color(String(c["sky"])), w),
		"dim": lerpf(float(p["dim"]), float(c["dim"]), w),
		"night": lerpf(float(p["night"]), float(c["night"]), w),
	}


# ---------- 그리기

## rect(정사각형) 안에 장면을 그린다. t는 움직임 시각(초). 빛(g)은 어둠 위에 한 번 더 그린다.
static func draw(ci: CanvasItem, sc: Dictionary, rect: Rect2, env: Dictionary, cols: Dictionary, t: float) -> void:
	var s := minf(rect.size.x, rect.size.y)
	var base := Transform2D(Vector2(s, 0), Vector2(0, s), rect.position)
	ci.draw_set_transform_matrix(base)
	_bg(ci, sc, env, cols)
	var shapes: Array = sc.get("shapes", [])
	var motion: Array = sc.get("motion", [])
	for sh: Dictionary in shapes:
		if not sh.has("g"):
			_shape(ci, sh, base, Transform2D.IDENTITY, cols, 1.0)
	for g: Dictionary in motion:
		if not g.has("g"):
			_group(ci, g, base, cols, t, 1.0)
	var dim := float(env.get("dim", 0.0)) * (0.6 if bool(sc.get("indoor", false)) else 1.0)
	if dim > 0.001:
		ci.draw_set_transform_matrix(base)
		ci.draw_rect(Rect2(0, 0, 1, 1), Color(0.03, 0.04, 0.09, dim))
	var gk := lerpf(0.55, 1.0, float(env.get("night", 0.0)))
	for sh: Dictionary in shapes:
		if sh.has("g"):
			_shape(ci, sh, base, Transform2D.IDENTITY, cols, gk)
	for g: Dictionary in motion:
		if g.has("g"):
			_group(ci, g, base, cols, t, gk)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## 정사각 그림 밖 무대(위아래·좌우 여유)를 그 장면의 벽(하늘)·바닥 색으로 잇는다(2026-12-21 UI 간격 검토).
## 그림은 1:1 그대로이고, 남는 높이를 바탕색 띠 대신 장면이 이어지는 면으로 쓴다. 밤 어둠도 같이 덮는다.
static func draw_surround(ci: CanvasItem, sc: Dictionary, full: Rect2, sq: Rect2, env: Dictionary, cols: Dictionary) -> void:
	var bg: Dictionary = sc.get("bg", {})
	var horizon := sq.position.y + sq.size.y * float(bg.get("fy", 0.6))
	var top: Color = env.get("sky", Color("7fb0c8")) if bool(bg.get("sky", false)) else col(cols, String(bg.get("wall", "g2")))
	ci.draw_rect(Rect2(full.position, Vector2(full.size.x, horizon - full.position.y)), top)
	ci.draw_rect(Rect2(Vector2(full.position.x, horizon), Vector2(full.size.x, full.end.y - horizon)), col(cols, String(bg.get("floor", "g3"))))
	ci.draw_rect(Rect2(Vector2(full.position.x, horizon), Vector2(full.size.x, sq.size.y * 0.012)), col(cols, String(bg.get("edge", "g3"))))
	var dim := float(env.get("dim", 0.0)) * (0.6 if bool(sc.get("indoor", false)) else 1.0)
	if dim > 0.001:
		ci.draw_rect(full, Color(0.03, 0.04, 0.09, dim))


static func _bg(ci: CanvasItem, sc: Dictionary, env: Dictionary, cols: Dictionary) -> void:
	var bg: Dictionary = sc.get("bg", {})
	var fy := float(bg.get("fy", 0.6))
	var sky: Color = env.get("sky", Color("7fb0c8"))
	var open_sky := bool(bg.get("sky", false))
	ci.draw_rect(Rect2(0, 0, 1, fy), sky if open_sky else col(cols, String(bg.get("wall", "g2"))))
	ci.draw_rect(Rect2(0, fy, 1, 1.0 - fy), col(cols, String(bg.get("floor", "g3"))))
	ci.draw_rect(Rect2(0, fy, 1, 0.012), col(cols, String(bg.get("edge", "g3"))))
	var night := float(env.get("night", 0.0)) > 0.6
	if open_sky and night:
		_stars(ci, 0.0, 0.0, 1.0, fy)
	var win: Variant = bg.get("win")
	if win is Array:
		var w: Array = win
		var r := Rect2(float(w[0]), float(w[1]), float(w[2]), float(w[3]))
		ci.draw_rect(r.grow(0.012), col(cols, String(bg.get("frame", "g4"))))
		ci.draw_rect(r, sky)
		if night:
			_stars(ci, r.position.x, r.position.y, r.size.x, r.size.y)


static func _stars(ci: CanvasItem, x: float, y: float, w: float, h: float) -> void:
	for p: Vector2 in STARS:
		ci.draw_rect(Rect2(x + p.x * w, y + p.y * h * 1.6, 0.008, 0.008), Color(1, 1, 0.9, 0.8))


static func _group(ci: CanvasItem, g: Dictionary, base: Transform2D, cols: Dictionary, t: float, glow_k: float) -> void:
	if String(g.get("k", "")) == "texts":
		_texts(ci, g, base, cols, t)
		return
	var n := maxi(1, int(g.get("n", 1))) if String(g.get("k", "")) == "slide" else 1
	var shapes: Array = g.get("shapes", [])
	for i in n:
		var m := StageMotion.eval(g, t, i)
		var al := StageMotion.alpha * glow_k
		if al <= 0.01:
			continue
		if g.has("rope"):
			_rope_draw(ci, g, base, cols, al)
		for sh: Dictionary in shapes:
			_shape(ci, sh, base, m, cols, al)


## 줄이 달린 이동(갈고리): rope [x, y, 굵기, 색]에서 이동한 만큼 줄을 늘인다.
static func _rope_draw(ci: CanvasItem, g: Dictionary, base: Transform2D, cols: Dictionary, al: float) -> void:
	var rp: Array = g["rope"]
	var x := float(rp[0])
	var y := float(rp[1])
	var hw := float(rp[2]) * 0.5
	var y2 := y + StageMotion.offset.y + 0.045
	_rope[0] = Vector2(x - hw, y)
	_rope[1] = Vector2(x + hw, y)
	_rope[2] = Vector2(x + hw, y2)
	_rope[3] = Vector2(x - hw, y2)
	ci.draw_set_transform_matrix(base)
	var c := col(cols, String(rp[3]))
	ci.draw_colored_polygon(_rope, Color(c.r, c.g, c.b, c.a * al))


static func _shape(ci: CanvasItem, sh: Dictionary, base: Transform2D, gm: Transform2D, cols: Dictionary, al: float) -> void:
	var c := col(cols, String(sh.get("k", "wh")))
	c.a *= float(sh.get("op", 1.0)) * al
	if String(sh.get("t", "r")) == "x":
		_text(ci, sh, base, c)
		return
	var pv: PackedVector2Array = sh["_pv"]
	var rep := int(sh.get("rep", 1))
	var m := base * gm
	if rep <= 1:
		ci.draw_set_transform_matrix(m)
		ci.draw_colored_polygon(pv, c)
		return
	var step := StageMotion.vec(sh.get("step"))
	var pivot := StageMotion.vec(sh.get("pv"))
	var has_step := sh.has("step")
	for i in rep:
		var mi := m
		if has_step:
			mi = m * Transform2D(0.0, step * float(i))
		else:
			var ang := TAU * float(i) / float(rep)
			mi = m * Transform2D(ang, pivot - pivot.rotated(ang))
		ci.draw_set_transform_matrix(mi)
		ci.draw_colored_polygon(pv, c)


## 글(숫자 가격표 등)은 화면 픽셀로 그린다. 묶음 변환은 받지 않는다.
static func _text(ci: CanvasItem, sh: Dictionary, base: Transform2D, c: Color) -> void:
	var a: Array = sh["a"]
	_draw_str(ci, base, Vector2(float(a[0]), float(a[1])), float(a[2]), String(sh.get("s", "")), String(sh.get("ha", "l")), c)


static func _texts(ci: CanvasItem, g: Dictionary, base: Transform2D, cols: Dictionary, t: float) -> void:
	var list: Array = g.get("list", [])
	if list.is_empty():
		return
	var idx := int(floor(t / float(g.get("period", 1.5)))) % list.size()
	var at: Array = g["at"]
	_draw_str(ci, base, Vector2(float(at[0]), float(at[1])), float(at[2]), String(list[idx]), String(g.get("ha", "l")), col(cols, String(g.get("col", "wh"))))


static func _draw_str(ci: CanvasItem, base: Transform2D, pos: Vector2, size: float, txt: String, ha: String, c: Color) -> void:
	var font := UiKit.font()
	var fs := maxi(8, int(round(size * base.x.x)))
	var p := base * pos
	if ha == "c":
		p.x -= font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	ci.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
	ci.draw_set_transform_matrix(base)
