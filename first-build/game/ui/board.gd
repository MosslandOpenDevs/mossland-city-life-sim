class_name Board
extends Control
## 판 하나(2026-12-15 홈 UI 회의 결정 4, 시안_4_창규칙): 일·밥·쉬기·가방·지도·휴대폰·오늘·나·지갑·설정이 모두 이 틀.
## 자리·모양: 크림 시트 + 초록 머리띠(PanelStyle, 2026-12-17 사용자가 A 고름). 아래 바 위에서 양옆 띄워 올라옴, 높이 한 값(style sheet_h).
## 넘치면 판 안 스크롤, 목록↔세부 높이 안 바뀜. 화살표 없음(2026-12-16 사용자 "버튼에 화살표 지워"). 열기 0.2초 감속(아래에서 올라옴), 닫기 0.15초.
## 예외: 지도(가득), 휴대폰(기기 틀). 위 띠·아래 바는 늘 보인다. 제목 줄(왼쪽 [‹]와 지나온 길, 오른쪽 [✕]), 칸(탭, 하나뿐이면 숨김),
## 내용(2열 카드), 바닥 금빛 실행 단추 하나. 깊이 2단: [‹] 한 단계 뒤, [✕]·어두운 곳 = 닫기. 실행한 뒤에도 세부 창은 그대로.
## 내용은 provider(Pages.build)가 만든 쪽 사전으로만 그린다. 누르면 cmd_chosen -> main.run_cmd.
## 쪽 사전: title, icon, aside, phone, tabs[{text,cmd,on}], art, map{...}, head, head_sub, stats[{label,value,color}],
##   cards[{id,icon,title,sub,ok,reason,warn,sel,cmd}], cols, rows[{when,text,cmd,cmd_text}], lines[], action{text,cmd,ok,reason}
## 카드 cmd {"detail": [쪽, 인자]}는 세부로 들어가고, {"page": [쪽, 인자]}는 같은 깊이에서 바꾼다(지도 고르기). 나머지는 main으로.

signal cmd_chosen(cmd: Dictionary)
signal page_shown(page_name: String, arg: String)   # 열거나 세부로 들어갈 때(다시 그리기는 빼고)
signal closed

var provider: Callable          # func(name: String, arg: String) -> Dictionary
var tap_through: Callable       # func(at: Vector2) -> bool. 어두운 곳 누름이 다른 칸(도구 줄) 자리면 그쪽이 처리하고 true(판을 닫기만 하지 않게)
var top_inset := 0.0
var bottom_inset := 0.0
var owner_id := ""              # 이 판을 연 단추(아래 바·오른쪽 줄·위 띠)
var is_open := false
var map_view: MapView = null    # 지금 쪽의 지도(지도일 때만, 이동할 때 핀 미끄러짐)
var _map_screen: MapScreen = null   # 쪽 사전에 full이 있으면 판 틀 대신 이것(지도, 2026-12-16)
var _phone: PhoneScreen = null      # 휴대폰(맨 아래 쪽이 phone)이면 판 틀 대신 기기 틀(2026-12-16)
var _stack: Array = []          # [[쪽, 인자], ...] 깊이 2까지
var _page: Dictionary = {}
var _dim: ColorRect
var _panel: PanelContainer
var _back: Button
var _icon: TextureRect
var _badge: PanelContainer
var _crumb: Label
var _title: Label
var _aside: Label
var _tabs: HBoxContainer
var _scroll: ScrollContainer
var _body: VBoxContainer
var _action: Button
var _close_tw: Tween
var _open_tw: Tween   # 여는 움직임(아래에서 40). 그동안 자리가 바뀌면(_layout) 멈추고 새 자리에 둔다
var _head_box: PanelContainer   # 머리띠(초록)
var _x: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_dim = ColorRect.new()
	_dim.color = UiStyle.color("dim_back")   # 판이 뜨면 뒤 장면을 반투명하게 어둡게(깊이 1단 아래)
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			if tap_through.is_valid() and bool(tap_through.call((e as InputEventMouseButton).global_position)):
				return
			close())
	add_child(_dim)
	_panel = PanelContainer.new()
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_panel.add_child(col)
	_head_box = PanelContainer.new()
	col.add_child(_head_box)
	var head := HBoxContainer.new()
	head.custom_minimum_size = Vector2(0, UiStyle.num("board_head_h"))
	head.add_theme_constant_override("separation", 8)
	_head_box.add_child(head)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = Vector2(48, 48)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_icon)
	_badge = UiStyle.chip("", "cream", "ink")   # 그림 아이콘이 없는 쪽(나)은 머리띠 위 크림 글자 동그라미
	_badge.custom_minimum_size = Vector2(48, 48)
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(_badge.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(_badge)
	_back = shape_button("back")
	_back.pressed.connect(back)
	head.add_child(_back)
	var tcol := VBoxContainer.new()
	tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tcol.alignment = BoxContainer.ALIGNMENT_CENTER
	tcol.add_theme_constant_override("separation", 0)
	head.add_child(tcol)
	_crumb = UiStyle.label("", "small", "muted")
	_crumb.autowrap_mode = TextServer.AUTOWRAP_OFF
	tcol.add_child(_crumb)
	_title = UiStyle.label("", "title", "text", true)
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tcol.add_child(_title)
	_aside = UiStyle.label("", "small", "muted")
	_aside.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(_aside)
	_x = UiKit.close_button("card_hi")   # 둥근 바탕 닫기(모든 뜨는 창 같은 모양)
	_x.pressed.connect(close)
	head.add_child(_x)
	var tab_pad := MarginContainer.new()   # 칸 줄도 본문과 같은 여백
	tab_pad.add_theme_constant_override("margin_left", UiStyle.num("margin"))
	tab_pad.add_theme_constant_override("margin_top", 0)
	col.add_child(tab_pad)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	tab_pad.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, UiStyle.num("margin"))   # 카드 폭 688 = 720 − 16×2(한 칸 줄)
	_scroll.add_child(pad)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", UiStyle.num("gap"))
	pad.add_child(_body)
	var foot := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		foot.add_theme_constant_override("margin_" + side, UiStyle.num("margin"))
	col.add_child(foot)
	_action = UiStyle.gold_button("")
	_action.pressed.connect(_on_action)
	foot.add_child(_action)
	resized.connect(_layout)


## [‹] [✕]: 코드로 그리는 단색 도형(글꼴·그림 없음).
static func shape_button(kind: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(88, 88)
	var c := UiStyle.color("text")
	var l1 := Line2D.new()
	l1.width = 4
	l1.default_color = c
	l1.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l1.end_cap_mode = Line2D.LINE_CAP_ROUND
	if kind == "x":
		l1.points = PackedVector2Array([Vector2(32, 32), Vector2(56, 56)])
		var l2 := l1.duplicate() as Line2D
		l2.points = PackedVector2Array([Vector2(56, 32), Vector2(32, 56)])
		b.add_child(l2)
	else:
		l1.points = PackedVector2Array([Vector2(50, 30), Vector2(36, 44), Vector2(50, 58)])
	b.add_child(l1)
	Juice.press(b)
	return b


func _layout() -> void:
	var area := Rect2(0, top_inset, size.x, size.y - top_inset - bottom_inset)
	_dim.position = area.position
	_dim.size = area.size
	var h := minf(float(UiStyle.num("sheet_h")), area.size.y)   # 아래 바 위에 붙는 시트, 높이 한 값
	if _open_tw != null and _open_tw.is_valid():   # 2026-12-17 QA: 여는 트윈이 옛 자리로 되돌려 판이 대화창 밑으로 내려가 겹쳤다
		_open_tw.kill()
		_panel.modulate.a = 1.0
	_open_tw = null
	var pr := PanelStyle.place(area, size.x, h)
	_panel.position = pr.position
	_panel.size = pr.size
	if _map_screen != null:
		_map_screen.position = area.position
		_map_screen.size = area.size
	if _phone != null:   # 휴대폰은 위·아래 바 자리까지 판 전체(세로 화면 높이의 85%로 놓기 때문)
		_phone.position = Vector2.ZERO
		_phone.size = size
		var talk_cut := bottom_inset - float(UiStyle.num("bar_h"))   # 휴대폰 위 안내 대화창 자리(main_moves.fit_board)
		_phone.fit_above(area.end.y if talk_cut > 0.0 else size.y)


## 판을 연다(깊이 1). owner는 초록 테를 칠 단추 아이디.
func open(page_name: String, arg: String = "", owner: String = "") -> void:
	owner_id = owner
	_stack = [[page_name, arg]]
	_show()
	page_shown.emit(page_name, arg)


func open_detail(page_name: String, arg: String = "") -> void:
	if _stack.size() >= 2:
		_stack.pop_back()
	_stack.append([page_name, arg])
	_show()
	page_shown.emit(page_name, arg)


func back() -> void:
	if _stack.size() > 1:
		_stack.pop_back()
		_show()
	else:
		close()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_stack.clear()
	_drop_map()
	if _phone != null:   # 휴대폰은 넣는 움직임(0.18초) 뒤에 숨긴다
		var ph := _phone
		_phone = null
		_close_phone(ph)
	elif _panel.visible and not Juice.reduce_motion:   # 닫기 0.15초(내려가며 흐려짐), 그동안 누름은 받지 않음
		_kill_close()
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_kids_input(false)
		_close_tw = create_tween().set_parallel(true)
		_close_tw.tween_property(_panel, "modulate:a", 0.0, 0.15)
		_close_tw.tween_property(_panel, "position:y", _panel.position.y + 40.0, 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		_close_tw.tween_property(_dim, "modulate:a", 0.0, 0.15)
		_close_tw.chain().tween_callback(func() -> void:
			if not is_open:
				visible = false)
	else:
		visible = false
	owner_id = ""
	closed.emit()


func _kill_close() -> void:
	if _close_tw != null and _close_tw.is_valid():
		_close_tw.kill()
	_close_tw = null


## 닫히는 중에는 판 안 단추가 누름을 받지 않는다(0.15초).
func _set_kids_input(on: bool) -> void:
	var stack: Array = [_panel]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control and n != _panel:
			var c := n as Control
			if not on:
				c.set_meta("mf", c.mouse_filter)
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			elif c.has_meta("mf"):
				c.mouse_filter = int(c.get_meta("mf"))
				c.remove_meta("mf")
		stack.append_array(n.get_children())


func current() -> String:
	return str((_stack[-1] as Array)[0]) if not _stack.is_empty() else ""


func current_arg() -> String:
	return str((_stack[-1] as Array)[1]) if not _stack.is_empty() else ""


## 지금 쪽을 새 값으로 다시 그린다(실행 뒤, 시간이 흘러 값이 바뀔 때).
func refresh() -> void:
	if is_open:
		_show(true)


func _show(keep_scroll: bool = false) -> void:
	var top: Array = _stack[-1]
	_page = provider.call(str(top[0]), str(top[1]))
	var sc := _scroll.scroll_vertical
	var first := not is_open
	if first:   # 닫는 움직임이 남았거나 끝났으면 누름·투명도를 되돌린다
		_kill_close()
		_dim.mouse_filter = Control.MOUSE_FILTER_STOP
		_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		_set_kids_input(true)
		_dim.modulate.a = 1.0
		_panel.modulate.a = 1.0
	is_open = true
	visible = true
	if bool(_page.get("full", false)):   # 판 틀 없이 가득(지도)
		_show_full(first)
		return
	_drop_map()
	if str(_stack[0][0]) == "phone":   # 휴대폰: 기기 틀
		_show_phone(first)
		return
	_drop_phone()
	_dim.visible = true
	_panel.visible = true
	_layout()
	_style_frame()
	_back.visible = _stack.size() > 1
	_icon.texture = UiStyle.icon(str(_page.get("icon", ""))) if _stack.size() == 1 else null
	_icon.visible = _icon.texture != null
	var badge_text := str(_page.get("icon_text", "")) if _stack.size() == 1 and _icon.texture == null else ""
	_badge.visible = badge_text != ""
	if _badge.visible:
		(_badge.get_child(0) as Label).text = badge_text
	_crumb.visible = _stack.size() > 1
	if _stack.size() > 1:
		var parent: Dictionary = provider.call(str(_stack[0][0]), str(_stack[0][1]))
		_crumb.text = str(parent.get("title", ""))
	_title.text = str(_page.get("title", ""))
	_aside.text = str(_page.get("aside", ""))
	_aside.visible = _aside.text != ""
	_fill_tabs(_page.get("tabs", []))
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_fill_body(_page)
	var act: Dictionary = _page.get("action", {})
	_action.get_parent().visible = not act.is_empty()
	_action.text = str(act.get("text", ""))
	_action.modulate.a = 1.0 if bool(act.get("ok", true)) else 0.5
	PanelStyle.recolor(_tabs)
	PanelStyle.recolor(_body)
	if keep_scroll:
		_scroll.set_deferred("scroll_vertical", sc)
	elif first and not Juice.reduce_motion:   # 열기 0.2초 감속, 아래에서 rise(40) 올라옴(넘침 없음)
		var y := _panel.position.y
		_panel.modulate.a = 0.0
		_panel.position.y = y + PanelStyle.n("rise", 40.0)
		var t := create_tween().set_parallel(true)
		_open_tw = t
		t.tween_property(_panel, "modulate:a", 1.0, Juice.cfg("popup_sec", 0.2))
		t.tween_property(_panel, "position:y", y, Juice.cfg("popup_sec", 0.2)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _show_phone(first: bool) -> void:
	_dim.visible = false
	_panel.visible = false
	var fresh := _phone == null
	if fresh:
		_phone = PhoneScreen.new()
		_phone.cmd.connect(_cmd)
		_phone.back_pressed.connect(back)
		_phone.home_pressed.connect(func() -> void:   # 앱이면 홈 화면, 홈이면 닫기
			if _stack.size() > 1:
				_stack = [_stack[0]]
				_show()
			else:
				close())
		_phone.close_pressed.connect(close)
		add_child(_phone)
		_layout()
	_phone.show_page(_page, _stack.size(), fresh)


func _drop_phone() -> void:
	if _phone != null:
		_phone.queue_free()
		_phone = null


func _close_phone(ph: PhoneScreen) -> void:
	ph.propagate_call("set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])   # 넣는 0.18초 동안 아래 홈 칸 누름을 먹지 않게
	await ph.play_out()
	ph.queue_free()
	if not is_open:
		visible = false


func _show_full(first: bool) -> void:
	_drop_phone()
	_dim.visible = false
	_panel.visible = false
	if _map_screen == null:
		_map_screen = MapScreen.new()
		_map_screen.cmd.connect(_cmd)
		_map_screen.close_pressed.connect(close)
		add_child(_map_screen)
		_layout()
	_map_screen.show_page(_page)
	map_view = _map_screen.map_view
	Toast.clear()
	Toast.sink = _map_screen.say   # 지도에서는 토스트 없이 시트가 말한다
	if first and not Juice.reduce_motion:
		_map_screen.modulate.a = 0.0
		create_tween().tween_property(_map_screen, "modulate:a", 1.0, Juice.cfg("popup_sec", 0.2))


## 지도에서 이동할 때: 지도를 맞추고 핀을 미끄러뜨린다(지도가 아니면 바로 끝).
func slide_to(to: String) -> void:
	if _map_screen != null:
		await _map_screen.slide_to(to)


func _drop_map() -> void:
	Toast.sink = Callable()
	if _map_screen != null:
		_map_screen.queue_free()
		_map_screen = null
	map_view = null


func _fill_tabs(tabs: Array) -> void:
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	_tabs.get_parent().visible = tabs.size() > 1   # 칸이 하나뿐이면 탭 줄 숨김
	for t in tabs:
		var td: Dictionary = t
		var b := UiStyle.tab(str(td["text"]), bool(td.get("on", false)))
		b.pressed.connect(func() -> void: _cmd(td.get("cmd", {})))
		_tabs.add_child(b)


func _fill_body(pg: Dictionary) -> void:
	BoardParts.fill_body(_body, pg, _cmd)


func _cmd(cmd: Dictionary) -> void:
	if cmd.is_empty():
		return
	if cmd.has("detail"):
		open_detail(str(cmd["detail"][0]), str(cmd["detail"][1]))
	elif cmd.has("page"):
		_stack[-1] = [str(cmd["page"][0]), str(cmd["page"][1])]
		_show(true)
	else:
		cmd_chosen.emit(cmd)


func _on_action() -> void:
	var act: Dictionary = _page.get("action", {})
	if not bool(act.get("ok", true)):
		Juice.deny(_action)
		Toast.show_text(str(act.get("reason", "")))
		return
	_cmd(act.get("cmd", {}))


## 실행한 자리(금빛 단추)에서 돈이 튀어 오른다. 판 안 글자(값 칸)를 가리지 않게 단추 바로 위 빈 줄에서 시작하고,
## 내용이 단추 가까이까지 내려와 있으면 단추 위에서(단추 글자는 그동안 비움). 금빛 단추가 없는 쪽이면 제목 줄 오른쪽.
func pop_money(delta: int) -> void:
	var origin := get_global_rect().position
	if not _action.is_visible_in_tree():
		Juice.money_pop(self, delta, _panel.position + Vector2(_panel.size.x * 0.5, 24))
		return
	var btn := Rect2(_action.get_global_rect().position - origin, _action.size)
	var content_end := _body.get_global_rect().end.y - origin.y
	var free := btn.position.y - content_end - float(UiStyle.num("margin"))
	var rise := Juice.cfg("money_float_rise", 90)
	if free >= rise + float(UiStyle.fsize("pop")) * 1.4:
		Juice.money_pop(self, delta, Vector2(btn.get_center().x, btn.position.y - float(UiStyle.fsize("pop")) * 1.3))
		return
	var keep := _action.text   # 빈 줄이 모자람: 단추 안에서 튄다(단추 글을 잠깐 비우고, 글색은 단추 위에서 읽히는 글자색)
	_action.text = ""
	Juice.float_text(self, ("+" if delta > 0 else Fmt.MINUS) + UiStyle.short_money(absi(delta)), Vector2(btn.get_center().x, btn.position.y + 10.0), UiStyle.color("gold_text"), UiStyle.fsize("pop"), 0.0)
	await get_tree().create_timer(Juice.cfg("money_float_sec", 0.8)).timeout
	if _action.text == "":
		_action.text = keep


## 판 바탕과 머리띠 모양(PanelStyle 한 벌).
func _style_frame() -> void:
	_panel.add_theme_stylebox_override("panel", PanelStyle.frame_box())
	_head_box.add_theme_stylebox_override("panel", PanelStyle.band_box(PanelStyle.n("head_left", 16.0)))
	PanelStyle.paint_head([_title, _crumb, _aside], _x)
	PanelStyle.paint_head([], _back)
	_dim.color = Color(UiStyle.color("page"), PanelStyle.n("dim", 0.55))
