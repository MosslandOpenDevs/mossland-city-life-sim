class_name MapDock
extends RefCounted
## 동네 지도 아래 칸(2026-12-16 시안_동네지도, 기획 19번 3번). MapScreen에서 떼어 냄.
## 아무것도 안 골랐으면 "이번 주 할 일" 작은 카드(목표·남은 돈·일 몇 번), 장소를 고르면 그 장소 세부 카드가 지도 카드 아래에 붙는다.
## 붙은 카드의 [✕]는 고름 풀기(지도 빈 곳 누름과 같음). 단추를 눌러 닫힌 것은 풀지 않는다(그 명령이 화면을 바꿈).

var ms: MapScreen
var todo: PanelContainer
var card: DetailCard
var _sent := false


func _init(screen: MapScreen) -> void:
	ms = screen
	todo = PanelContainer.new()
	todo.mouse_filter = Control.MOUSE_FILTER_STOP
	todo.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("card_hi"), Color.TRANSPARENT, UiStyle.num("r2"), 0, 18))
	todo.gui_input.connect(func(e: InputEvent) -> void:   # 누르면 목표 카드(홈의 목표 줄과 같음)
		if e is InputEventMouseButton and not (e as InputEventMouseButton).pressed:
			ms.cmd.emit({"goal": true}))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	todo.add_child(col)
	ms.add_child(todo)


## 쪽이 바뀔 때. sel이 있으면 붙은 카드, 없으면 할 일 칸(동네 지도만).
func show(pg: Dictionary, town: bool, sel: String) -> void:
	todo.visible = sel == ""   # 도시 지도도 같은 자리(지도 카드 크기가 쪽마다 같게)
	if todo.visible:
		_fill_todo()
		ms._layout.call_deferred()   # 글을 채운 뒤 높이를 다시 잼
	if not town or sel == "":
		_drop()
		return
	var spec := DetailsAct.place(Game.state, str(pg.get("d_id", "")), sel, true)
	_drop()
	_sent = false
	card = DetailCard.new()
	card.docked = true
	ms.add_child(card)
	card.cmd.connect(func(c: Dictionary) -> void:
		_sent = true
		ms.cmd.emit(c))
	var mine := card
	card.closed.connect(func() -> void: _on_closed.call_deferred(mine))
	layout()
	card.open(spec)
	_reveal(card)


## 카드 높이를 잰 뒤(DetailCard.open이 두 프레임 기다림) 고른 곳이 카드에 가리면 그만큼만 지도를 올린다.
func _reveal(which: DetailCard) -> void:
	for i in 3:
		await ms.get_tree().process_frame
	if which != card or not is_instance_valid(which):
		return
	ms.reveal_for_dock(which.dock.end.y - which._h)


func _on_closed(which: DetailCard) -> void:
	if which != card or _sent or not ms.is_inside_tree():
		return
	card = null
	ms.cmd.emit(ms._page.get("blank_cmd", {}))   # [✕]: 고름 풀기


func _drop() -> void:
	if card != null and is_instance_valid(card):
		var c := card
		card = null
		c.queue_free()


func height() -> float:
	return card.get_child(0).size.y if card != null and is_instance_valid(card) else 0.0


## 지도 카드 아래에 비워 둘 높이(할 일 칸 높이 + 8). 세부 카드는 그보다 크면 지도 카드 아래쪽을 덮는다.
func reserve() -> float:
	return maxf(todo.get_combined_minimum_size().y, 120.0) + 8.0


func layout() -> void:
	var a := ms._area
	todo.reset_size()
	todo.size = Vector2(a.size.x, todo.get_combined_minimum_size().y)
	todo.position = Vector2(a.position.x, a.position.y + a.size.y + 8.0)
	if card != null and is_instance_valid(card):
		card.dock = Rect2(ms.global_position + Vector2(a.position.x, ms.size.y - 16.0), Vector2(a.size.x, 0))


func _fill_todo() -> void:
	var col: VBoxContainer = todo.get_child(0)
	for c in col.get_children():
		col.remove_child(c)
		c.queue_free()
	var g := Details.goal(Game.state)
	var head := UiStyle.label(Data.text("h2.todo"), "tag", "muted")
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var t := UiStyle.label(str(g.get("title", "")), "small", "text", true)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	for r in (g.get("rows", []) as Array).slice(1, 3):
		var l := UiStyle.label("%s · %s" % [str(r.get("name", "")), str(r.get("value", ""))], "tag", "muted")
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
