class_name BondScene
extends Control
## 6편 연락처 장면(그림 파일 없이 코드 도형, C1 흑연과 호박 · 플랫, 그라데이션·이모지 없음).
##   평소: 긴 벤치에 나와 연락처 사람들(머리글자 원). 친구는 채운 원, 도장만 받은 사람은 테두리 원. 숨 쉬듯 살짝 들썩인다.
##   만남(안부): 그 사람이 튀어 오르고 첫 답장 말풍선, '친구' 도장.
##   코스(휴일): 국밥 = 식탁·그릇·김 / 독서 = 벤치·펼친 책(쪽이 넘어감) / 해변 = 하늘·물결·해 / 사진 산책 = 사진 틀·번쩍임.
##   둘(혼자면 나만)이 왼쪽에서 걸어 들어오고 시계가 출발→복귀로 돌고, '행복 +n'이 튀고 대사 말풍선이 뜬다. 첫 약속이면 '함께한 약속' 도장.
## 금색(ACCENT)은 보상(행복 오름·도장)에만, 경고색은 쓰지 않는다. 연출을 끄면 끝 그림만 보인다. 계산은 하지 않는다.

var mode := "home"          ## home 또는 코스 id
var figs: Array = []        ## [{letter, tone, solid, pid}] 첫째는 나
var line_box: PanelContainer
var line_label: Label
var _t := 0.0
var _enter := 1.0           ## 걸어 들어온 정도(0~1)
var _clock_txt := ""        ## 'HH:MM → HH:MM' 재생 글
var _pop := ""              ## 튀는 글(행복 +n)
var _pop_k := 0.0
var _stamp := ""
var _stamp_k := 0.0
var _meet := -1             ## 튀어 오르는 사람 칸
var _meet_k := 0.0
var _flash := 0.0


func _init(h: int = 360) -> void:
	custom_minimum_size = Vector2(0, h)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	line_box = PanelContainer.new()
	line_box.name = "BondBubble"
	line_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_box.add_theme_stylebox_override("panel", UiKit.box(UiKit.RAISED, UiKit.BORDER, 2, 14, 12))
	line_label = UiKit.label("", UiKit.FS_SMALL, UiKit.TEXT)
	line_label.name = "BondLine"
	line_box.add_child(line_label)
	line_box.visible = false
	add_child(line_box)


func _ready() -> void:
	set_process(Motion.moving())


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place_bubble()


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


## 나와 연락처 사람들로 평소 그림을 세운다.
func setup(s: GameState) -> void:
	mode = "home"
	figs = [_me(s)]
	for p: Dictionary in Bond.contacts(s):
		figs.append(_fig(str(p["id"]), Bond.is_friend(s, str(p["id"]))))
	queue_redraw()


func _me(s: GameState) -> Dictionary:
	return {"letter": FirstMonth.short_name(s).substr(0, 1), "tone": "home", "solid": true, "pid": ""}


func _fig(pid: String, solid: bool) -> Dictionary:
	var p := Bond.person(pid)
	return {"letter": str(p.get("short", "?")).substr(0, 1), "tone": str(p.get("tone", "people")), "solid": solid, "pid": pid}


func say(text: String) -> void:
	line_label.text = text
	line_box.visible = text != ""
	_place_bubble()


func _place_bubble() -> void:
	if line_box == null or size.x <= 0.0:
		return
	line_label.custom_minimum_size.x = maxf(0.0, size.x - 64.0)
	line_box.custom_minimum_size.x = size.x - 32.0
	line_box.reset_size()
	line_box.position = Vector2(16, 12)


## 만남: 그 사람이 튀어 오르고 첫 답장과 '친구' 도장.
func juice_meet(pid: String, reply: String) -> void:
	say(reply)
	_meet = -1
	for i in figs.size():
		if str(figs[i]["pid"]) == pid:
			_meet = i
	_stamp = Bond.stage_name("friend")
	if not Motion.moving() or not is_inside_tree():
		_meet_k = 1.0
		_stamp_k = 1.0
		queue_redraw()
		return
	var t := Motion.tween_for(self, "meet")
	t.tween_method(func(v: float) -> void: _meet_k = v, 0.0, 1.0, 0.6)
	t.tween_method(func(v: float) -> void: _stamp_k = v, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 코스 재생: 걸어 들어옴 → 시계 → 행복 튐·대사(첫 약속이면 도장).
func play_go(s: GameState, r: Dictionary, t0: int, t1: int) -> void:
	mode = str(r.get("course", "photo"))
	figs = [_me(s)]
	if str(r.get("with", "")) != "":
		figs.append(_fig(str(r["with"]), true))
	var rw: Dictionary = {}
	for x: Dictionary in r.get("rewards", []):
		if str(x.get("id", "")) == "bond":
			rw = x
	_pop = str(rw.get("pop", ""))
	_stamp = Bond.stage_name("promise") if bool(r.get("first_promise", false)) else ""
	var line := str(r.get("line", ""))
	if not Motion.moving() or not is_inside_tree():
		_enter = 1.0
		_clock_txt = "%s → %s" % [Fmt.hhmm(t0), Fmt.hhmm(t1)]
		_pop_k = 1.0
		_stamp_k = 1.0
		say(line)
		queue_redraw()
		return
	say("")
	_enter = 0.0
	_pop_k = 0.0
	_stamp_k = 0.0
	var t := Motion.tween_for(self, "go")
	t.tween_method(func(v: float) -> void: _enter = v, 0.0, 1.0, 0.55).set_ease(Tween.EASE_OUT)
	t.tween_method(func(v: float) -> void: _clock_txt = "%s → %s" % [Fmt.hhmm(t0), Fmt.hhmm(int(lerpf(t0, t1, v)))], 0.0, 1.0, 0.9)
	t.tween_callback(func() -> void:
		_flash = 1.0 if mode == "photo" else 0.0
		say(line))
	t.tween_method(func(v: float) -> void: _pop_k = v, 0.0, 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _stamp != "":
		t.tween_method(func(v: float) -> void: _stamp_k = v, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------- 그리기 ----------

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), UiKit.BG)
	var gy := h * 0.84
	match mode:
		"gukbap":
			_gukbap(w, h, gy)
		"reading":
			_bench(w, h, gy)
			_book(w, h)
		"beach":
			_beach(w, h, gy)
		"photo":
			_photo(w, h, gy)
		_:
			_bench(w, h, gy)
	draw_line(Vector2(0, gy), Vector2(w, gy), UiKit.BORDER, 3.0)
	_figures(w, h, gy)
	_texts(w, h)
	if _flash > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(UiKit.CARD, _flash * 0.8))
		_flash = maxf(0.0, _flash - 0.06)


func _figures(w: float, h: float, gy: float) -> void:
	var n := figs.size()
	var gap := minf(w * 0.18, w * 0.8 / maxf(1.0, n))
	var x0 := w * 0.5 - gap * (n - 1) / 2.0
	var r := clampf(h * 0.075, 16.0, 30.0)
	var f := UiKit.bold()
	var fs := int(r * 1.1)
	for i in n:
		var fg: Dictionary = figs[i]
		var x := x0 + gap * i - (1.0 - _enter) * w * 0.7
		var bob := sin(_t * 2.0 + i) * 2.0 if Motion.moving() else 0.0
		if i == _meet:
			bob -= sin(_meet_k * PI) * h * 0.12
		var tone := UiKit.tone(str(fg["tone"]))
		var top := gy - r * 4.2 + bob
		var body := Rect2(x - r * 0.9, top + r * 1.9, r * 1.8, gy - top - r * 1.9)
		var head := Vector2(x, top + r)
		if bool(fg["solid"]):
			draw_rect(body, tone)
			draw_circle(head, r, tone)
		else:
			draw_rect(body, UiKit.BORDER, false, 3.0)
			draw_circle(head, r, UiKit.BG)
			draw_arc(head, r, 0.0, TAU, 32, UiKit.BORDER, 3.0)
		var lt := str(fg["letter"])
		var tw := f.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(x - tw / 2.0, head.y + fs * 0.36), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.INK if bool(fg["solid"]) else UiKit.TEXT)


func _texts(w: float, h: float) -> void:
	var f := UiKit.bold()
	if _clock_txt != "" and mode != "home":
		var fs := UiKit.FS_SMALL
		var tw := f.get_string_size(_clock_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(w - tw - 20, h * 0.93 + fs * 0.2), _clock_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.SUB)
	if _pop != "" and _pop_k > 0.0:
		var fs2 := int(UiKit.FS_TITLE * (0.6 + 0.4 * _pop_k))
		var tw2 := f.get_string_size(_pop, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		draw_string(f, Vector2(w * 0.5 - tw2 / 2.0, h * 0.44), _pop, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, UiKit.ACCENT)
	if _stamp != "" and _stamp_k > 0.0:
		var fs3 := UiKit.FS_NUM
		var tw3 := f.get_string_size(_stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, fs3).x
		var c := Vector2(w * 0.78, h * 0.4)
		draw_set_transform(c, deg_to_rad(-10.0), Vector2.ONE * (2.0 - _stamp_k))
		draw_rect(Rect2(-tw3 / 2.0 - 14, -fs3 * 0.9, tw3 + 28, fs3 * 1.6), Color(UiKit.BG, 0.9 * _stamp_k))
		draw_rect(Rect2(-tw3 / 2.0 - 14, -fs3 * 0.9, tw3 + 28, fs3 * 1.6), Color(UiKit.ACCENT, _stamp_k), false, 3.0)
		draw_string(f, Vector2(-tw3 / 2.0, fs3 * 0.3), _stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, fs3, Color(UiKit.ACCENT, _stamp_k))
		draw_set_transform(Vector2.ZERO)


func _bench(w: float, h: float, gy: float) -> void:
	var seat := Rect2(w * 0.12, gy - h * 0.2, w * 0.76, h * 0.05)
	draw_rect(Rect2(w * 0.14, gy - h * 0.38, w * 0.72, h * 0.05), UiKit.tone("bench"))
	draw_rect(seat, UiKit.tone("bench"))
	for x: float in [0.18, 0.82]:
		draw_rect(Rect2(w * x - 4, gy - h * 0.2, 8, h * 0.2), UiKit.BORDER)


func _book(w: float, h: float) -> void:
	var c := Vector2(w * 0.5, h * 0.42)
	var bw := w * 0.12
	var bh := h * 0.14
	draw_rect(Rect2(c.x - bw, c.y - bh / 2.0, bw, bh), UiKit.CARD)
	draw_rect(Rect2(c.x, c.y - bh / 2.0, bw, bh), UiKit.CARD)
	draw_rect(Rect2(c.x - bw, c.y - bh / 2.0, bw * 2.0, bh), UiKit.BORDER, false, 2.0)
	var k := fposmod(_t * 0.5, 1.0) if Motion.moving() else 0.0
	var px := c.x + bw * cos(k * PI)
	draw_line(Vector2(c.x, c.y - bh / 2.0), Vector2(px, c.y - bh / 2.0 - sin(k * PI) * bh * 0.2), UiKit.tone("book"), 3.0)
	for i in 3:
		draw_line(Vector2(c.x + 10, c.y - bh * 0.25 + i * bh * 0.22), Vector2(c.x + bw - 10, c.y - bh * 0.25 + i * bh * 0.22), UiKit.LINE, 2.0)


func _gukbap(w: float, h: float, gy: float) -> void:
	var ty := gy - h * 0.3
	draw_rect(Rect2(w * 0.2, ty, w * 0.6, h * 0.04), UiKit.BORDER)
	draw_rect(Rect2(w * 0.24, ty, 8, gy - ty), UiKit.BORDER)
	draw_rect(Rect2(w * 0.76 - 8, ty, 8, gy - ty), UiKit.BORDER)
	var bc := Vector2(w * 0.5, ty)
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pts.append(Vector2(bc.x - cos(a) * w * 0.07, bc.y - h * 0.01 - sin(a) * h * 0.07))
	draw_colored_polygon(pts, UiKit.tone("kitchen"))
	for j in 3:   # 김: 위로 흔들리며 오르는 선
		var x := bc.x - w * 0.04 + j * w * 0.04
		var prev := Vector2(x, bc.y - h * 0.1)
		for k in range(1, 6):
			var y := bc.y - h * 0.1 - k * h * 0.03
			var nx := x + sin(_t * 3.0 + k + j) * 6.0 if Motion.moving() else x
			draw_line(prev, Vector2(nx, y), UiKit.LINE, 3.0)
			prev = Vector2(nx, y)


func _beach(w: float, h: float, gy: float) -> void:
	draw_rect(Rect2(0, 0, w, h * 0.5), UiKit.CARD)
	draw_circle(Vector2(w * 0.8, h * 0.2), h * 0.07, UiKit.tone("night"))
	draw_rect(Rect2(0, h * 0.5, w, gy - h * 0.5), UiKit.tone("dock"))
	for row in 3:
		var y := h * 0.56 + row * h * 0.08
		var pts := PackedVector2Array()
		for i in 25:
			var x := w * i / 24.0
			pts.append(Vector2(x, y + sin(x * 0.03 + (_t * 2.0 if Motion.moving() else 0.0) + row) * 5.0))
		draw_polyline(pts, UiKit.CARD, 3.0)


func _photo(w: float, h: float, gy: float) -> void:
	_bench(w, h, gy)
	var r := Rect2(w * 0.1, h * 0.06, w * 0.8, gy - h * 0.1)
	var l := minf(r.size.x, r.size.y) * 0.12
	for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var dx := l if c.x < w * 0.5 else -l
		var dy := l if c.y < h * 0.5 else -l
		draw_line(c, c + Vector2(dx, 0), UiKit.INK, 4.0)
		draw_line(c, c + Vector2(0, dy), UiKit.INK, 4.0)
