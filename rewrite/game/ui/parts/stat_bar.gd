class_name StatBar
extends Control
## 상태 칸(체력·포만감·행복도) 아래에 까는 얇은 막대. 도형(사각형)만 그린다.
## ratio를 바꾸면 다시 그린다. 낮으면(low 이하) 경고색.

var ratio := 1.0:
	set(v):
		ratio = clampf(v, 0.0, 1.0)
		queue_redraw()
var fill := Color.TRANSPARENT   ## 채움 색을 따로 줄 때(진행 막대). 비면 테마 막대 색
var low_warn := false:
	set(v):
		low_warn = v
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, UiKit.BAR_EMPTY)
	if ratio > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * ratio, size.y)), UiKit.WARN if low_warn else (fill if fill.a > 0.0 else UiKit.BAR))
