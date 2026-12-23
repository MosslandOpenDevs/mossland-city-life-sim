class_name DragScroll
extends ScrollContainer
## 손가락(마우스) 끌기로 스크롤하는 목록. 모든 스크롤 목록(Page 본문, 지금 할 일 카드 위 칸)이 이것을 쓴다.
## 단추 위에서 눌러 끌어도 스크롤된다: 손가락이 slop_px보다 움직이면 그때부터 끌기로 보고
## 안쪽 단추의 눌림을 풀며(NOTIFICATION_SCROLL_BEGIN), 덜 움직이고 떼면 그 단추가 그대로 눌린다.
## 손을 떼면 관성으로 조금 더 미끄러진다. 기준값은 data/ui_motion.json의 drag.
##
## 고도 기본 ScrollContainer의 터치 끌기는 (1) 터치 화면으로 알려진 기기에서만 켜지고
## (2) 누름을 받는 자식(Button, mouse_filter STOP)에서 시작한 누름은 위로 올라오지 않아 단추 위에서는 끌리지 않는다.
## 그래서 누름은 _input(화면 칸보다 먼저)에서 엿보고, 기본 끌기는 꺼서 두 번 움직이지 않게 한다.

var _armed := false       ## 이 목록 안에서 왼쪽 누름이 시작됐다
var _dragging := false    ## 기준 거리를 넘어 끌기 중
var _start := Vector2.ZERO
var _from := 0.0          ## 끌기를 시작한 순간의 스크롤 위치
var _pos := 0.0           ## 소수까지 든 스크롤 위치(정수 scroll_vertical만 쓰면 느린 끌기가 멈춘다)
var _vel := 0.0           ## 화면 픽셀/초. 양수면 아래로(내용이 위로) 간다
var _last_y := 0.0
var _last_t := 0
var _eat_release := false   ## 관성을 멈춘 터치의 뗌도 먹는다


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	set_process(false)


static func v(key: String) -> float:
	return Motion.val("drag", key)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed and not _on_top():
			# 덮인 장(아래 화면·닫히는 장)의 목록은 누름을 엿보지 않는다. 안 그러면 관성으로 미끄러지던 아래 목록이
			# 새로 들어온 장의 첫 누름을 '멈추기'로 먹는다(5·6편 테스트 '화면 전환 직후 누름 무시').
			_vel = 0.0
			set_process(false)
			_armed = false
			return
		if mb.pressed:
			if is_processing() and is_visible_in_tree() and get_global_rect().has_point(mb.position):
				# 관성으로 미끄러지는 중의 첫 터치는 멈추기만 한다(다른 카드가 눌리지 않게, 1~3편 테스트 12).
				_vel = 0.0
				set_process(false)
				_eat_release = true
				get_viewport().set_input_as_handled()
				return
			_press(mb.position)
		elif _eat_release:
			_eat_release = false
			get_viewport().set_input_as_handled()
		elif _armed:
			_release()
	elif e is InputEventMouseMotion and _armed:
		var mm := e as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
			_armed = false
			_dragging = false
			return
		_move(mm.position)
		if _dragging:
			get_viewport().set_input_as_handled()


## 맨 위 장(덮은 장이 없으면 바닥 화면) 안의 목록인가.
func _on_top() -> bool:
	if App.me == null:
		return true
	var top: Node = App.me.stack.back() if not App.me.stack.is_empty() else App.me.base
	return top != null and (top == self or top.is_ancestor_of(self))


## 기본 터치 끌기(터치 화면 기기에서만 켜짐)가 우리 끌기와 겹쳐 두 배로 움직이지 않게 왼쪽 누름은 여기서 받는다. 휠은 그대로 둔다.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()


func _press(p: Vector2) -> void:
	_armed = false
	_dragging = false
	if not is_visible_in_tree() or not get_global_rect().has_point(p):
		return
	_armed = true
	_start = p
	_vel = 0.0
	set_process(false)
	_last_y = p.y
	_last_t = Time.get_ticks_msec()


func _move(p: Vector2) -> void:
	if not _dragging:
		if absf(p.y - _start.y) < v("slop_px"):
			return
		if not _owns_pointer():
			_armed = false
			return
		_dragging = true
		_start.y = p.y   # 기준 거리만큼 튀지 않게 넘은 자리부터 따라간다
		_from = float(scroll_vertical)
		_pos = _from
		_cancel_press()
	_pos = _from - (p.y - _start.y)
	_apply()
	var now := Time.get_ticks_msec()
	var dt := maxf(float(now - _last_t) / 1000.0, 0.001)
	var inst := -(p.y - _last_y) / dt
	_vel = lerpf(_vel, inst, 0.6)   # 마지막 몇 번의 움직임으로 빠르기를 잰다
	_last_y = p.y
	_last_t = now


func _release() -> void:
	_armed = false
	if not _dragging:
		return
	_dragging = false
	# 손을 멈췄다 떼면 관성 없음
	if Time.get_ticks_msec() - _last_t > int(v("still_ms")):
		_vel = 0.0
	_vel = clampf(_vel, -v("max_speed"), v("max_speed"))
	if absf(_vel) >= v("min_speed"):
		set_process(true)


func _process(delta: float) -> void:
	if scroll_vertical != int(round(_pos)):   # 다른 곳(다시 채우기·단추가 보이게 옮김)이 자리를 바꿨으면 관성을 멈춘다
		_vel = 0.0
		set_process(false)
		return
	_pos += _vel * delta
	_apply()
	_vel *= exp(-v("friction") * delta)
	var at_end := (_pos <= 0.0 and _vel < 0.0) or (_pos >= float(_max_scroll()) and _vel > 0.0)
	if absf(_vel) < v("min_speed") or at_end:
		_vel = 0.0
		set_process(false)


func _apply() -> void:
	_pos = clampf(_pos, 0.0, float(_max_scroll()))
	scroll_vertical = int(round(_pos))


func _max_scroll() -> int:
	var bar := get_v_scroll_bar()
	return maxi(0, int(bar.max_value - bar.page))


## 이 누름이 정말 이 목록 것인지: 손가락 아래 맨 위 칸에서 가장 가까운 DragScroll이 나여야 한다(위에 뜬 창·안쪽 목록이면 양보).
func _owns_pointer() -> bool:
	var c: Node = get_viewport().gui_get_hovered_control()
	if c == null:
		c = get_viewport().gui_get_focus_owner()
	while c != null:
		if c is DragScroll:
			return c == self
		c = c.get_parent()
	return false


## 끌기가 시작되면 안쪽 단추의 누름을 푼다(뗄 때 눌리지 않고 눌린 모양도 돌아온다).
func _cancel_press() -> void:
	propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
	var c := get_viewport().gui_get_hovered_control()
	if c is Button and is_ancestor_of(c):
		Motion._press_scale(c as Button, 1.0, Motion.val("press", "up_sec"))   # 눌림 크기(0.97)를 되돌린다
