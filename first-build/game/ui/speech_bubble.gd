class_name SpeechBubble
extends Control
## 서 있는 주민의 말풍선(2026-12-16 밤 화면 예시 스타일): 크림 바탕, 진한 갈색 테, 그림자 없음.
## 안쪽 위에 이름(흐린 갈색) + 꼬리표 알약(주황 테, 예: "이해관계 있음" — 주민 말의 속사정 표시, 데이터 키 bubble_tag/mark),
## 그 아래 굵은 대사 3줄까지(얼굴 옆으로 비킬 때 좁아짐). 꼬리(style.json bubble_tail이 1이면)는 짧게 입 쪽을 가리킨다.
## 자리: 머리 위가 비면 머리 위, 아니면 얼굴 옆 넓은 쪽, 그래도 모자라면 허용 칸 왼쪽 위. 허용 칸(area) 밖으로 나가지 않는다.

const MAX_LINES := 3

var _panel: PanelContainer
var _name: Label
var _tag: PanelContainer
var _tag_l: Label
var _text: Label
var _tail_to := Vector2.ZERO
var _tail_from := Vector2.ZERO
var _tail_side := "bottom"
var shown_at := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiStyle.edge_box("bubble_bg", UiStyle.num("radius_card"))
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	_name = UiStyle.label("", "tag", "ink_muted", true)
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_name)
	_tag = PanelContainer.new()
	var tb := UiStyle.box(UiStyle.color("orange_soft"), UiStyle.color("orange"), 999, 2, 2)
	tb.content_margin_left = 12
	tb.content_margin_right = 12
	_tag.add_theme_stylebox_override("panel", tb)
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_tag)
	_tag_l = UiStyle.label("", "tag", "orange", true)
	_tag_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tag.add_child(_tag_l)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_OFF   # 줄은 wrap_even이 띄어쓰기에서 끊는다(자동 줄바꿈은 처음 그릴 때 폭 0으로 재서 세로로 길어짐)
	_text.add_theme_font_size_override("font_size", UiStyle.fsize("line"))
	_text.add_theme_font_override("font", UiStyle.bold())
	_text.add_theme_color_override("font_color", UiStyle.color("bubble_text"))
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.max_lines_visible = MAX_LINES
	col.add_child(_text)


## 풍선 하나를 보인다. face: 가리면 안 되는 얼굴 칸, head_top: 머리 꼭대기 y, mouth: 입 자리, area: 풍선이 들어갈 수 있는 칸(이 화면 좌표).
func show_line(who_name: String, tag: String, text: String, face: Rect2, head_top: float, mouth: Vector2, area: Rect2) -> void:
	_name.text = who_name
	_name.visible = who_name != ""
	_tag.visible = tag != ""
	_tag_l.text = tag
	var max_w := minf(area.size.x, maxf(float(UiStyle.num("bubble_min_w")), size.x * float(UiStyle.num("bubble_w_pct")) / 100.0))
	var bs := _fit(text, max_w)
	var gap := 22.0
	var x := clampf(mouth.x - bs.x * 0.5, area.position.x, area.end.x - bs.x)
	var y := head_top - gap - bs.y
	_tail_side = "bottom"
	if y < area.position.y:   # 머리 위 자리가 모자람: 얼굴 옆(넓은 쪽 폭에 맞춰 다시 줄을 끊음), 그래도 안 되면 칸 왼쪽 위
		var left_w := face.position.x - 14.0 - area.position.x
		var right_w := area.end.x - face.end.x - 14.0
		var side_w := maxf(left_w, right_w)
		if side_w >= 240.0:
			bs = _fit(text, minf(max_w, side_w))
			y = clampf(face.position.y - bs.y * 0.35, area.position.y, area.end.y - bs.y)
			if left_w >= right_w:
				x = face.position.x - 14.0 - bs.x
				_tail_side = "right"
			else:
				x = face.end.x + 14.0
				_tail_side = "left"
		else:
			x = area.position.x
			y = area.position.y
			_tail_side = "right" if face.position.x > x + bs.x * 0.5 else "bottom"
	var pos := Vector2(x, y)
	_panel.position = pos
	match _tail_side:
		"bottom":
			_tail_from = Vector2(clampf(mouth.x, pos.x + 36, pos.x + bs.x - 36), pos.y + bs.y - 2)
		"right":
			_tail_from = Vector2(pos.x + bs.x - 2, clampf(mouth.y, pos.y + 26, pos.y + bs.y - 26))
		"left":
			_tail_from = Vector2(pos.x + 2, clampf(mouth.y, pos.y + 26, pos.y + bs.y - 26))
	var to_mouth := mouth - _tail_from
	_tail_to = _tail_from + (to_mouth.normalized() * minf(26.0, to_mouth.length()) if to_mouth.length() > 1.0 else Vector2(0, 26))
	visible = true
	shown_at = Time.get_ticks_msec()
	queue_redraw()
	Juice.fade_in(self, 0.1)


## 폭 w 안에서 글을 띄어쓰기로 끊고 풍선 크기를 정한다.
func _fit(text: String, w: float) -> Vector2:
	_text.text = UiStyle.wrap_even(text, UiStyle.bold(), UiStyle.fsize("line"), w - 44.0)
	_panel.reset_size()
	var bs := _panel.get_combined_minimum_size()
	bs.x = minf(bs.x, w)
	_panel.size = bs
	return bs


func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)


func hide_bubble() -> void:
	visible = false


## 꼬리: 크림 삼각형 + 바깥 두 변만 테두리(풍선과 이어 보이게). style.json bubble_tail 0이면 그리지 않는다.
func _draw() -> void:
	if not visible or UiStyle.num("bubble_tail") == 0:
		return
	var half := 14.0
	var a: Vector2
	var b: Vector2
	if _tail_side == "bottom":
		a = _tail_from + Vector2(-half, 0)
		b = _tail_from + Vector2(half, 0)
	else:
		a = _tail_from + Vector2(0, -half)
		b = _tail_from + Vector2(0, half)
	draw_colored_polygon(PackedVector2Array([a, b, _tail_to]), UiStyle.color("bubble_bg"))
	draw_line(a, _tail_to, UiStyle.color("edge"), 3.0, true)
	draw_line(b, _tail_to, UiStyle.color("edge"), 3.0, true)


## 화면에 그려진 주민 그림에서 [얼굴 칸(가리면 안 됨), 입 자리, 머리 꼭대기 y](이 그림의 부모 좌표).
## 입은 speakers.json bubble_anchor(그림 비율), 없으면 face 칸 가운데 75%. 머리 꼭대기는 face 칸 위 끝.
static func head_geom(who: TextureRect, who_id: String) -> Array:
	var ts := who.texture.get_size()
	var k := who.size.x / ts.x
	var o := who.position
	var sp := ScriptDB.speaker(who_id)
	var f: Array = sp.get("face", [ts.x * 0.3, 0, ts.x * 0.4, ts.x * 0.4])
	var fr := Rect2(float(f[0]), float(f[1]), float(f[2]), float(f[3]))
	var a: Array = sp.get("bubble_anchor", [])
	var mouth_img := Vector2(float(a[0]), float(a[1])) * ts if a.size() == 2 else Vector2(fr.get_center().x, fr.position.y + fr.size.y * 0.75)
	var face_img := Rect2(fr.position.x + fr.size.x * 0.15, fr.position.y + fr.size.y * 0.1, fr.size.x * 0.7, fr.size.y * 0.85)
	return [Rect2(o + face_img.position * k, face_img.size * k), o + mouth_img * k, o.y + fr.position.y * k]
