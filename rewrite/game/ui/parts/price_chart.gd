class_name PriceChart
extends Control
## 4편 모스증권의 작은 시세 그래프(코드 도형, 그림 파일 없음). 최근 값들을 선으로 잇고 지금 값에 점을 찍는다.
## 값이 바뀌면(set_values) 마지막 선이 새 점까지 자라고, 점에서 고리가 한 번 퍼진다(오름은 rise, 내림은 fall 색).
## 처음 값(목록 맨 앞)은 점선, 산 값(평균 단가)이 있으면 가는 실선으로 보인다(테스트 4편 6).
## 세로 폭은 적어도 지금 값의 min_span만큼 잡아 몇 원 움직임이 큰 파도처럼 보이지 않게 한다. Market 결과만 그린다.

var values: PackedInt64Array = PackedInt64Array()
var avg_cost := 0.0   ## 0보다 크면 평균 단가 선
var min_span := 0.0   ## 세로 폭 하한(지금 값에 대한 비율)
var _grow := 1.0      ## 마지막 선이 자란 정도(0~1)
var _ring := 1.0      ## 점 고리가 퍼진 정도(0~1, 1이면 없음)
var _dir := 0         ## 마지막 변화 방향(+1, -1, 0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 220)
	set_process(false)


## 새 값 목록. animate면 마지막 한 칸을 자라게 하고 고리를 퍼뜨린다.
func set_values(v: PackedInt64Array, animate: bool) -> void:
	values = v
	_dir = 0
	if v.size() >= 2:
		_dir = signi(v[v.size() - 1] - v[v.size() - 2])
	if animate and Motion.moving():
		_grow = 0.0
		_ring = 0.0
		set_process(true)
	else:
		_grow = 1.0
		_ring = 1.0
	queue_redraw()


## 사고팔 때 점을 한 번 퍼뜨린다(값은 그대로).
func pulse() -> void:
	if not Motion.moving():
		return
	_ring = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_grow = minf(1.0, _grow + delta / 0.45)
	_ring = minf(1.0, _ring + delta / 0.8)
	queue_redraw()
	if _grow >= 1.0 and _ring >= 1.0:
		set_process(false)


func dir_color(d: int) -> Color:
	if d > 0:
		return UiKit.tone("rise")
	if d < 0:
		return UiKit.tone("fall")
	return UiKit.SUB


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, UiKit.CARD)
	if values.size() < 2:
		return
	var lo := values[0]
	var hi := values[0]
	for x: int in values:
		lo = mini(lo, x)
		hi = maxi(hi, x)
	if avg_cost > 0.0:
		lo = mini(lo, int(floor(avg_cost)))
		hi = maxi(hi, int(ceil(avg_cost)))
	var need := float(values[values.size() - 1]) * min_span
	if float(hi - lo) < need:   # 가운데를 지키며 폭을 넓힌다
		var mid := (hi + lo) / 2.0
		lo = int(floor(mid - need / 2.0))
		hi = int(ceil(mid + need / 2.0))
	var span := maxf(1.0, float(hi - lo))
	var pad := Vector2(18, 22)
	var w := size.x - pad.x * 2 - 14
	var h := size.y - pad.y * 2
	var pt := func(i: int, v: float) -> Vector2:
		return Vector2(pad.x + w * i / float(values.size() - 1), pad.y + h * (1.0 - (v - lo) / span))
	# 바닥 눈금 세 줄(위·가운데·아래)
	for k in 3:
		var y := pad.y + h * k / 2.0
		draw_line(Vector2(pad.x, y), Vector2(pad.x + w, y), UiKit.LINE, 2.0)
	var fy: float = (pt.call(0, float(values[0])) as Vector2).y
	var x := pad.x
	while x < pad.x + w:   # 점선: 처음 값
		draw_line(Vector2(x, fy), Vector2(minf(x + 10, pad.x + w), fy), UiKit.SUB, 2.0)
		x += 18
	if avg_cost > 0.0:   # 가는 실선: 내 평균 단가
		var ay: float = (pt.call(0, avg_cost) as Vector2).y
		draw_line(Vector2(pad.x, ay), Vector2(pad.x + w, ay), UiKit.SUB.darkened(0.2), 1.5)
	var line := PackedVector2Array()
	for i in values.size() - 1:
		line.append(pt.call(i, float(values[i])))
	var last_a: Vector2 = pt.call(values.size() - 2, float(values[values.size() - 2]))
	var last_b: Vector2 = pt.call(values.size() - 1, float(values[values.size() - 1]))
	var tip := last_a.lerp(last_b, _ease(_grow))
	if line.size() >= 2:
		draw_polyline(line, UiKit.TEXT.darkened(0.15), 3.0, true)
	var c := dir_color(_dir)
	draw_line(last_a, tip, c, 4.0, true)
	if _ring < 1.0:
		var rr := 8.0 + 26.0 * _ease(_ring)
		draw_arc(tip, rr, 0.0, TAU, 32, Color(c, 1.0 - _ring), 3.0, true)
	draw_circle(tip, 8.0, c)
	draw_circle(tip, 3.5, UiKit.CARD)


static func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)
