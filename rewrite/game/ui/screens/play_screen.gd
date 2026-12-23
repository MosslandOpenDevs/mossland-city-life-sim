class_name PlayScreen
extends Control
## 메인 B(SCREEN_PLAN 12, 2026-12-21 단순화). 위에서 아래로 상단 · 무대 · 띠 · 목표 · 행동칸 · 탭.
## 간격·높이는 data/main_ui.json의 layout(8 단위, 2026-12-21 UI 간격 검토). 행동칸은 쓰는 줄 수만큼만 차지하고,
## 남는 높이는 모두 무대가 갖는다(그림은 1:1 정사각, 밖은 장면 색으로 잇는다).
## 누를 곳은 첫날 10(나·?·인물·띠·행동 3·탭 3), 최대 15. 금색은 쓰지 않고 보상 반응에만 쓴다.
## 계산은 하지 않고 Game.state와 PlaceMenu·Goal·Helper 결과만 그린다.


var hud := PlayHud.new()
var stage: StageBox
var band_btn: Button
var band_label: Label
var goal_label: Label
var goal_side: Label
var goal_bar: StatBar
var act_box: VBoxContainer
var tab_band: Control
var _catcher: Control = null   ## 재생 중 누름을 넘기기로만 쓰는 막


func _ready() -> void:
	var outer := UiKit.vbox(0)
	add_child(UiKit.fill(outer))
	var top_pad := MarginContainer.new()
	for side: String in ["left", "right"]:
		top_pad.add_theme_constant_override("margin_" + side, int(lay("margin")))
	top_pad.add_child(hud.build_top())
	outer.add_child(top_pad)
	stage = StageBox.new()
	outer.add_child(stage)
	hud.below_ref = stage.place_plate   # 변화량 글은 장소 이름표 아래에서 뜬다(5편 테스트 하4: 이름표와 겹침)
	outer.add_child(_build_band())
	outer.add_child(_build_goal())
	act_box = UiKit.vbox(int(lay("cell_gap")))
	act_box.name = "Actions"
	var act_pad := MarginContainer.new()
	for side: String in ["left", "right"]:
		act_pad.add_theme_constant_override("margin_" + side, int(lay("margin")))
	act_pad.add_theme_constant_override("margin_top", int(lay("act_top")))
	act_pad.add_theme_constant_override("margin_bottom", int(lay("act_bottom")))
	act_pad.add_child(act_box)
	outer.add_child(act_pad)
	tab_band = NavTabs.make("now")
	outer.add_child(tab_band)
	hud.help_btn.pressed.connect(_on_help)
	Game.changed.connect(refresh)
	refresh()


## 띠: 대사·소식·경고 한 줄. 전체를 누르면 기록.
## 간격 값 하나(data/main_ui.json layout).
static func lay(k: String) -> Variant:
	return (Db.file("main_ui")["layout"] as Dictionary)[k]


func _build_band() -> Control:
	var h := int(lay("band_h"))
	band_btn = UiKit.button("", "flat", h)
	band_btn.name = "BandBtn"
	band_btn.custom_minimum_size.y = h
	band_btn.add_theme_stylebox_override("normal", UiKit.box(UiKit.CARD, Color.TRANSPARENT, 0, 0, 14))
	band_label = UiKit.label("", UiKit.FS_SMALL, UiKit.TEXT, false)
	band_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	band_label.clip_text = true
	band_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.fill(band_label)
	band_label.offset_left = int(lay("margin"))
	band_label.offset_right = -int(lay("margin"))
	band_btn.add_child(band_label)
	band_btn.pressed.connect(func() -> void: App.me.open("records"))
	return band_btn


## 목표 한 줄: '첫 방까지 n만 원' · 진행 막대 · 남은 기간. 읽기 전용.
func _build_goal() -> Control:
	var v := UiKit.vbox(int(lay("goal_gap")))
	v.name = "Goal"
	var m := MarginContainer.new()
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, int(lay("margin")))
	m.add_theme_constant_override("margin_top", int(lay("goal_pad_top")))
	var h := UiKit.hbox(16)
	goal_label = UiKit.label("", UiKit.FS_SMALL, UiKit.TEXT, false)
	goal_label.name = "GoalText"
	goal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_side = UiKit.label("", UiKit.FS_SMALL, UiKit.SUB, false)
	h.add_child(goal_label)
	h.add_child(goal_side)
	v.add_child(h)
	goal_bar = StatBar.new()
	goal_bar.custom_minimum_size.y = UiKit.BAR_H
	v.add_child(goal_bar)
	m.add_child(v)
	return m


func refresh() -> void:
	var s := Game.state
	if s == null or not s.ended.is_empty():   # 7편: 끝난 인생은 곧 결말 화면으로 바뀐다
		return
	hud.refresh(s)
	stage.refresh(s)
	var b := PlaceMenu.band(s)
	band_label.text = str(b["text"])
	band_label.add_theme_color_override("font_color", UiKit.WARN if ["warn", "expire"].has(str(b["kind"])) else UiKit.TEXT)
	goal_label.text = Goal.text(s)
	goal_side.text = Goal.side(s)
	goal_bar.ratio = Goal.ratio(s)
	goal_bar.visible = Goal.has_bar(s)
	_fill_actions(s)
	NavTabs.update(tab_band)


## 행동칸: 3열, 두 줄까지. 칸마다 이름 + 시간·값(못 하면 흐린 칸에 이유). 세 칸은 늘 같은 폭이다.
func _fill_actions(s: GameState) -> void:
	UiKit.clear(act_box)
	var acts := PlaceMenu.bottom_actions(s)
	var row: HBoxContainer = null
	for i in mini(acts.size(), 6):
		if i % 3 == 0:
			row = UiKit.hbox(int(lay("cell_gap")))
			act_box.add_child(row)
		var a: Dictionary = acts[i]
		var b := _cell(str(a["label"]))
		b.name = "Cell_%d" % i
		b.disabled = not bool(a["ok"])
		UiKit.sub_line(b, _sub_text(a), _cell_text_w())
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:   # 이름과 둘째 줄 사이 8을 더 띄운다(두 줄 이름일 때 붙지 않게)
			(b.get_theme_stylebox(st) as StyleBoxFlat).content_margin_bottom += 8
		var entry := a
		b.pressed.connect(func() -> void: App.me.handle(entry))
		row.add_child(b)
	if row != null:
		while row.get_child_count() < 3:   # 빈 자리도 같은 폭을 차지해 칸 위치가 흔들리지 않게
			var sp := Control.new()
			sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(sp)


## 칸 둘째 줄: 못 하면 이유, 묶음(sub_parts)이 한 줄에 안 들어가면 묶음마다 줄을 나눈다(6편 테스트 하6, 글자를 줄이거나 자르지 않는다).
static func _sub_text(a: Dictionary) -> String:
	if not bool(a["ok"]):
		return str(a["why"])
	var parts: Array = a.get("sub_parts", [])
	if parts.size() > 1 and UiKit.font().get_string_size(str(a["sub"]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.FS_SMALL).x > _cell_text_w():
		return "\n".join(PackedStringArray(parts))
	return str(a["sub"])


## 칸 안 글 폭(720 설계 폭 기준): 화면 폭 - 좌우 여백 - 칸 사이 2개를 3등분하고 칸 안 여백을 뺀다.
static func _cell_text_w() -> float:
	return (720.0 - 2.0 * float(lay("margin")) - 2.0 * float(lay("cell_gap"))) / 3.0 - 2.0 * float(lay("cell_pad"))


## 행동칸 단추 하나. 이름은 34 한 줄로 쓰고, 넘치면 마지막 띄어쓰기에서 30 두 줄로 나눈다(글자 중간에서 끊지 않고, 문구는 줄이지 않는다).
## 원래 글은 meta "text"에 남는다. 글 폭이 칸 폭을 정하지 않게(clip_text) 해서 세 칸이 같은 폭으로 나뉜다.
static func _cell(text: String) -> Button:
	var sizes: Array = lay("cell_font")
	var w := _cell_text_w()
	var shown := text
	var fs := int(sizes[0])
	if UiKit.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		fs = int(sizes[1])
		var cut := text.rfind(" ")
		if UiKit.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w and cut > 0:
			shown = text.substr(0, cut) + "\n" + text.substr(cut + 1)
	var b := UiKit.expand(UiKit.button(shown, "plain", int(lay("cell_h")), fs)) as Button
	b.set_meta("text", text)
	b.clip_text = true
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := b.get_theme_stylebox(st) as StyleBoxFlat
		if sb != null:
			sb.content_margin_left = float(lay("cell_pad"))
			sb.content_margin_right = float(lay("cell_pad"))
	return b


func _on_help() -> void:
	var d := Helper.pick(Game.state)
	Game.touch()
	stage.show_helper(d)


## 결과 재생(App.run_action이 부른다). 재생 중에는 화면 전체 누름을 넘기기로만 쓴다.
func play(plan: Dictionary, done: Callable) -> void:
	_catcher = Control.new()
	_catcher.name = "PlayCatcher"
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	App.me.add_child(UiKit.fill(_catcher))
	_catcher.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			stage.fx.skip())
	stage.play(plan, func() -> void:
		if is_instance_valid(_catcher):
			_catcher.queue_free()
		_catcher = null
		done.call()
		stage.react(Game.state.last_result.get("rewards", [])))
