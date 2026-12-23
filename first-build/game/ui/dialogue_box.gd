class_name DialogueBox
extends Control
## 대화창(2026-12-16 밤 화면 예시 스타일): 크림 판(진한 갈색 테, 그림자 없음), 왼쪽 위 이름표 탭(갈색 알약),
## 오른쪽 위 [자동][넘기기][기록] 작은 알약, 오른쪽 아래 ▼(코드로 그린 주황 삼각형). 글은 3줄 높이 고정.
## 선택지는 대화창 위에 크림색 큰 알약으로 쌓는다: 왼쪽 번호 동그라미(주황), 가운데 글, 오른쪽 값(대가·결과 표시).
## 선택지가 하나뿐이면 단추 없이 아무 데나 눌러 넘김(그 글은 ▼ 옆에 흐리게). 넘긴 뒤 skip_after_sec 동안은 누름 무시.
## 화자 모양: talk(이름표), mono(나), narration(이름표 없음, 흐린 글), system(회색 "알림" 이름표).

signal tapped
signal picked(index: int)
signal skip_asked
signal log_asked
signal extent_changed   # 선택지가 생기거나 없어져 차지하는 높이가 바뀜(열린 판을 비키게)

const GAP := 14.0
const TAB_H := 48.0
const TOOLS := ["auto", "skip", "log"]

var _panel: PanelContainer
var _tab: PanelContainer
var _name: Label
var _text: Label
var _more: Label            # 하나뿐인 선택지 글(▼ 옆, 흐리게)
var _arrow: Control         # ▼ 도형
var _tools := {}            # auto/skip/log -> Button
var _choices: VBoxContainer
var _shown_at := 0
var has_choices := false
var at_top := false
var auto := false
var _only := false
var _more_tw: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	var sb := UiStyle.edge_box("cream", 22, 0)
	sb.content_margin_left = 32
	sb.content_margin_right = 32
	sb.content_margin_top = 30
	sb.content_margin_bottom = 26
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	_text = UiStyle.label("", "dialogue", "ink")
	_text.max_lines_visible = 3
	_text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_panel.add_child(_text)
	_fit_lines()
	_text.theme_changed.connect(_fit_lines)   # 트리에 들어가 글꼴이 정해진 뒤 다시(밖에서는 기본 글꼴 줄 높이라 작게 잡힘)
	_tab = PanelContainer.new()
	var tb := UiStyle.edge_box("card", 999, 0)
	tb.content_margin_left = 26
	tb.content_margin_right = 26
	tb.content_margin_top = 4
	tb.content_margin_bottom = 4
	_tab.add_theme_stylebox_override("panel", tb)
	_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tab)
	_name = UiStyle.label("", "body", "text", true)
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tab.add_child(_name)
	for k in TOOLS:
		var b := UiKit.hit_pill("card", TAB_H - 4.0, Data.text("dialogue." + k))
		b.set_meta("text", Data.text("dialogue." + k))
		var l := UiKit.put_label(b, Data.text("dialogue." + k), "small", "text", true, Vector2.ZERO, 100, HORIZONTAL_ALIGNMENT_CENTER)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.set_meta("label", l)
		b.pressed.connect(func() -> void: _on_tool(k))
		add_child(b)
		_tools[k] = b
	_more = UiStyle.label("", "small", "ink_muted")
	_more.autowrap_mode = TextServer.AUTOWRAP_OFF
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_more)
	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.size = Vector2(30, 24)
	_arrow.draw.connect(func() -> void:
		_arrow.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(30, 0), Vector2(15, 22)]), UiStyle.color("orange")))
	add_child(_arrow)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", UiStyle.num("choice_gap"))
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_choices)
	custom_minimum_size = Vector2(0, box_h())
	_panel.gui_input.connect(_on_input)
	resized.connect(_place_choices)
	resized.connect(_place_parts)


## 글은 3줄 높이 고정(선택지 자리가 줄 수에 따라 흔들리지 않게).
func _fit_lines() -> void:
	_text.custom_minimum_size = Vector2(0, _text.get_line_height() * 3.0 + 8.0)
	custom_minimum_size = Vector2(0, box_h())


## 대화창 높이(한 값): 안쪽 여백 + 글 3줄.
func box_h() -> float:
	return maxf(float(UiStyle.num("talk_box_h")), _text.custom_minimum_size.y + 56.0)


func _place_parts() -> void:
	if _tab == null:
		return
	_tab.reset_size()
	_tab.position = Vector2(26, -TAB_H * 0.62)
	_tab.size.y = TAB_H
	var x := size.x - 20.0
	for i in range(TOOLS.size() - 1, -1, -1):
		var b: Button = _tools[TOOLS[i]]
		var l: Label = b.get_meta("label")
		var w := UiKit.text_w(l) + 40.0
		x -= w
		b.position = Vector2(x, -28.0)
		b.size = Vector2(w, 56)
		l.size = Vector2(w, 56)
		x -= 8.0
	_arrow.position = Vector2(size.x - 30.0 - 30.0, size.y - 24.0 - 22.0)
	_more.position = Vector2(_arrow.position.x - 12.0 - 520.0, _arrow.position.y - 4.0)
	_more.size = Vector2(520, 30)


func _on_tool(k: String) -> void:
	match k:
		"auto":
			auto = not auto
			_mark_auto()
			if auto:
				_auto_later()
		"skip":
			skip_asked.emit()
		"log":
			log_asked.emit()


func _mark_auto() -> void:
	var pill: Panel = (_tools["auto"] as Button).get_node("Pill")
	(pill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UiStyle.color("orange" if auto else "card")


## 자동: 글이 다 나오고 auto_sec 뒤 넘김(고를 것이 여럿이면 멈춤).
func _auto_later() -> void:
	if not auto or not is_inside_tree():
		return
	var at := _shown_at
	await get_tree().create_timer(Juice.cfg("auto_sec", 2.6)).timeout
	if auto and at == _shown_at and is_visible_in_tree() and (not has_choices or single_index() >= 0):
		tap()


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tap()


## 대화창(또는 장면 아무 데나)을 누름: 넘기기, 선택지가 하나면 그것. 단추가 여럿이면 아무것도 안 함.
func tap() -> void:
	if not ready_for_tap():
		return
	if not has_choices:
		tapped.emit()
	elif single_index() >= 0:
		picked.emit(single_index())


func ready_for_tap() -> bool:
	return Time.get_ticks_msec() - _shown_at > int(Juice.cfg("skip_after_sec", 0.3) * 1000.0)


## 선택지가 하나뿐이면 그 번호, 아니면 -1.
func single_index() -> int:
	if has_choices and _choices.get_child_count() == 1 and not _choices.get_child(0).has_meta("locked"):
		return int(_choices.get_child(0).get_meta("index"))
	return -1


## lines: 같은 화자의 줄 글 목록. step: 첫 줄의 runner 걸음(who, name, style). bundle: 알림 묶음.
func show_lines(step: Dictionary, lines: Array, bundle: bool = false) -> void:
	var style := "system" if bundle else str(step.get("style", "talk"))
	var nm := str(step.get("name", ""))
	if style == "system":
		nm = Data.text("notice.title") if bundle or nm == "" else nm
	elif style == "narration":
		nm = ""
	_name.text = nm
	_tab.visible = nm != ""
	var tb: StyleBoxFlat = _tab.get_theme_stylebox("panel")
	tb.bg_color = UiStyle.color("pill_gray" if style == "system" else "card")
	_tab.reset_size()
	var tw := (size.x if size.x > 100.0 else minf(get_viewport_rect().size.x, float(UiStyle.num("stage_w"))) - float(UiStyle.num("m2")) * 2.0) - 64.0
	_text.text = UiStyle.wrap_even("\n".join(PackedStringArray(lines)), null, UiStyle.fsize("dialogue"), tw)   # 한 낱말만 남는 줄 없게
	_text.add_theme_color_override("font_color", UiStyle.color("ink_muted" if style == "narration" else "ink"))
	set_choices([])
	_shown_at = Time.get_ticks_msec()
	Juice.fade_in(_text, 0.15)
	_place_parts()
	_auto_later()


## 선택지만(대화창 판은 숨기고 선택지만). false면 다시 보통 대화창.
func choices_only(on: bool) -> void:
	_only = on
	_panel.visible = not on
	_text.visible = not on
	for k in _tools:
		(_tools[k] as Button).visible = not on
	if on:
		_tab.visible = false
		_show_more(false)
		_shown_at = Time.get_ticks_msec()
	_place_choices()


func set_choices(items: Array) -> void:
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()
	has_choices = not items.is_empty()
	var tap_one := items.size() == 1 and not (items[0] as Dictionary).has("locked")
	var n := 0
	for it in items:
		n += 1
		var b := _choice(it, n)
		b.visible = not tap_one   # 하나뿐이면 단추 없이 아무 데나 눌러 넘김
		_choices.add_child(b)
	_more.text = str((items[0] as Dictionary)["text"]) if tap_one else ""
	_show_more(not has_choices or tap_one)
	_place_choices()
	_place_choices.call_deferred()   # 새 단추 크기는 다음 틀에서 잡힌다


## 선택지 하나: 크림색 큰 알약. 번호 동그라미(주황) / 글(굵게) / 오른쪽 값(대가·결과, 흐린 갈색).
## 잠긴 것은 자리를 지키고 흐리게 + 오른쪽 값 자리에 "체력 20 필요 · 지금 4"(lock 색), 누르면 흔들림.
func _choice(d: Dictionary, n: int) -> Control:
	var idx := int(d["index"])
	var text := str(d["text"])
	var cost := str(d.get("cost", ""))
	var title := text.get_slice(" · ", 0) if cost != "" and text.contains(" · ") else text
	var locked := d.has("locked")
	var b := UiKit.cell("cream", title)
	var h := float(UiStyle.num("choice_h"))
	var nb := UiStyle.edge_box("cream", 999, 0)
	for s in ["normal", "hover", "focus", "disabled"]:
		b.add_theme_stylebox_override(s, nb)
	b.add_theme_stylebox_override("pressed", UiStyle.edge_box("cream_press", 999, 0))
	b.custom_minimum_size = Vector2(0, h)
	b.set_meta("index", idx)
	b.set_meta("text", text)   # 글은 안쪽 글자 칸에 있어 단추 text는 비어 있다(시험이 고를 때 읽음)
	if locked:
		b.set_meta("locked", true)
		b.modulate.a = 0.75
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("lock" if locked else "orange"), Color.TRANSPARENT, 999, 0, 0))
	disc.size = Vector2(52, 52)
	disc.position = Vector2(20, (h - 52.0) * 0.5)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(disc)
	var nl := UiKit.put_label(disc, str(n), "body", "cream", true, Vector2.ZERO, 52, HORIZONTAL_ALIGNMENT_CENTER)
	nl.size.y = 52
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tl := UiKit.put_label(b, title, "line", "ink", true, Vector2(90, 0), 360)
	tl.size.y = h
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var right := str(d["locked"]) if locked else cost
	var vl := UiKit.put_label(b, right, "tag", "lock" if locked else "ink_muted", true, Vector2.ZERO, 300, HORIZONTAL_ALIGNMENT_RIGHT)
	vl.size.y = h
	vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fit := func() -> void:
		var vw := minf(300.0, UiKit.text_w(vl) + 4.0) if vl.text != "" else 0.0
		vl.position.x = b.size.x - 30.0 - 300.0
		tl.size.x = b.size.x - 90.0 - 30.0 - vw - 16.0
	b.resized.connect(fit)
	b.pressed.connect(func() -> void:
		if locked:
			Juice.deny(b)
			return
		if ready_for_tap():
			picked.emit(idx))
	return b


## ▼(와 하나뿐인 선택지 글)는 글이 다 나온 뒤에 보인다.
func _show_more(on: bool) -> void:
	if _more_tw != null and _more_tw.is_valid():
		_more_tw.kill()
	var vis := on and not _only
	_arrow.visible = vis
	_more.visible = vis and _more.text != ""
	if not vis:
		return
	_arrow.modulate.a = 0.0
	_more.modulate.a = 0.0
	_more_tw = create_tween().set_parallel()
	_more_tw.tween_property(_arrow, "modulate:a", 1.0, 0.1).set_delay(0.15)
	_more_tw.tween_property(_more, "modulate:a", 1.0, 0.1).set_delay(0.15)


## 대화창이 차지하는 세로 길이(판을 줄일 때): 판 + 위로 튀어나온 이름표·작은 단추(28) + 보이는 선택지.
## 2026-12-17 QA: 판이 대화창 높이만 비켜 선택지가 설정 판 위에 겹쳤다.
func extent() -> float:
	var e := (size.y if not _only else 0.0) + TAB_H * 0.62
	var vis := false
	for c in _choices.get_children():
		vis = vis or (c as Control).visible
	if vis:
		e += _choices.get_combined_minimum_size().y + GAP
	return e


## 선택지 자리: 대화창 바로 위(이름표 탭 위로 띄움, 위에 붙었으면 아래). 선택지만일 때는 대화창 자리 아래쪽에 붙임.
func _place_choices() -> void:
	if _choices == null:
		return
	var m := 28.0   # 선택지 알약은 대화창보다 양옆이 조금 안쪽(화면 예시)
	_choices.size = Vector2(size.x - m * 2.0, 0)
	_choices.reset_size()
	_choices.size.x = size.x - m * 2.0
	var h := _choices.get_combined_minimum_size().y
	if _only:
		_choices.position = Vector2(m, size.y - h)
	elif at_top:
		_choices.position = Vector2(m, size.y + GAP)
	else:
		_choices.position = Vector2(m, -h - GAP - TAB_H * 0.62)
	extent_changed.emit()
