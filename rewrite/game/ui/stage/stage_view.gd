class_name StageView
extends Control
## 메인 화면 가운데 1:1 무대. 장소 key와 시각(분)에 맞는 장면 그림을 코드 도형으로 그린다(인물은 위에 겹친다).
## 컨트롤 안의 가장 큰 정사각형을 가운데 두고 그린다. 정사각 밖은 장면의 벽·바닥 색으로 잇는다(StagePaint.draw_surround).
## 움직임은 연출이 켜졌을 때만 30프레임으로 다시 그린다. 꺼지면 정지 그림 한 장.

const STATIC_T := 1.7           ## 정지 그림일 때 쓰는 시각(초). 김·물결이 보이는 한 컷
const FRAME := 1.0 / 30.0

var _key := ""
var _scene: Dictionary = {}
var _cols: Dictionary = {}
var _env: Dictionary = {}
var _t := 0.0
var _acc := 0.0
var _was_moving := true
var _animated := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(false)


## key: 장소 id(lodging, cafe ...) 또는 house:h01. 없는 key는 일반 방/거리 장면. minute_of_day: 0~1439.
func show_scene(key: String, minute_of_day: int) -> void:
	_key = key
	_scene = StagePaint.scene_for(key)
	_cols = StagePaint.make_colors(_scene)
	_env = StagePaint.env_at(minute_of_day)
	_animated = not (_scene.get("motion", []) as Array).is_empty()
	_was_moving = Motion.moving()
	_update_processing()
	queue_redraw()


## 재생 중 시각만 바꾼다(장면은 그대로, 채광 색만). 10분 단위로만 다시 그린다.
func set_minute(minute_of_day: int) -> void:
	var m := posmod(minute_of_day, 1440) / 10 * 10
	if _scene.is_empty() or int(_env.get("_m", -1)) == m:
		return
	_env = StagePaint.env_at(m)
	_env["_m"] = m
	queue_redraw()


func scene_key() -> String:
	return _key


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_update_processing()


func _update_processing() -> void:
	set_process(_animated and is_visible_in_tree())


func _process(delta: float) -> void:
	_t += delta
	_acc += delta
	if _acc < FRAME:
		return
	_acc = 0.0
	var mv := Motion.moving()
	if mv or mv != _was_moving:
		queue_redraw()
	_was_moving = mv


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.BG)
	if _scene.is_empty():
		return
	var s := floorf(minf(size.x, size.y))
	var rect := Rect2(((size - Vector2(s, s)) / 2.0).floor(), Vector2(s, s))
	StagePaint.draw_surround(self, _scene, Rect2(Vector2.ZERO, size), rect, _env, _cols)
	var tt := _t if Motion.moving() else STATIC_T
	StagePaint.draw(self, _scene, rect, _env, _cols, tt)
