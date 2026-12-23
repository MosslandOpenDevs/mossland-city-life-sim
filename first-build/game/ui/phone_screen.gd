class_name PhoneScreen
extends Control
## 모스폰 기기(2026-12-16 사용자 "휴대폰 자체를 이미지로"). 코드로 그리던 틀 대신 assets/art/phone/device_half.png(바깥·화면 투명)를
## 세로 화면 높이의 85%로 가운데에 놓고, 화면 내용은 device.json의 half.screen 사각형(배율 맞춰)에 정확히 맞춘다. 배경화면 없음(단색 phone_screen).
## 화면 안: 상태 줄(도시 시각 | 카메라 점 자리 비움 | 날씨·신호·배터리), 홈 화면(위젯, 4열 앱 격자, 아래 고정 줄), 앱 화면(‹ + 이름, 본문), 맨 아래 홈 막대.
## 기기 그림은 내용 위에 얹혀(누름은 통과) 화면 모서리 둥근 바깥을 가린다 = 내용이 틀 밖으로 안 나온다. 뒤 장면은 어둡게, 휴대폰 밖 누름은 닫힘.
## 홈 위 오른쪽에 종(새 소식 숫자) -> 알림 목록(ui/phone_notice.gd, 위에서 내려오되 화면 사각형 안).
## 닫기 동그라미(이름 Close)는 기기 화면 안 오른쪽 아래(홈 막대 줄). 2026-12-17 QA: 기기 아래 가운데에 두니 아래 바 칸처럼 보였다.
## 휴대폰 위에 안내 대화창이 뜨면 기기를 그 위까지 줄인다(fit_above, 배율만: 안쪽 배치는 그대로).
## 움직임: 꺼냄 0.22초(아래 120에서 제자리, 투명 0->1), 넣음 0.18초, 앱 열기 0.16초(투명도만), 출렁임 없음.

signal cmd(c: Dictionary)
signal back_pressed
signal home_pressed
signal close_pressed

const DEVICE_ART := "res://assets/art/phone/device_half.png"
const ART_SIZE := Vector2(565, 1140)           # device.json half.size
const ART_SCREEN := Rect2(28, 20, 507, 1100)   # device.json half.screen (x, y, w, h)
const ART_RADIUS := 37.0
const HEIGHT_PCT := 0.85                       # 세로 화면 높이 대비 기기 높이
const STATUS_H := 52.0
const DOCK_H := 128.0
const BAR_H := 88.0          # 홈 막대 누름 칸
const ICON := 92.0
const BADGE := "#FF5B5B"

var _dim: ColorRect
var _group: Control    # 기기+닫기(꺼내고 넣는 움직임이 한꺼번에)
var _device: Control
var _frame: TextureRect
var _screen: Control
var _home: VBoxContainer
var _app: PanelContainer
var _app_title: Label
var _back: Button
var _tabs: HBoxContainer
var _scroll: ScrollContainer
var _body: VBoxContainer
var _status_time: Label
var _status_icon: TextureRect
var _depth := 0
var _bell: Button
var _notice: PhoneNotice
var _close: Button
var _unread := 0
var _limit_y := -1.0   # 기기 아래 끝이 넘지 않을 선(-1이면 제한 없음)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1   # 위 상태·아래 바(z 0)까지 덮는다. 대화창·토스트(home_frame)는 z 2로 그 위
	_dim = ColorRect.new()
	_dim.color = UiStyle.color("phone_dim")
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_on_dim())
	add_child(_dim)
	_group = Control.new()
	_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_group)
	_device = Control.new()
	_group.add_child(_device)   # 기기 몸통 누름은 막고(뒤 어두운 곳만 닫기), 아래 단추는 화면 안에서만 받는다
	var bg := Panel.new()
	bg.name = "screen_bg"
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(bg)
	_screen = Control.new()
	_screen.clip_contents = true
	_device.add_child(_screen)
	_home = VBoxContainer.new()
	_home.add_theme_constant_override("separation", 0)
	_screen.add_child(_home)
	_app = PanelContainer.new()
	_app.add_theme_stylebox_override("panel", PhoneParts.flat(UiStyle.color("phone_screen"), 0))
	_screen.add_child(_app)
	_build_app()
	_bell = PhoneParts.bell_button(0)
	_bell.pressed.connect(_toggle_notice)
	_screen.add_child(_bell)
	_notice = PhoneNotice.new()
	_notice.cmd.connect(_emit)
	_screen.add_child(_notice)
	_build_status()
	_build_home_bar()
	_frame = TextureRect.new()   # 내용 위에(누름 통과): 화면 모서리 바깥 가림
	_frame.texture = load(DEVICE_ART) as Texture2D
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(_frame)
	_close = PhoneParts.close_button()
	_close.pressed.connect(func() -> void: close_pressed.emit())
	_screen.add_child(_close)   # 화면 안 오른쪽 아래(홈 막대 줄, 앱 본문은 아래 여백 BAR_H라 겹치지 않음)
	resized.connect(_layout)


func _layout() -> void:
	_dim.size = size
	var dh := roundf(size.y * HEIGHT_PCT)
	var k := dh / ART_SIZE.y                       # 그림 배율
	var dw := roundf(ART_SIZE.x * k)
	var top := roundf(size.y * 0.04)
	_group.size = size
	_device.position = Vector2(roundf((size.x - dw) * 0.5), top)
	_device.size = Vector2(dw, dh)
	_frame.size = _device.size
	var sp := Vector2(roundf(ART_SCREEN.position.x * k), roundf(ART_SCREEN.position.y * k))
	var inner := Vector2(roundf(ART_SCREEN.size.x * k), roundf(ART_SCREEN.size.y * k))
	var bg: Panel = _device.get_node("screen_bg")
	bg.position = sp
	bg.size = inner
	bg.add_theme_stylebox_override("panel", PhoneParts.flat(UiStyle.color("phone_screen"), int(ART_RADIUS * k)))
	_screen.position = sp
	_screen.size = inner
	for c in [_home, _app]:
		(c as Control).position = Vector2.ZERO
		(c as Control).size = inner
	(_screen.get_node("status") as Control).size = Vector2(inner.x, STATUS_H)
	var bar: Control = _screen.get_node("home_bar")
	bar.size = Vector2(inner.x, BAR_H)
	bar.position = Vector2(0, inner.y - BAR_H + 24)
	_bell.position = Vector2(inner.x - 20.0 - 72.0, 40)   # 동그라미 오른쪽 끝이 위젯 오른쪽(20)에
	_notice.fit(inner)
	var hit := _close.custom_minimum_size.y
	_close.position = Vector2(inner.x - hit - 8.0, inner.y - hit - 4.0)
	_apply_limit(top, dh)


## 기기 아래 끝이 limit_y(이 칸 좌표)를 넘지 않게 기기·닫기를 함께 줄인다(위 가운데 기준). 넘지 않으면 원래 크기.
func fit_above(limit_y: float) -> void:
	_limit_y = limit_y
	if _device != null and size.y > 0.0:
		_apply_limit(roundf(size.y * 0.04), roundf(size.y * HEIGHT_PCT))


func _apply_limit(top: float, dh: float) -> void:
	var f := 1.0
	if _limit_y > 0.0 and top + dh > _limit_y - 12.0:
		f = maxf(0.5, (_limit_y - 12.0 - top) / dh)
	_group.pivot_offset = Vector2(size.x * 0.5, top)
	_group.scale = Vector2(f, f)


# ---- 상태 줄: 시각 | 가운데는 기기 그림의 카메라 점 자리(비움) | 날씨 · 신호 · 배터리(장식) ----
func _build_status() -> void:
	var st := Control.new()
	st.name = "status"
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(st)
	_status_time = PhoneParts.label("", 22, Color.WHITE, true)
	_status_time.position = Vector2(34, 12)
	st.add_child(_status_time)
	_status_icon = TextureRect.new()
	_status_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_status_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_status_icon.size = Vector2(28, 28)
	_status_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st.add_child(_status_icon)
	st.draw.connect(func() -> void:
		var w := st.size.x
		_status_icon.position = Vector2(w - 150, 12)
		for i in 4:   # 신호 막대
			var bh := 6.0 + i * 4.0
			st.draw_rect(Rect2(w - 112 + i * 7, 34 - bh, 5, bh), Color.WHITE)
		var b := Rect2(w - 76, 17, 36, 18)   # 배터리
		st.draw_rect(b, Color.WHITE, false, 2.0)
		st.draw_rect(Rect2(b.end.x, 22, 3, 8), Color.WHITE)
		st.draw_rect(Rect2(b.position + Vector2(3, 3), Vector2(24, 12)), Color.WHITE))


func _build_home_bar() -> void:
	var bar := Button.new()
	bar.name = "home_bar"
	bar.flat = true
	bar.focus_mode = Control.FOCUS_NONE
	for k in ["normal", "hover", "pressed", "focus"]:
		bar.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	bar.pressed.connect(func() -> void:
		if _notice.is_open:   # 알림 목록이 열려 있으면 먼저 그것을 올림
			_notice.close()
		else:
			home_pressed.emit())
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(bar.size.x * 0.5 - 70, bar.size.y * 0.5 - 16, 140, 8), Color(1, 1, 1, 0.85)))
	_screen.add_child(bar)


# ---- 앱 화면: 머리(‹ + 이름), 칸 줄, 본문 ----
func _build_app() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_app.add_child(col)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, STATUS_H)
	col.add_child(gap)
	var head := HBoxContainer.new()
	head.custom_minimum_size = Vector2(0, 88)
	head.add_theme_constant_override("separation", 4)
	col.add_child(head)
	_back = Board.shape_button("back")
	_back.pressed.connect(func() -> void: back_pressed.emit())
	head.add_child(_back)
	_app_title = PhoneParts.label("", 30, Color.WHITE, true)
	_app_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_app_title)
	var tab_pad := MarginContainer.new()
	tab_pad.add_theme_constant_override("margin_left", 20)
	tab_pad.add_theme_constant_override("margin_bottom", 8)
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
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 20)
	pad.add_theme_constant_override("margin_bottom", int(BAR_H))
	_scroll.add_child(pad)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	pad.add_child(_body)


## 쪽 하나를 보인다. depth: 1 홈 화면, 2 앱, 3 앱 안 세부. first면 꺼내는 움직임.
func show_page(pg: Dictionary, depth: int, first: bool) -> void:
	var was := _depth
	_depth = depth
	_status_time.text = Clock.hhmm(Clock.now())
	_status_icon.texture = UiStyle.icon("weather_" + Game.weather())
	(_screen.get_node("status") as Control).queue_redraw()
	var home := bool(pg.get("phone_home", false))
	_home.visible = home
	_app.visible = not home
	_bell.visible = home
	if not home and _notice.is_open:
		_notice.close()
	if home:
		_unread = int(pg.get("unread", 0))
		PhoneParts.set_bell(_bell, _unread)
		_fill_home(pg)
	else:
		_fill_app(pg)
		if was != depth and not first and not Juice.reduce_motion:
			_app.modulate.a = 0.0   # 크기 변화 없이 투명도만(2026-12-16 UI 점검 회의)
			create_tween().tween_property(_app, "modulate:a", 1.0, 0.16)
	if first:
		_play_in()


func _play_in() -> void:
	if Juice.reduce_motion:
		return
	_dim.modulate.a = 0.0
	_group.modulate.a = 0.0
	_group.position.y = 120.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_dim, "modulate:a", 1.0, 0.22)
	t.tween_property(_group, "modulate:a", 1.0, 0.22)
	t.tween_property(_group, "position:y", 0.0, 0.22)


## 넣기(0.18초, 가속). 끝나면 돌아온다.
func play_out() -> void:
	if Juice.reduce_motion:
		return
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(_dim, "modulate:a", 0.0, 0.18)
	t.tween_property(_group, "modulate:a", 0.0, 0.18)
	t.tween_property(_group, "position:y", 120.0, 0.18)
	await t.finished


func _emit(c: Dictionary) -> void:
	if c.has("phone_notices"):   # 시계 위젯: 종과 같은 알림 목록
		_toggle_notice()
		return
	cmd.emit(c)


## 종·위젯: 알림 목록을 내리고, 내릴 때 읽음 처리(Game.read_notices, 소식 앱 열 때 main이 하던 것과 같음)해서
## 종 숫자·위젯 줄을 0으로 맞춘다. 홈 쪽 새로고침은 cmd {"notices_read"}로 main에 알린다.
func _toggle_notice() -> void:
	if _notice.is_open:
		_notice.close()
		return
	_notice.open()
	if int(Game.state.get("unread", 0)) > 0:
		Game.read_notices()
		cmd.emit({"notices_read": true})
	_unread = 0
	PhoneParts.set_bell(_bell, 0)
	var sm := _home.find_child("summary", true, false) as Label
	if sm != null:
		sm.text = PagesPhone.summary(0)


func _on_dim() -> void:
	if _notice.is_open:
		_notice.close()
	else:
		close_pressed.emit()


func _clear(c: Node) -> void:
	for k in c.get_children():
		c.remove_child(k)
		k.queue_free()


# ---- 홈 화면 ----
func _fill_home(pg: Dictionary) -> void:
	_clear(_home)
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, STATUS_H + 76)   # 아래 종 줄(종 동그라미 56)이 들어갈 자리
	_home.add_child(top)
	_home.add_child(_center(PhoneParts.widget(pg.get("widget", {}), _emit)))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 28)
	_home.add_child(gap)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	for a in pg.get("apps", []):
		grid.add_child(PhoneParts.app_cell(a, true, _emit))
	_home.add_child(_left(grid))   # 앱 격자 4칸, 왼쪽 위부터 채움(진짜 휴대폰처럼, 2026-12-16 UI 점검 회의 나-6)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(fill)
	var dock_apps: Array = pg.get("dock", [])
	if dock_apps.is_empty():   # 독 자리 없음(소식 앱은 종 알림 목록으로 옮김)
		var bottom0 := Control.new()
		bottom0.custom_minimum_size = Vector2(0, BAR_H - 20)
		_home.add_child(bottom0)
		return
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 0)
	row.custom_minimum_size = Vector2(0, DOCK_H)
	for a in dock_apps:
		row.add_child(PhoneParts.app_cell(a, false, _emit))
	if dock_apps.size() >= 2:   # 독 바탕은 앱이 둘 이상일 때만, 아이콘 폭만큼
		var dock := PanelContainer.new()
		dock.add_theme_stylebox_override("panel", PhoneParts.flat(PhoneParts.scrim(), 28))
		dock.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		dock.add_child(row)
		_home.add_child(_left(dock))
	else:
		_home.add_child(_left(row))
	var bottom := Control.new()
	bottom.custom_minimum_size = Vector2(0, BAR_H - 20)
	_home.add_child(bottom)


## 왼쪽 여백 14(화면 안쪽 484 = 14 + 114×4 + 14)에 붙임.
func _left(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	m.add_child(c)
	return m


func _center(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.add_child(c)
	return cc


# ---- 앱 화면 본문 ----
func _fill_app(pg: Dictionary) -> void:
	_app_title.text = str(pg.get("title", ""))
	_clear(_tabs)
	var tabs: Array = pg.get("tabs", [])
	_tabs.get_parent().visible = tabs.size() > 1
	for td in tabs:
		var d: Dictionary = td
		var b := UiStyle.button(str(d["text"]), "small")
		b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.color("moss") if bool(d.get("on", false)) else UiStyle.color("card_hi"), Color.TRANSPARENT, 999, 0, 12))
		b.pressed.connect(func() -> void: cmd.emit(d.get("cmd", {})))
		_tabs.add_child(b)
	_clear(_body)
	if pg.has("news"):
		for r in pg["news"]:
			_body.add_child(PhoneParts.news_row(r, _emit))
	else:
		var one := pg.duplicate()
		one["cols"] = 1   # 휴대폰 안은 한 줄에 하나(배달·알바 앱처럼)
		BoardParts.fill_body(_body, one, func(c: Dictionary) -> void: cmd.emit(c))
	var act: Dictionary = pg.get("action", {})
	if not act.is_empty():
		var g := UiStyle.gold_button(str(act.get("text", "")))
		g.modulate.a = 1.0 if bool(act.get("ok", true)) else 0.5
		g.pressed.connect(func() -> void:
			if not bool(act.get("ok", true)):
				Juice.deny(g)
				Toast.show_text(str(act.get("reason", "")))
				return
			cmd.emit(act.get("cmd", {})))
		_body.add_child(g)
	_scroll.scroll_vertical = 0


