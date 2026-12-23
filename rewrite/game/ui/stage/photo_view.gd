class_name PhotoView
extends Control
## 7편 앨범 사진 한 장(그림 파일 없이 코드 도형, C1 흑연과 호박 · 플랫, 그라데이션·이모지 없음).
##   흰 테두리 사진(위에 종이테이프) 안에 장면 하나와 당시 사람(머리글자 원):
##   저녁 = 식탁·뚝배기·김 / 입주 = 문·열쇠·지붕선 / 납부 = 벽 달력에 동그라미 / 마지막 = 지평선·해·삼각대 카메라.
##   빈칸은 점선 틀과 물음표만(조건 글은 바깥 Label).
## 연출: develop(0~1) 어둠에서 장면이 드러남, flash(0~1) 셔터 번쩍임, circle(0~1) 달력 동그라미가 그려짐.
## 금색(ACCENT)은 달력 동그라미·열쇠·해 같은 보상 표시에만 쓴다. 계산은 하지 않는다.

var photo: Dictionary = {}   ## Album 사진 한 장. 비면 빈칸
var develop := 1.0
var flash := 0.0
var circle := 1.0
var _t := 0.0


func _init(p: Dictionary = {}, px: float = 320.0) -> void:
	photo = p
	custom_minimum_size = Vector2(px, px * 1.08)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(Motion.moving() and str(photo.get("id", "")) in ["dinner", "last"])


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


## 찍히는 순간: 번쩍 → 어둠에서 드러남(달력은 동그라미가 그려짐). 연출을 끄면 끝 그림.
func juice_snap(delay: float = 0.0) -> void:
	if not Motion.moving() or not is_inside_tree():
		develop = 1.0
		flash = 0.0
		circle = 1.0
		queue_redraw()
		return
	develop = 0.0
	circle = 0.0
	flash = 0.0
	var t := Motion.tween_for(self, "snap")
	if delay > 0.0:
		t.tween_interval(delay)
	t.tween_method(_put.bind("flash"), 0.0, 1.0, 0.06)
	t.tween_method(_put.bind("flash"), 1.0, 0.0, 0.35)
	t.tween_method(_put.bind("develop"), 0.0, 1.0, 1.1).set_ease(Tween.EASE_OUT)
	t.tween_method(_put.bind("circle"), 0.0, 1.0, 0.5)


func _put(v: float, key: String) -> void:
	set(key, v)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var pad := w * 0.06
	var pic := Rect2(pad, pad * 1.4, w - pad * 2.0, h - pad * 1.4 - pad * 2.6)
	if photo.is_empty():
		_dashed(Rect2(2, 2, w - 4, h - 4))
		var f := UiKit.bold()
		var fs := int(w * 0.2)
		var tw := f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(w / 2.0 - tw / 2.0, h / 2.0 + fs * 0.35), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.SUB)
		return
	draw_rect(Rect2(0, 0, w, h), UiKit.CARD)
	draw_rect(Rect2(0, 0, w, h), UiKit.BORDER, false, 2.0)
	draw_rect(pic, UiKit.BG)
	var gy := pic.position.y + pic.size.y * 0.82
	match str(photo.get("id", "")):
		"dinner":
			_dinner(pic, gy)
		"home":
			_home(pic, gy)
		"calendar":
			_calendar(pic, gy)
		_:
			_last(pic, gy)
	draw_line(Vector2(pic.position.x, gy), Vector2(pic.end.x, gy), UiKit.BORDER, 3.0)
	_people(pic, gy)
	if develop < 1.0:
		draw_rect(pic, Color(UiKit.INK, 0.92 * (1.0 - develop)))
	draw_rect(Rect2(w * 0.36, -4, w * 0.28, pad * 1.1), Color(UiKit.LINE, 0.9))   # 종이테이프
	if flash > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(UiKit.TEXT, flash * 0.9))


func _dashed(r: Rect2) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := int(a.distance_to(b) / 18.0)
		for k in n:
			if k % 2 == 0:
				draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), UiKit.BORDER, 3.0)


## 사진 속 사람: 이름의 둘째 글자(나)부터 채운 원과 몸.
func _people(pic: Rect2, gy: float) -> void:
	var who: Array = photo.get("who", [])
	var n := maxi(1, who.size())
	var r := clampf(pic.size.y * 0.075, 10.0, 34.0)
	var gap := r * 3.0
	var cx := pic.position.x + pic.size.x * (0.5 if str(photo.get("id", "")) != "home" else 0.68)
	var x0 := cx - gap * (n - 1) / 2.0
	var f := UiKit.bold()
	var fs := int(r * 1.1)
	for i in who.size():
		var nm := str(who[i])
		var lt := nm.substr(1, 1) if nm.length() >= 3 else nm.substr(0, 1)
		var tone := UiKit.tone("home") if i == 0 else UiKit.tone("people")
		var bob := sin(_t * 2.0 + i) * 1.5 if Motion.moving() else 0.0
		var top := gy - r * 4.0 + bob
		draw_rect(Rect2(x0 + gap * i - r * 0.85, top + r * 1.9, r * 1.7, gy - top - r * 1.9), tone)
		draw_circle(Vector2(x0 + gap * i, top + r), r, tone)
		var tw := f.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(x0 + gap * i - tw / 2.0, top + r + fs * 0.36), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.INK)


func _dinner(pic: Rect2, gy: float) -> void:
	var w := pic.size.x
	var x := pic.position.x
	var ty := gy - pic.size.y * 0.2
	draw_rect(Rect2(x + w * 0.08, ty, w * 0.84, pic.size.y * 0.035), UiKit.BORDER)
	var bc := Vector2(x + w * 0.2, ty)
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pts.append(Vector2(bc.x - cos(a) * w * 0.09, bc.y - sin(a) * w * 0.07))
	draw_colored_polygon(pts, UiKit.tone("kitchen"))
	for j in 2:
		var sx := bc.x - w * 0.03 + j * w * 0.06
		var prev := Vector2(sx, bc.y - w * 0.09)
		for k in range(1, 5):
			var nx := sx + (sin(_t * 3.0 + k + j) * 4.0 if Motion.moving() else 0.0)
			var p := Vector2(nx, bc.y - w * 0.09 - k * pic.size.y * 0.035)
			draw_line(prev, p, UiKit.LINE, 2.0)
			prev = p
	draw_rect(Rect2(x + w * 0.78, ty - w * 0.06, w * 0.08, w * 0.06), UiKit.tone("money"))   # 계산서(내 돈)


func _home(pic: Rect2, gy: float) -> void:
	var w := pic.size.x
	var x := pic.position.x
	var dw := w * 0.26
	var dh := pic.size.y * 0.5
	var door := Rect2(x + w * 0.14, gy - dh, dw, dh)
	draw_line(Vector2(door.position.x - w * 0.06, door.position.y - 6), Vector2(door.get_center().x, door.position.y - pic.size.y * 0.16), UiKit.BORDER, 3.0)
	draw_line(Vector2(door.end.x + w * 0.06, door.position.y - 6), Vector2(door.get_center().x, door.position.y - pic.size.y * 0.16), UiKit.BORDER, 3.0)
	draw_rect(door, UiKit.tone("lodging"))
	draw_rect(door, UiKit.BORDER, false, 2.0)
	draw_circle(Vector2(door.end.x - dw * 0.18, door.get_center().y), 4.0, UiKit.INK)
	var kc := Vector2(x + w * 0.5, gy - pic.size.y * 0.5)   # 열쇠
	draw_arc(kc, w * 0.035, 0.0, TAU, 20, UiKit.ACCENT, 4.0)
	draw_line(kc + Vector2(w * 0.035, 0), kc + Vector2(w * 0.13, 0), UiKit.ACCENT, 4.0)
	draw_line(kc + Vector2(w * 0.1, 0), kc + Vector2(w * 0.1, w * 0.03), UiKit.ACCENT, 4.0)


func _calendar(pic: Rect2, _gy: float) -> void:
	var w := pic.size.x
	var cal := Rect2(pic.position.x + w * 0.22, pic.position.y + pic.size.y * 0.08, w * 0.56, pic.size.y * 0.42)
	draw_rect(cal, UiKit.CARD)
	draw_rect(cal, UiKit.BORDER, false, 2.0)
	draw_rect(Rect2(cal.position, Vector2(cal.size.x, cal.size.y * 0.16)), UiKit.tone("money"))
	var cw := cal.size.x / 7.0
	var ch := cal.size.y * 0.84 / 5.0
	for r in 5:
		for c in 7:
			var p := Vector2(cal.position.x + cw * (c + 0.5), cal.position.y + cal.size.y * 0.16 + ch * (r + 0.5))
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), UiKit.LINE)
	var hit := Vector2(cal.position.x + cw * 4.5, cal.position.y + cal.size.y * 0.16 + ch * 2.5)
	if circle > 0.0:
		draw_arc(hit, cw * 0.75, -PI * 0.5, -PI * 0.5 + TAU * circle, 28, UiKit.ACCENT, 4.0)


func _last(pic: Rect2, gy: float) -> void:
	var w := pic.size.x
	var x := pic.position.x
	draw_circle(Vector2(x + w * 0.78, pic.position.y + pic.size.y * 0.24), pic.size.y * 0.09, UiKit.tone("night"))
	var cam := Vector2(x + w * 0.1, gy - pic.size.y * 0.3)   # 삼각대 카메라(타이머)
	draw_line(cam + Vector2(w * 0.04, w * 0.04), Vector2(cam.x - w * 0.02, gy), UiKit.BORDER, 3.0)
	draw_line(cam + Vector2(w * 0.04, w * 0.04), Vector2(cam.x + w * 0.1, gy), UiKit.BORDER, 3.0)
	draw_rect(Rect2(cam, Vector2(w * 0.09, w * 0.06)), UiKit.BORDER)
	var blink := 1.0 if not Motion.moving() else (0.4 + 0.6 * absf(sin(_t * 4.0)))
	draw_circle(cam + Vector2(w * 0.075, w * 0.012), 4.0, Color(UiKit.tone("rise"), blink))
