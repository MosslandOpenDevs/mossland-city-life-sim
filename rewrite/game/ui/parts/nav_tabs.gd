class_name NavTabs
## 하단 고정 5탭 = 모스폰(SCREEN_PLAN 10·12, 2026-12-21 단순화). 지금 · 지도 · 일 · 돈 · 사람 자리 고정.
## 첫날은 지금·지도·일 3개만 보이고, 돈(첫 계약)·사람(첫 단골)은 열릴 때 나타난다. 잠긴 자리는 비우지 않고 흐린 글자 + 작은 자물쇠 선 아이콘(코드로 그림)으로 보이며,
## 누르면 열리는 조건 한 줄을 띄운다(main_ui.json lock). 열리는 순간 자물쇠가 풀려 사라진다(연출 끄기면 바로 사라짐).
## 꼬리표는 두 가지: 숫자(처리할 일)와 점(읽을 소식). 1편에는 사람 탭의 새 소식 점만 있다.
## 메인(PlayScreen)과 탭 장(Page)이 같은 띠를 만든다. 누르면 App.go_tab.


static func tabs() -> Array:
	return Db.file("main_ui")["tabs"]


## 꼬리표. 숫자(처리할 일)가 점(읽을 소식)보다 앞선다.
##   사람 탭: 읽지 않은 기록이 있으면 점.
##   일 탭(2편): 지금 승진 신청이 가능하면 숫자 1, 정규직 기능이 열린 뒤 처음 열기 전까지 점.
static func badge(id: String) -> String:
	var s := Game.state
	if s == null:
		return ""
	if id == "work" and Career.open(s):
		if Career.can_promote(s):
			return " 1"
		if Career.tip_pending(s):
			return " •"
	if id == "people" and PlaceMenu.tab_open(s, "people") and s.records.size() > s.news_seen:
		return " •"
	return ""


## 꼬리표만 다시 단다(단추는 그대로 두어 누르는 중인 단추가 사라지지 않게).
static func update(band: Control) -> void:
	for t: Array in tabs():
		var b := band.find_child("Tab_" + str(t[0]), true, false) as Button
		if b != null:
			b.text = str(t[1]) + badge(str(t[0]))
			_lock(b, str(t[0]))


## 잠긴 탭: 흐린 글자 + 자물쇠. 눌러도 탭은 열리지 않고 조건 한 줄만 띄운다(disabled 단추의 gui_input으로 받는다).
static func _lock(b: Button, id: String) -> void:
	var open := Game.state == null or PlaceMenu.tab_open(Game.state, id)
	b.disabled = not open
	b.modulate.a = 1.0
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.focus_mode = Control.FOCUS_ALL if open else Control.FOCUS_NONE
	var mark := b.get_node_or_null("LockMark") as LockMark
	if open:
		if mark != null and not mark.has_meta("leaving"):
			_unlock(mark)
		return
	if mark == null:
		mark = LockMark.new()
		mark.name = "LockMark"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var half := float(b.get_theme_font_size("font_size")) * b.text.length() * 0.5
		mark.anchor_left = 0.5
		mark.anchor_right = 0.5
		mark.anchor_top = 0.5
		mark.anchor_bottom = 0.5
		mark.offset_left = -half - 30.0
		mark.offset_right = mark.offset_left + 22.0
		mark.offset_top = -13.0
		mark.offset_bottom = 13.0
		mark.color = UiKit.SUB
		b.add_child(mark)
	if not b.has_meta("lock_wired"):
		b.set_meta("lock_wired", true)
		b.gui_input.connect(func(e: InputEvent) -> void:
			if b.disabled and e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
				_hint(b, id))


## 열리는 순간: 자물쇠가 풀려(걸쇠가 올라감) 사라진다. 연출을 끄면 바로 사라진다.
static func _unlock(mark: LockMark) -> void:
	mark.set_meta("leaving", true)
	if not Motion.moving():
		mark.queue_free()
		return
	var sec := Motion.val("unlock", "sec")
	var t := Motion.tween_for(mark, "unlock")
	t.tween_method(func(v: float) -> void: mark.open = v, 0.0, 1.0, sec * 0.5)
	t.tween_property(mark, "modulate:a", 0.0, sec * 0.5)
	t.tween_callback(mark.queue_free)


## 조건 한 줄(누른 탭 바로 위에 잠깐). 정보라서 연출을 꺼도 뜨고, 새로 누르면 앞의 것을 바꾼다.
static func _hint(b: Button, id: String) -> void:
	var app := App.me
	if app == null or app.fx == null:
		return
	var lock: Dictionary = Db.file("main_ui").get("lock", {})
	var text := str(lock.get("hint", {}).get(id, ""))
	if text == "":
		return
	var old := app.fx.get_node_or_null("LockHint")
	if old != null:
		old.free()
	var p := PanelContainer.new()
	p.name = "LockHint"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiKit.box(UiKit.CARD, UiKit.BORDER, 2, 12, 14))
	var l := UiKit.label(text, UiKit.FS_BODY, UiKit.TEXT, false)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	app.fx.add_child(p)
	var sz := p.get_combined_minimum_size()
	var r := b.get_global_rect()
	p.size = sz
	var m := 24.0   # 화면 좌우 여백 선
	var x := clampf(r.get_center().x - sz.x / 2.0, m, maxf(m, app.fx.size.x - sz.x - m))
	p.position = Vector2(x, r.position.y - sz.y - 8.0)   # 누른 탭 바로 위(탭 띠 밖)에 작은 말풍선으로. 탭 글자를 가리지 않는다
	var sec := float(lock.get("hint_sec", 1.8))
	b.get_tree().create_timer(sec).timeout.connect(p.queue_free)   # 지워진 안내에는 자동으로 끊긴다


## 작은 자물쇠 선 아이콘(코드로 그림, 이모지 아님). open 0 = 잠김, 1 = 걸쇠가 위로 풀림.
class LockMark extends Control:
	var color := Color.GRAY
	var open := 0.0:
		set(v):
			open = v
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var body := Rect2(1.0, h * 0.46, w - 2.0, h * 0.54 - 1.0)
		draw_rect(body, color, false, 2.0)
		var lift := open * h * 0.2
		var cx := w * 0.5
		var r := w * 0.28
		var top := h * 0.46 - lift
		draw_line(Vector2(cx - r, h * 0.46), Vector2(cx - r, top), color, 2.0)
		draw_line(Vector2(cx + r, h * 0.46 - (lift if open >= 0.5 else 0.0)), Vector2(cx + r, top), color, 2.0)
		draw_arc(Vector2(cx, top), r, PI, TAU, 12, color, 2.0)
		draw_circle(Vector2(cx, h * 0.73), 1.8, color)


static func make(active: String) -> PanelContainer:
	var band := PanelContainer.new()
	band.name = "NavBand"
	var st := UiKit.box(UiKit.BAND, UiKit.BORDER, 0, 0, 10)
	st.border_width_top = 2
	st.content_margin_top = 6
	st.content_margin_bottom = 6 + WebEnv.safe_bottom()   # 아이폰 홈 막대 등에 가리지 않게
	band.add_theme_stylebox_override("panel", st)
	var h := UiKit.hbox(4)
	band.add_child(h)
	for t: Array in tabs():
		var id := str(t[0])
		var on := id == active
		var b := UiKit.expand(UiKit.button(str(t[1]) + badge(id), "nav", UiKit.BTN_H + 8, UiKit.FS_NUM)) as Button
		b.name = "Tab_" + id
		if on:
			b.add_theme_font_override("font", UiKit.bold())
			for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
				b.add_theme_color_override(c, UiKit.TEXT)
			var line := ColorRect.new()   # 지금 탭 표시: 위쪽 선 + 굵은 글(금색은 보상에만 쓴다, 단순화)
			line.color = UiKit.TEXT
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.anchor_right = 1.0
			line.offset_left = 24
			line.offset_right = -24
			line.offset_bottom = 4
			b.add_child(line)
		b.pressed.connect(func() -> void: App.me.go_tab(id))
		_lock(b, id)
		h.add_child(b)
	return band
