class_name StageMotion
## 무대 장면의 움직임 한 묶음(group)을 계산한다. 그리지는 않고, 묶음에 곱할 변환과 투명도만 돌려준다.
## 종류(k): rot 회전·흔들림, skew 기울기 흔들림, slide 이동 반복, pulse 늘었다 줄기, flip 뒤집힘, blink 깜박, flicker 형광등.
## 좌표는 무대 정사각형 0~1 단위(stage_paint가 단위 변환을 이미 걸어 둔다). 자료는 data/ui/scenes.json.

static var alpha := 1.0       ## eval() 뒤에 읽는다: 이 묶음을 그릴 투명도 곱
static var offset := Vector2.ZERO   ## slide일 때 이동량(줄 그리기용)


static func vec(v: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if v is Array and (v as Array).size() >= 2:
		var a: Array = v
		return Vector2(float(a[0]), float(a[1]))
	return fallback


## 묶음 g의 i번째 복사본을 시각 t(초)에 그릴 변환. alpha도 같이 정한다.
static func eval(g: Dictionary, t: float, i: int) -> Transform2D:
	alpha = float(g.get("op", 1.0))
	offset = Vector2.ZERO
	var ph := float(g.get("ph", 0.0))
	var pv := vec(g.get("pv"))
	var hz := float(g.get("hz", 0.5))
	match String(g.get("k", "")):
		"rot":
			var ang := deg_to_rad(float(g.get("base", 0.0)) + float(g.get("amp", 0.0)) * sin(TAU * hz * t + ph) + float(g.get("spin", 0.0)) * t)
			return Transform2D(ang, pv - pv.rotated(ang))
		"skew":
			var a := TAU * hz * t + ph
			var k := float(g.get("amp", 0.05)) * (sin(a) + 0.4 * sin(2.3 * a + 1.3))
			if String(g.get("axis", "x")) == "y":
				return Transform2D(Vector2(1, k), Vector2(0, 1), Vector2(0, -k * pv.x))
			return Transform2D(Vector2(1, 0), Vector2(k, 1), Vector2(-k * pv.y, 0))
		"pulse":
			var w := sin(TAU * hz * t + ph)
			return _scale(pv, 1.0 + float(g.get("ax", 0.0)) * w, 1.0 + float(g.get("ay", 0.0)) * w)
		"flip":
			return _scale(pv, _nonzero(cos(TAU * hz * t + ph)), 1.0)
		"blink":
			var u := fposmod(t / float(g.get("period", 1.0)) + ph, 1.0)
			alpha *= 1.0 if u < float(g.get("duty", 0.5)) else 0.0
		"flicker":
			var u := fposmod(t / float(g.get("period", 3.0)) + ph, 1.0)
			if (u > 0.70 and u < 0.735) or (u > 0.80 and u < 0.815):
				alpha *= float(g.get("lo", 0.2))
			elif u > 0.735 and u < 0.78:
				alpha *= 0.7
		"slide":
			return _slide(g, t, i, ph, pv)
		"hop":
			var u := fposmod(t / float(g.get("period", 2.0)) + ph, 1.0)
			var v := clampf(u / float(g.get("frac", 0.4)), 0.0, 1.0)
			var h := float(g.get("height", 0.1)) * 4.0 * v * (1.0 - v)
			return Transform2D(Vector2(1, 0), Vector2(0, _nonzero(cos(TAU * v))), Vector2(0, -h) + pv - Vector2(0, pv.y * _nonzero(cos(TAU * v))))
	return Transform2D.IDENTITY


static func _slide(g: Dictionary, t: float, i: int, ph: float, pv: Vector2) -> Transform2D:
	var n := maxi(1, int(g.get("n", 1)))
	var u := fposmod(t / float(g.get("period", 4.0)) + float(i) / float(n) + ph, 1.0)
	var pos := u
	if bool(g.get("pp", false)):
		pos = 1.0 - absf(2.0 * u - 1.0)
	elif bool(g.get("fade", false)):
		alpha *= clampf(minf(u, 1.0 - u) / 0.18, 0.0, 1.0)
	var off := vec(g.get("frm")).lerp(vec(g.get("to")), pos)
	off.x += float(g.get("wob", 0.0)) * sin(TAU * u * 2.0 + float(i) * 1.7)
	var sp := vec(g.get("spread"))
	off += sp * (float(i) - float(n - 1) * 0.5)
	offset = off
	var sc := lerpf(1.0, float(g.get("sc_to", 1.0)), pos)
	return Transform2D(Vector2(sc, 0), Vector2(0, sc), off + pv - pv * sc)


## 변환 크기가 0이면 다각형 분해가 실패하니 0 가까운 값은 피한다.
static func _nonzero(v: float) -> float:
	if absf(v) < 0.04:
		return 0.04 if v >= 0.0 else -0.04
	return v


static func _scale(pv: Vector2, sx: float, sy: float) -> Transform2D:
	return Transform2D(Vector2(sx, 0), Vector2(0, sy), pv - Vector2(pv.x * sx, pv.y * sy))
