class_name PersonMark
extends Button
## 무대 위 인물: 머리글자 실루엣(머리 원 + 어깨 몸통, 단색). 대화할 수 있으면 누를 수 있고, 아니면 그림만이다.
## 단골 도장(stamp)을 옆에 찍을 수 있다.

var letter := ""
var tone := Color.WHITE
var stamped := false


func _init(p_letter: String, p_tone: Color, talkable: bool) -> void:
	letter = p_letter
	tone = p_tone
	flat = true
	text = ""
	focus_mode = Control.FOCUS_ALL if talkable else Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP if talkable else Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(150, 230)
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())


func _draw() -> void:
	var w := size.x
	var h := size.y
	var body := tone.darkened(0.35)
	var head_r := w * 0.24
	var head_c := Vector2(w * 0.5, h * 0.28)
	# 몸통: 둥근 어깨를 가진 사다리꼴(납작한 단색)
	var pts := PackedVector2Array([Vector2(w * 0.12, h), Vector2(w * 0.18, h * 0.62), Vector2(w * 0.32, h * 0.52),
		Vector2(w * 0.68, h * 0.52), Vector2(w * 0.82, h * 0.62), Vector2(w * 0.88, h)])
	draw_colored_polygon(pts, body)
	draw_circle(head_c, head_r, body)
	draw_circle(head_c, head_r * 0.92, tone.darkened(0.15))
	var f := UiKit.bold()
	var fs := int(head_r * 1.1)
	var sz := f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(f, head_c + Vector2(-sz.x / 2.0, sz.y * 0.32), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.BG)
	if stamped:
		var c := Vector2(w * 0.95, h * 0.5)
		draw_circle(c, w * 0.2, UiKit.ACCENT)
		draw_circle(c, w * 0.16, UiKit.BG)
		var st := "단골"
		var s2 := f.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		draw_string(f, c + Vector2(-s2.x / 2.0, 8), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.ACCENT)
