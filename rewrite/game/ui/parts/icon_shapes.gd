class_name IconShapes
## 코드 도형 그림 모음. 단색만 쓰고 그라데이션·광택·입체 음영은 쓰지 않는다.
## 두 가지로 그린다(테마 style.icon):
##   line: 그림 색 선(48칸 기준 3.5 두께, 끝 둥글게)과 작은 채움 몇 군데(notes/design-mockup-proposals.md 3-4절)
##   fill: 그림 색 채움 + 진한 선(2D 웹툰풍 셀 채색)
## 좌표는 0~1 칸(정사각형) 기준이고 draw()가 실제 칸 크기로 늘린다. 모양은 여기만 고치면 된다.

const NAMES := ["cup", "box", "boxes", "monitor", "book", "anchor", "bowl", "moon", "flag", "bed", "bench", "house",
	"tree", "gate", "wave", "gear", "tower", "bolt", "heart", "smile", "bill", "coin", "clock", "pin", "phone", "shoe", "star"]

static var line_mode := true
static var _ci: CanvasItem
static var _o := Vector2.ZERO
static var _s := 1.0
static var _w := 2.0
static var _col := Color.WHITE   ## 선 색(line) 또는 채움 색(fill)
static var _ink := Color.BLACK


static func draw(ci: CanvasItem, kind: String, rect: Rect2, color: Color, ink: Color) -> void:
	_ci = ci
	_s = minf(rect.size.x, rect.size.y)
	_o = rect.position + (rect.size - Vector2(_s, _s)) / 2.0
	_w = maxf(2.0, _s * 3.5 / 48.0)
	_col = color
	_ink = ink
	match kind:
		"cup":
			_shape([P(.19, .35), P(.65, .35), P(.65, .7), P(.6, .8), P(.24, .8), P(.19, .7)])
			_arc(P(.67, .55), .1, -PI / 2.0, PI / 2.0)
			_line([P(.33, .27), P(.3, .2), P(.34, .12)])
			_line([P(.5, .27), P(.47, .2), P(.51, .12)])
		"box":
			_shape([P(.15, .29), P(.85, .29), P(.85, .83), P(.15, .83)])
			_line([P(.15, .42), P(.85, .42)])
			_line([P(.5, .29), P(.5, .52)])
		"boxes":
			_shape([P(.1, .56), P(.48, .56), P(.48, .86), P(.1, .86)])
			_shape([P(.52, .56), P(.9, .56), P(.9, .86), P(.52, .86)])
			_shape([P(.31, .26), P(.69, .26), P(.69, .56), P(.31, .56)])
		"monitor":
			_shape([P(.1, .18), P(.9, .18), P(.9, .66), P(.1, .66)])
			_line([P(.24, .34), P(.62, .34)])
			_line([P(.24, .48), P(.5, .48)])
			_line([P(.5, .66), P(.5, .8)])
			_line([P(.3, .84), P(.7, .84)])
		"book":
			_shape([P(.1, .2), P(.48, .26), P(.48, .84), P(.1, .78)])
			_shape([P(.9, .2), P(.52, .26), P(.52, .84), P(.9, .78)])
			_solid([P(.7, .18), P(.82, .18), P(.82, .38), P(.76, .33), P(.7, .38)])
		"anchor":
			_ring(P(.5, .17), .08)
			_line([P(.5, .25), P(.5, .86)])
			_line([P(.32, .38), P(.68, .38)])
			_arc(P(.5, .58), .3, 0.2, PI - 0.2)
		"bowl":
			var b: Array = [P(.1, .5), P(.9, .5)]
			for i in range(1, 8):
				b.append(_on(P(.5, .5), .4, i * PI / 8.0))
			_shape(b)
			_line([P(.32, .4), P(.29, .3), P(.33, .2)])
			_line([P(.5, .4), P(.47, .3), P(.51, .2)])
			_line([P(.68, .4), P(.65, .3), P(.69, .2)])
		"moon":
			var pts: Array = []
			# 바깥 원(.46,.52 r.34)에서 안쪽 원(.62,.40 r.28)을 뺀 초승달. 두 원이 만나는 각도에 맞춰 잇는다.
			for i in 15:
				pts.append(_on(P(.46, .52), .34, deg_to_rad(lerpf(18.5, 267.7, i / 14.0))))
			for i in range(1, 14):
				pts.append(_on(P(.62, .40), .28, deg_to_rad(lerpf(231.7, 54.6, i / 14.0))))
			_solid(pts)
			_dot(P(.78, .2), .035)
			_dot(P(.86, .4), .03)
		"flag":
			_line([P(.24, .12), P(.24, .88)])
			_line([P(.12, .88), P(.4, .88)])
			_solid([P(.24, .16), P(.84, .16), P(.7, .32), P(.84, .48), P(.24, .48)])
		"bed":
			_line([P(.12, .24), P(.12, .84)])
			_shape([P(.12, .52), P(.9, .52), P(.9, .72), P(.12, .72)])
			_line([P(.9, .72), P(.9, .84)])
			_solid([P(.18, .38), P(.42, .38), P(.42, .52), P(.18, .52)])
		"bench":
			_line([P(.1, .4), P(.9, .4)])
			_line([P(.1, .56), P(.9, .56)])
			_line([P(.22, .56), P(.22, .84)])
			_line([P(.78, .56), P(.78, .84)])
		"house":
			_shape([P(.14, .48), P(.5, .16), P(.86, .48), P(.8, .48), P(.8, .86), P(.2, .86), P(.2, .48)])
			_solid([P(.42, .62), P(.58, .62), P(.58, .86), P(.42, .86)])
		"tree":
			_line([P(.5, .56), P(.5, .9)])
			_ring(P(.5, .38), .26)
		"gate":
			_shape([P(.08, .18), P(.92, .18), P(.92, .3), P(.08, .3)])
			_line([P(.24, .3), P(.24, .88)])
			_line([P(.76, .3), P(.76, .88)])
		"wave":
			for k in 2:
				var wv: Array = []
				for i in 13:
					var x := i / 12.0
					wv.append(P(.08 + x * .84, .42 + k * .22 + sin(x * TAU * 1.5) * .07))
				_line(wv)
		"gear":
			var g: Array = []
			for i in 16:
				g.append(_on(P(.5, .5), .4 if (i / 2) % 2 == 0 else .3, i * TAU / 16.0))
			_shape(g)
			_ring(P(.5, .5), .11)
		"tower":
			_shape([P(.5, .26), P(.7, .88), P(.3, .88)])
			_arc(P(.5, .22), .16, PI * 1.15, PI * 1.85)
			_arc(P(.5, .22), .28, PI * 1.15, PI * 1.85)
		"bolt":
			_solid([Q(27, 4), Q(11, 27), Q(22, 27), Q(19, 44), Q(37, 19), Q(26, 19)])
		"heart":
			var h: Array = []
			for i in 24:
				var t := i * TAU / 24.0
				h.append(P(.5 + 16.0 * pow(sin(t), 3) / 40.0, .46 - (13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)) / 40.0))
			_solid(h)
		"smile":
			_ring(P(.5, .5), .38)
			_dot(P(.37, .42), .05)
			_dot(P(.63, .42), .05)
			_arc(P(.5, .52), .2, 0.35, PI - 0.35)
		"bill":
			_shape([Q(5, 13), Q(43, 13), Q(43, 36), Q(5, 36)])
			_ring(Q(24, 24.5), .1)
		"coin":
			_ring(P(.5, .5), .38)
			_line([P(.5, .32), P(.5, .68)])
		"clock":
			_ring(P(.5, .5), .38)
			_line([P(.5, .5), P(.5, .28)])
			_line([P(.5, .5), P(.66, .58)])
		"pin":
			var pn: Array = []
			for i in 13:
				pn.append(_on(P(.5, .4), .26, PI * 0.8 + i * PI * 1.4 / 12.0))
			pn.append(P(.5, .88))
			_shape(pn)
			_dot(P(.5, .4), .09)
		"phone":
			_shape([P(.3, .1), P(.7, .1), P(.7, .9), P(.3, .9)])
			_line([P(.44, .78), P(.56, .78)])
		"shoe":
			_shape([P(.12, .4), P(.42, .4), P(.52, .56), P(.88, .62), P(.88, .8), P(.12, .8)])
		"star":
			var st: Array = []
			for i in 10:
				st.append(_on(P(.5, .54), .4 if i % 2 == 0 else .17, -PI / 2.0 + i * PI / 5.0))
			_solid(st)
		_:
			_ring(P(.5, .5), .36)


## 인물 머리 글자 원. ring이면 바탕 없이 테두리 원 + text_col 글자(C1: 글자색), 아니면 채운 원 + 대비 큰 글자색.
static func badge(ci: CanvasItem, letter: String, rect: Rect2, color: Color, font: Font, ring: bool, text_col: Color = Color.WHITE) -> void:
	_ci = ci
	_s = minf(rect.size.x, rect.size.y)
	_o = rect.position + (rect.size - Vector2(_s, _s)) / 2.0
	_w = maxf(2.0, _s * 3.0 / 48.0)
	var fg := text_col
	if ring:
		ci.draw_arc(P(.5, .5), _s * .46, 0.0, TAU, 40, color, _w, true)
	else:
		ci.draw_circle(P(.5, .5), _s * .48, color)
		fg = best_text(color)
	var fs := int(_s * 0.46)
	ci.draw_string(font, Vector2(_o.x, _o.y + (_s - font.get_height(fs)) / 2.0 + font.get_ascent(fs)), letter, HORIZONTAL_ALIGNMENT_CENTER, _s, fs, fg)


## 채움 색 위에 올릴 글자색: 흰색과 거의 검정 중 대비가 큰 쪽.
static func best_text(bg: Color) -> Color:
	var dark := Color("111311")
	return Color.WHITE if Contrast.ratio(Color.WHITE, bg) >= Contrast.ratio(dark, bg) else dark


static func P(x: float, y: float) -> Vector2:
	return _o + Vector2(x, y) * _s


## 48칸 좌표(디자이너 문서 값 그대로).
static func Q(x: float, y: float) -> Vector2:
	return P(x / 48.0, y / 48.0)


static func _on(c: Vector2, r: float, a: float) -> Vector2:
	return c + Vector2(cos(a), sin(a)) * r * _s


## 주된 모양: line이면 닫힌 선만, fill이면 채움 + 진한 선.
static func _shape(pts: Array) -> void:
	var pk := PackedVector2Array(pts)
	if not line_mode:
		_ci.draw_colored_polygon(pk, _col)
	pk.append(pk[0])
	_ci.draw_polyline(pk, _col if line_mode else _ink, _w, true)


## 작은 채움(베개·책갈피·깃발·번개): 두 방식 모두 그림 색으로 채운다.
static func _solid(pts: Array) -> void:
	var pk := PackedVector2Array(pts)
	_ci.draw_colored_polygon(pk, _col)
	if not line_mode:
		pk.append(pk[0])
		_ci.draw_polyline(pk, _ink, _w, true)


static func _line(pts: Array) -> void:
	_ci.draw_polyline(PackedVector2Array(pts), _col if line_mode else _ink, _w, true)


static func _dot(c: Vector2, r: float) -> void:
	_ci.draw_circle(c, r * _s, _col if line_mode else _ink)


static func _ring(c: Vector2, r: float) -> void:
	if not line_mode:
		_ci.draw_circle(c, r * _s, _col)
	_ci.draw_arc(c, r * _s, 0.0, TAU, 32, _col if line_mode else _ink, _w, true)


static func _arc(c: Vector2, r: float, a0: float, a1: float) -> void:
	_ci.draw_arc(c, r * _s, a0, a1, 16, _col if line_mode else _ink, _w, true)
