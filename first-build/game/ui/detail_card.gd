class_name DetailCard
extends Control
## 세부 카드 한 모양(기획 19번 2번): 꼬리표·[✕] / 제목(얼굴·아이콘) / 정보 줄 2~6(누르면 카드 안 2단) / 알림 줄 / 단추 0~2.
## 모양은 판(Board)과 같은 한 벌(PanelStyle: 크림 시트 + 초록 머리띠, 2026-12-17 사용자가 A 고름). 조각은 DetailParts.
## 높이는 처음 연 내용으로 정해 열린 동안 바뀌지 않는다(2단이 넘치면 카드 안 스크롤).
## 떠 있음(홈·나·가방): 판과 같은 자리(아래 바 위). 뒤는 고르게 어둡게(누른 칸 테 없음).
## 아래 붙음(지도): 정한 칸(dock)에 붙고 뒤를 어둡게 하지 않는다.
## 닫기: [✕], 카드 밖 누름(그 누름은 아래로 새지 않고, 다른 칸이면 retap으로 그 카드를 바로 엶 — 디렉터 결정 4), Esc(2단이면 1단).
## 금빛 단추는 행동 카드일 때만, 뜬 뒤 0.3초는 받지 않는다(흐렸다가 켜짐). confirm 단추는 3초 안에 한 번 더 눌러야.
## spec: {tag, title, face, icon, lines:[글], rows:[{name, value, more:spec, color}], warn, buttons:[{text, cmd, gold, ok, reason, confirm}]}

signal cmd(c: Dictionary)
signal closed

var docked := false
var anchor := Rect2()          # 누른 칸(전역 좌표). 밖 누름이 그 칸이면 다시 열지 않는다
var dock := Rect2()            # 아래 붙음 칸(전역)
var avoid_top := 0.0           # 위 상태 아래 끝(전역 y). 카드는 그 아래에만
var avoid_bottom := 0.0        # 아래 바 위 끝(전역 y). 카드는 판과 같은 자리(PanelStyle.place)
var _band: PanelContainer      # 머리띠(꼬리표·제목·아이콘·✕)
var retap: Callable            # func(at: Vector2) -> void : 밖을 눌러 닫은 뒤 그 자리 칸을 엶
var _card: PanelContainer
var _scroll: ScrollContainer
var _body: VBoxContainer
var _foot: HBoxContainer
var _stack: Array = []         # 2단으로 들어갈 때 앞 spec
var _spec: Dictionary = {}
var _h := 0.0
var _opened_ms := 0
var _confirm_until := 0
var _closing := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if docked else Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_outside)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", PanelStyle.frame_box())
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_card)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	_card.add_child(outer)
	_band = PanelContainer.new()   # 머리띠는 판 끝까지 닿고, 내용은 안쪽 여백 24
	_band.add_theme_stylebox_override("panel", PanelStyle.band_box(PanelStyle.n("head_left", 24.0)))
	outer.add_child(_band)
	var inner := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 24)
	outer.add_child(inner)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	inner.add_child(col)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_foot = HBoxContainer.new()   # 단추 줄은 스크롤 밖 카드 아래에 늘 다 보이게(QA 2026-12-16 2번: [하기]가 반쯤 잘려 안 눌림)
	_foot.add_theme_constant_override("separation", 8)
	col.add_child(_foot)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 0)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)


func open(spec: Dictionary) -> void:
	_spec = spec
	_fill(spec)
	_opened_ms = Time.get_ticks_msec()
	_card.modulate.a = 0.0
	_h = get_viewport_rect().size.y * 0.8   # 먼저 폭을 정해 둬야 줄바꿈 글 높이가 맞다(폭 0일 때 잰 높이는 한 글자씩 줄바꿈한 값)
	_place()
	await get_tree().process_frame
	await get_tree().process_frame
	var cap := get_viewport_rect().size.y * 0.8
	_h = minf(_body.get_combined_minimum_size().y + _foot_h() + 48.0 + _band_h(), cap)
	_place()
	for i in 3:   # 줄바꿈 글이 처음 잰 뒤 한 줄 더 길어져도 단추 줄은 카드 바닥 고정, 늘어난 만큼 카드를 키운다(안쪽 스크롤로 밀리지 않게, QA 2026-12-16 2번)
		await get_tree().process_frame
		var over := maxf(_body.get_combined_minimum_size().y, _body.size.y) - _scroll.size.y
		if over <= 1.0 or _h >= cap:
			break
		_h = minf(_h + ceilf(over), cap)
		_place()
	queue_redraw()
	_card.modulate.a = 0.0
	var rise := PanelStyle.n("rise", 40.0)
	var to_y := _card.position.y
	if not Juice.reduce_motion:
		_card.position.y += rise
	var t := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(_card, "modulate:a", 1.0, UiKit.h2("open_sec", 0.15))
	if not Juice.reduce_motion:
		t.tween_property(_card, "position:y", to_y, UiKit.h2("open_sec", 0.15))
	var gold := _gold_buttons()
	for b in gold:
		b.modulate.a = 0.5
	get_tree().create_timer(Juice.cfg("skip_after_sec", 0.3)).timeout.connect(func() -> void:
		for b in gold:
			if is_instance_valid(b):
				b.modulate.a = 1.0)


func title_text() -> String:
	return str(_spec.get("title", ""))


func _gold_buttons() -> Array:
	return _foot.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return b.has_meta("gold"))


func _place() -> void:
	_scroll.custom_minimum_size = Vector2(0, maxf(0.0, _h - 48.0 - _foot_h() - _band_h()))   # 카드 크기보다 먼저(작아질 때 옛 최소 크기에 막히지 않게)
	if docked:
		_card.size = Vector2(dock.size.x, maxf(_h, dock.size.y))
		_card.position = Vector2(dock.position.x - global_position.x, dock.end.y - global_position.y - _card.size.y)
		return
	var top := avoid_top - global_position.y   # 판(Board)과 같은 자리 규칙
	var bot := (avoid_bottom - global_position.y) if avoid_bottom > 0.0 else size.y
	var pr := PanelStyle.place(Rect2(0, top, size.x, bot - top), size.x, _h)
	_card.position = pr.position
	_card.size = pr.size


## 뒤 어둡게(화면 전체 고르게, 누른 칸 테 없음).
func _draw() -> void:
	if docked:
		return
	# 2026-12-17 사용자 "누르면 주위에 박스": 누른 칸만 덜 어둡게 뚫고 테를 두르던 것이 흰 네모 + 주황 테로 보였다. 화면 전체를 고르게 어둡게만.
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiStyle.color("page"), PanelStyle.n("dim", 0.55)))


func _fill(spec: Dictionary) -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	for c in _band.get_children():
		_band.remove_child(c)
		c.queue_free()
	_band.add_child(PanelStyle.head_row(str(spec.get("tag", "")), str(spec.get("title", "")), str(spec.get("icon", "")), str(spec.get("face", "")),
		Callable() if _stack.is_empty() else back, close))
	_fill_rest(spec)


## 머리 아래 내용(경고·글 줄·정보 줄·단추).
func _fill_rest(spec: Dictionary) -> void:
	if str(spec.get("warn", "")) != "":
		_body.add_child(DetailParts.gap(8))
		var wl := UiStyle.label(str(spec["warn"]), "small", "warn", true)
		_body.add_child(wl)
	for ln in spec.get("lines", []):
		if str(ln) == "":
			continue
		_body.add_child(DetailParts.gap(8))
		_body.add_child(UiStyle.label(str(ln), "small", "muted"))
	if not (spec.get("rows", []) as Array).is_empty():
		_body.add_child(DetailParts.gap(10))
		var sep := ColorRect.new()
		sep.color = UiStyle.color("line")
		sep.custom_minimum_size = Vector2(0, 2)
		_body.add_child(sep)
	for r in spec.get("rows", []):
		_body.add_child(DetailParts.row(r, go_in))
	for c in _foot.get_children():
		_foot.remove_child(c)
		c.queue_free()
	for bd in spec.get("buttons", []):
		_foot.add_child(DetailParts.button(bd, _press))
	_foot.visible = _foot.get_child_count() > 0
	PanelStyle.recolor(_body)
	PanelStyle.recolor(_foot)


func _band_h() -> float:
	return _band.get_combined_minimum_size().y + PanelStyle.n("edge_w") * 2.0


## 단추 줄 높이(없으면 0, 있으면 단추 + 줄 사이 16).
func _foot_h() -> float:
	return _foot.get_combined_minimum_size().y + 16.0 if _foot.visible else 0.0


func _press(b: Button, bd: Dictionary) -> void:
	if Time.get_ticks_msec() - _opened_ms < int(Juice.cfg("skip_after_sec", 0.3) * 1000.0):
		return   # 칸을 두 번 빨리 누른 것이 [하기]로 새지 않게
	if not bool(bd.get("ok", true)):
		Juice.deny(b)
		Toast.show_text(str(bd.get("reason", "")))
		return
	if bool(bd.get("confirm", false)) and Time.get_ticks_msec() > _confirm_until:   # 쓰러지는 일: 한 번 더 눌러야
		_confirm_until = Time.get_ticks_msec() + int(UiKit.h2("confirm_sec", 3.0) * 1000.0)
		b.text = Data.text("ui.collapse_confirm")
		return
	var c: Dictionary = bd.get("cmd", {})
	if bool(bd.get("keep", false)):
		cmd.emit(c)
		return
	close()
	cmd.emit(c)


## 2단: 그 자리에서 내용만 바뀜(높이 그대로, 왼쪽 위 ‹).
func go_in(spec: Dictionary) -> void:
	_stack.append(_spec)
	_spec = spec
	_fill(spec)


func back() -> void:
	if _stack.is_empty():
		close()
		return
	_spec = _stack.pop_back()
	_fill(_spec)


## 같은 대상이면 값만 새로(행동 뒤 카드가 열린 채 값만 바뀜).
func refill(spec: Dictionary) -> void:
	if not _stack.is_empty():
		return
	_spec = spec
	_fill(spec)


func close() -> void:
	if _closing:
		return
	_closing = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, UiKit.h2("close_sec", 0.12))
	t.tween_callback(queue_free)


func is_closing() -> bool:
	return _closing


func _on_outside(e: InputEvent) -> void:
	if not (e is InputEventMouseButton) or (e as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if (e as InputEventMouseButton).pressed:
		return
	var at := (e as InputEventMouseButton).global_position
	close()
	if retap.is_valid() and not anchor.has_point(at):
		retap.call(at)


func _unhandled_input(e: InputEvent) -> void:
	if not _closing and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
