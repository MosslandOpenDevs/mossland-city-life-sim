class_name Page
extends Control
## 화면 위에 덮는 한 장(목록·모스폰 앱 등). 머리줄([‹ 뒤로] + 제목)과 스크롤 본문.
## 닫아도 지우지 않고 숨겨 두면 다시 열 때 스크롤 위치와 필터가 그대로 남는다.

var body: VBoxContainer
var scroll: DragScroll
var title_label: Label
var top_bar: VBoxContainer   ## 머리줄 아래 고정 칸(필터 등)
var foot: VBoxContainer      ## 맨 아래 고정 칸(확인 단추 등). 넣을 때만 보인다
var _outer: VBoxContainer


func _init(title: String = "") -> void:
	UiKit.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	add_child(UiKit.fill(bg))
	var outer := UiKit.vbox(0)
	add_child(UiKit.fill(outer))
	var head := PanelContainer.new()
	var hs := UiKit.box(UiKit.HEAD_BG, UiKit.BORDER, 0, 0, 12)
	hs.border_width_bottom = 2
	head.add_theme_stylebox_override("panel", hs)
	var hh := UiKit.hbox()
	var back := UiKit.button("‹ 뒤로", "flat", UiKit.BTN_H)
	back.custom_minimum_size.x = 150
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		back.add_theme_color_override(c, UiKit.HEAD_TEXT)
	back.pressed.connect(func() -> void: App.me.pop(self))
	hh.add_child(back)
	title_label = UiKit.label(title, UiKit.FS_TITLE, UiKit.HEAD_TEXT, false)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hh.add_child(title_label)
	head.add_child(hh)
	outer.add_child(head)
	var tm := MarginContainer.new()
	for side: String in ["left", "right"]:
		tm.add_theme_constant_override("margin_" + side, 20)
	tm.add_theme_constant_override("margin_top", 12)
	top_bar = UiKit.vbox()
	tm.add_child(top_bar)
	outer.add_child(tm)
	scroll = DragScroll.new()   # 단추 위에서 끌어도 스크롤(휴대폰)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 20)
	body = UiKit.vbox(14)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(body)
	scroll.add_child(m)
	outer.add_child(scroll)
	_outer = outer


## 맨 아래에 고정되는 칸을 만든다(스크롤과 상관없이 늘 보임).
func make_foot() -> VBoxContainer:
	if foot != null:
		return foot
	assert(tab_id == "", "탭 장에는 아래 고정 칸을 두지 않는다")
	var band := PanelContainer.new()
	var st := UiKit.box(UiKit.CARD, UiKit.BORDER, 0, 0, 20)
	st.border_width_top = 2
	st.content_margin_bottom += WebEnv.safe_bottom()
	band.add_theme_stylebox_override("panel", st)
	foot = UiKit.vbox(12)
	band.add_child(foot)
	_outer.add_child(band)
	return foot


## 하단 5탭 띠를 붙인다(탭 장: 지도·일·돈·사람). 탭 띠는 늘 맨 아래.
var tab_band: Control = null
var tab_id := ""


func use_tab(id: String) -> void:
	tab_id = id
	paint_tab()


func paint_tab() -> void:
	if tab_id == "":
		return
	if tab_band != null:
		tab_band.queue_free()
	tab_band = NavTabs.make(tab_id)
	_outer.add_child(tab_band)


## 다시 보일 때마다 부른다. 자식 화면이 내용을 채운다.
func refresh() -> void:
	pass


## 본문을 다시 채우되 스크롤 위치는 지킨다.
func rebuild_keep_scroll(fill_fn: Callable) -> void:
	var y := scroll.scroll_vertical
	UiKit.clear(body)
	fill_fn.call()
	await get_tree().process_frame
	scroll.scroll_vertical = y
