class_name ShopScene
extends Control
## 5편 가게 장면(그림 파일 없이 코드 도형, C1 흑연과 호박 · 플랫). SCREEN_PLAN 장면표 5:
##   토스트 노점 = 철판·뒤집개·식빵(빵이 뒤집힌다) · 동네 카페 = 원두통·저울·드리퍼(커피가 떨어진다) · 작은 빵집 = 오븐·빵틀·집게(반죽이 부푼다)
## 작은 움직임은 연출이 켜져 있을 때만 돈다(동작 줄이기면 멈춘 그림). 주스: 개업(간판이 내려와 선다), 매출(통장 쪽으로 튀는 금액),
## 손해(장면이 짧게 흔들림), 휴업(셔터가 내려오고 '! 휴업'). 금색은 보상(번 돈)에만, 경고색은 '!'와 함께만.

var shop_id := ""
var off := false          ## 휴업 중이면 셔터를 내린다
var empty := false        ## 아직 안 연 후보 그림(간판 글자를 흐리게)
var _t := 0.0
var _sign := 0.0          ## 간판 내려옴(0 = 제자리, 1 = 위로 숨음)
var _shake := 0.0
var _shutter := 0.0       ## 셔터 내려온 정도(0~1)


func _init(id: String, h: int = 300) -> void:
	shop_id = id
	custom_minimum_size = Vector2(0, h)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void:
	_shutter = 1.0 if off else 0.0
	set_process(Motion.moving())


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func set_off(v: bool) -> void:
	off = v
	_shutter = 1.0 if v else 0.0
	queue_redraw()


## 개업: 간판이 위에서 내려와 선다.
func juice_open() -> void:
	if not Motion.moving() or not is_inside_tree():
		return
	var t := Motion.tween_for(self, "sign")
	_sign = 1.0
	t.tween_method(_set_sign, 1.0, 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## 손해: 장면 안 그림만 좌우로 짧게 흔든다(컨테이너 자리는 그대로).
func juice_loss() -> void:
	if not Motion.moving() or not is_inside_tree():
		return
	var t := Motion.tween_for(self, "shake")
	t.tween_method(_set_shake, 0.0, 1.0, 0.4)


## 휴업: 셔터가 내려온다.
func juice_off() -> void:
	off = true
	if not Motion.moving() or not is_inside_tree():
		_shutter = 1.0
		queue_redraw()
		return
	var t := Motion.tween_for(self, "shutter")
	t.tween_method(_set_shutter, 0.0, 1.0, 0.45).set_ease(Tween.EASE_OUT)


## 입금으로 휴업이 풀림: 셔터가 올라간다(다음 마감에 다시 연다).
func juice_reopen() -> void:
	off = false
	if not Motion.moving() or not is_inside_tree():
		_shutter = 0.0
		queue_redraw()
		return
	var t := Motion.tween_for(self, "shutter")
	t.tween_method(_set_shutter, 1.0, 0.0, 0.45).set_ease(Tween.EASE_OUT)


func _set_sign(v: float) -> void:
	_sign = v
	queue_redraw()


func _set_shake(v: float) -> void:
	_shake = sin(v * TAU * 3.0) * 10.0 * (1.0 - v)
	queue_redraw()


func _set_shutter(v: float) -> void:
	_shutter = v
	queue_redraw()


func _tone() -> Color:
	var d := Shop.shop(shop_id)
	return UiKit.tone(str(d.get("tone", "home")))


func _draw() -> void:
	var w := size.x
	var h := size.y
	var ox := _shake
	var tone := _tone()
	var wall := UiKit.CARD
	var counter := UiKit.RAISED
	var ink := UiKit.BORDER
	draw_rect(Rect2(0, 0, w, h), UiKit.BG)
	draw_rect(Rect2(ox + w * 0.06, h * 0.14, w * 0.88, h * 0.86), wall)
	# 차양: 단색 줄무늬
	var n := 9
	var aw := w * 0.92 / n
	for i in n:
		draw_rect(Rect2(ox + w * 0.04 + i * aw, h * 0.1, aw, h * 0.12), tone if i % 2 == 0 else UiKit.LINE)
	# 간판(가게 이름)
	var sy := h * 0.24 - _sign * h * 0.4
	var sr := Rect2(ox + w * 0.25, sy, w * 0.5, h * 0.15)
	draw_rect(sr, UiKit.BG)
	draw_rect(sr, tone, false, 3.0)
	var d := Shop.shop(shop_id)
	var f := UiKit.bold()
	var fs := int(clampf(h * 0.08, 18, 30))
	var name := str(d.get("short", ""))
	var tw := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(sr.get_center().x - tw / 2.0, sr.get_center().y + fs * 0.35), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.SUB if empty else UiKit.TEXT)
	# 판매대
	var cy := h * 0.68
	draw_rect(Rect2(ox + w * 0.06, cy, w * 0.88, h * 0.32), counter)
	draw_line(Vector2(ox + w * 0.06, cy), Vector2(ox + w * 0.94, cy), ink, 3.0)
	match shop_id:
		"toast":
			_toast(ox, w, h, cy, tone)
		"cafe":
			_cafe(ox, w, h, cy, tone)
		"bakery":
			_bakery(ox, w, h, cy, tone)
	if _shutter > 0.0:
		_draw_shutter(ox, w, h)


func _toast(ox: float, w: float, h: float, cy: float, tone: Color) -> void:
	var ink := UiKit.BORDER
	var plate := Rect2(ox + w * 0.3, cy - h * 0.05, w * 0.4, h * 0.05)   # 철판
	draw_rect(plate, ink)
	# 식빵 더미
	for i in 3:
		draw_rect(Rect2(ox + w * 0.12, cy - h * (0.07 + i * 0.05), w * 0.12, h * 0.045), tone.darkened(0.1 * i))
	# 뒤집히는 빵(세로로 접혔다 펴짐)
	var k := absf(cos(_t * 2.2)) if Motion.moving() else 1.0
	var bh := h * 0.12 * maxf(0.08, k)
	var back := cos(_t * 2.2) < 0.0 and Motion.moving()
	draw_rect(Rect2(ox + w * 0.43, cy - h * 0.05 - h * 0.06 - bh / 2.0, w * 0.14, bh), tone.darkened(0.25) if back else tone)
	# 뒤집개
	draw_line(Vector2(ox + w * 0.74, cy - h * 0.02), Vector2(ox + w * 0.86, cy - h * 0.22), ink, 5.0)
	draw_rect(Rect2(ox + w * 0.7, cy - h * 0.05, w * 0.07, h * 0.03), ink)


func _cafe(ox: float, w: float, h: float, cy: float, tone: Color) -> void:
	var ink := UiKit.BORDER
	# 원두통
	draw_rect(Rect2(ox + w * 0.12, cy - h * 0.2, w * 0.1, h * 0.2), tone.darkened(0.2))
	draw_rect(Rect2(ox + w * 0.11, cy - h * 0.23, w * 0.12, h * 0.035), ink)
	# 저울
	draw_rect(Rect2(ox + w * 0.72, cy - h * 0.06, w * 0.16, h * 0.06), ink)
	draw_rect(Rect2(ox + w * 0.74, cy - h * 0.09, w * 0.12, h * 0.025), UiKit.SUB)
	# 드리퍼와 잔
	var cx := ox + w * 0.5
	var top := cy - h * 0.32
	draw_colored_polygon(PackedVector2Array([Vector2(cx - w * 0.08, top), Vector2(cx + w * 0.08, top), Vector2(cx + w * 0.025, top + h * 0.1), Vector2(cx - w * 0.025, top + h * 0.1)]), tone)
	draw_rect(Rect2(cx - w * 0.06, cy - h * 0.12, w * 0.12, h * 0.12), UiKit.LINE)
	draw_rect(Rect2(cx - w * 0.06, cy - h * 0.12, w * 0.12, h * 0.12), ink, false, 2.0)
	# 떨어지는 커피 한 방울
	var ph := fposmod(_t * 0.9, 1.0) if Motion.moving() else 0.5
	var y := lerpf(top + h * 0.11, cy - h * 0.13, ph)
	draw_circle(Vector2(cx, y), maxf(3.0, h * 0.015), tone.darkened(0.45))


func _bakery(ox: float, w: float, h: float, cy: float, tone: Color) -> void:
	var ink := UiKit.BORDER
	# 오븐
	var ov := Rect2(ox + w * 0.1, cy - h * 0.3, w * 0.26, h * 0.3)
	draw_rect(ov, ink)
	draw_rect(Rect2(ov.position + Vector2(w * 0.03, h * 0.05), Vector2(w * 0.2, h * 0.14)), tone.darkened(0.35))
	# 빵틀과 부푸는 반죽
	var k := (0.5 + 0.5 * sin(_t * 1.3)) if Motion.moving() else 1.0
	var tin := Rect2(ox + w * 0.46, cy - h * 0.08, w * 0.22, h * 0.08)
	var dh := h * (0.03 + 0.07 * k)
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pts.append(Vector2(tin.get_center().x - cos(a) * tin.size.x * 0.48, tin.position.y - sin(a) * dh))
	draw_colored_polygon(pts, tone)
	draw_rect(tin, UiKit.SUB)
	# 집게
	draw_line(Vector2(ox + w * 0.78, cy - h * 0.02), Vector2(ox + w * 0.86, cy - h * 0.2), ink, 4.0)
	draw_line(Vector2(ox + w * 0.82, cy - h * 0.02), Vector2(ox + w * 0.86, cy - h * 0.2), ink, 4.0)


func _draw_shutter(ox: float, w: float, h: float) -> void:
	var top := h * 0.22
	var full := h - top
	var sh := full * _shutter
	draw_rect(Rect2(ox + w * 0.06, top, w * 0.88, sh), UiKit.LINE)
	var y := top + 14.0
	while y < top + sh:
		draw_line(Vector2(ox + w * 0.06, y), Vector2(ox + w * 0.94, y), UiKit.BORDER, 2.0)
		y += 18.0
	if _shutter >= 0.99:
		var f := UiKit.bold()
		var fs := int(clampf(h * 0.1, 20, 34))
		var txt := "! 휴업"
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var r := Rect2(w / 2.0 - tw / 2.0 - 16, top + full * 0.45 - fs, tw + 32, fs * 1.5)
		draw_rect(r, UiKit.BG)
		draw_string(f, Vector2(w / 2.0 - tw / 2.0, top + full * 0.45 + fs * 0.1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.WARN)
