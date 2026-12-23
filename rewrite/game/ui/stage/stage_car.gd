class_name StageCar
extends Control
## 3편 차 구입 반응: 코드 도형으로 그린 작은 차(몸통·창·바퀴 둘)가 무대 왼쪽 밖에서 미끄러져 들어와 가운데 아래에 선다.
## 색은 장면 팔레트(C1 납작한 색)를 쓴다. 그림 파일 없음. 연출을 끄면 StageFx.react가 부르지 않는다.

const W := 240.0
const H := 120.0


static func drive_in(host: Control) -> void:
	var car := StageCar.new()
	car.mouse_filter = Control.MOUSE_FILTER_IGNORE
	car.size = Vector2(W, H)
	host.add_child(car)
	var y := host.size.y * 0.78 - H
	car.position = Vector2(-W, y)
	var tw := Motion.tween_for(car, "drive")
	tw.tween_property(car, "position:x", host.size.x / 2.0 - W / 2.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4)
	tw.tween_property(car, "modulate:a", 0.0, 0.4)
	tw.tween_callback(car.queue_free)


func _pal(k: String) -> Color:
	return Color(str(StagePaint.data().get("palette", {}).get(k, "e6e2da")))


func _draw() -> void:
	var body := _pal("bl")
	draw_rect(Rect2(10, 46, W - 20, 46), body)                    # 몸통
	draw_rect(Rect2(52, 12, 120, 40), body)                        # 지붕
	draw_rect(Rect2(64, 20, 44, 26), _pal("wh"))                   # 앞창
	draw_rect(Rect2(116, 20, 44, 26), _pal("wh"))                  # 뒷창
	draw_rect(Rect2(W - 26, 56, 14, 12), _pal("lp"))               # 전조등
	for x: float in [62.0, W - 62.0]:
		draw_circle(Vector2(x, 94), 22.0, _pal("ink"))              # 바퀴
		draw_circle(Vector2(x, 94), 9.0, _pal("g6"))
