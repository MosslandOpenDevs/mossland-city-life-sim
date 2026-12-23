class_name LogoView
extends Control
## 제목 화면 로고: 코드로 그린 작은 도시 줄(건물 다섯 채, 창문)과 게임 이름 글자.
## 꾸밈은 테마의 logo 값으로 고른다. badge(둥근 판 위 도시 줄), stamp(겹 테두리 도장), wordmark(왼쪽 강조 막대 + 큰 글자).

var title := ""
var style := "badge"


func _init(p_title: String, p_style: String) -> void:
	title = p_title
	style = p_style
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 300)


func _draw() -> void:
	var w := size.x
	var font := UiKit.bold()
	var fs := 72
	var ink := UiKit.INK
	var lw := maxf(2.0, UiKit.BW)
	match style:
		"stamp":
			var r := Rect2(Vector2(w * 0.08, 20), Vector2(w * 0.84, 260))
			draw_rect(r, UiKit.CARD)
			draw_rect(r, UiKit.ACCENT, false, lw * 2)
			draw_rect(r.grow(-12), UiKit.ACCENT, false, lw)
		"wordmark":
			draw_rect(Rect2(Vector2(w * 0.06, 40), Vector2(18, 220)), UiKit.ACCENT)
		_:
			draw_style_box(UiKit.box(UiKit.CARD, UiKit.BORDER, UiKit.CARD_BW, UiKit.CARD_RADIUS), Rect2(Vector2(w * 0.06, 10), Vector2(w * 0.88, 280)))
	_skyline(Rect2(Vector2(w * 0.2, 44), Vector2(w * 0.6, 110)), ink, lw)
	var y := 230.0
	draw_string(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, w, fs, UiKit.ACCENT)
	draw_rect(Rect2(Vector2(w * 0.36, y + 20), Vector2(w * 0.28, 8)), UiKit.tone("market"))


## 건물 다섯 채(높이 다름)와 창문. 색은 테마의 그림 색.
func _skyline(r: Rect2, ink: Color, lw: float) -> void:
	var tones := ["office", "home", "cafe", "dock", "book"]
	var hs := [0.6, 0.9, 0.5, 1.0, 0.7]
	var bw := r.size.x / 5.0
	for i in 5:
		var h: float = r.size.y * float(hs[i])
		var b := Rect2(Vector2(r.position.x + i * bw + 4, r.end.y - h), Vector2(bw - 8, h))
		draw_rect(b, UiKit.tone(tones[i]))
		draw_rect(b, ink, false, lw)
		var win := 10.0
		var yy := b.position.y + 12
		while yy + win < b.end.y - 10:
			draw_rect(Rect2(Vector2(b.position.x + 10, yy), Vector2(win, win)), UiKit.tone(tones[i]).lightened(0.5))
			draw_rect(Rect2(Vector2(b.end.x - 10 - win, yy), Vector2(win, win)), UiKit.tone(tones[i]).lightened(0.5))
			yy += 22
	draw_line(Vector2(r.position.x - 10, r.end.y), Vector2(r.end.x + 10, r.end.y), ink, lw * 1.5)
