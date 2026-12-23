class_name PlayHud
extends RefCounted
## 메인 B 상단(SCREEN_PLAN 12, 높이·단추·사이는 main_ui.json layout): 조작은 얼굴 [나]와 [?] 둘뿐.
## 날짜·시각·현금·체력·포만은 읽기 전용 글. 1편은 체력·포만만 보인다(행복은 6편에 공개).
## 위험(30 이하)은 경고색 + "!" + 굵은 수치. 바뀐 값은 Motion으로 세어 보이고 변화량을 띄운다.

const STATS := ["hp", "full"]

var top: Control
var name_btn: Button   ## 얼굴 글자 단추(나)
var help_btn: Button   ## [?] 해설자
var help_dot: Label
var face: IconView
var time_label: Label
var cash_label: Label
var stat_labels: Dictionary = {}
var bars: Dictionary = {}
var shown: Dictionary = {}   ## 지금 보이는(또는 세어 가는 중인) 값. 비면 첫 그리기다.
var _glow: Tween = null
var below_ref: Control = null   ## 변화량 글을 이 칸(무대의 장소 이름표) 아래에서 띄운다
var snap := false   ## 다음 한 번은 숫자를 세지 않고 바로 끝 값(재생 뒤). 변화량 글은 그대로 띄운다


static func stat_name(k: String) -> String:
	return str(Db.file("main_ui")["stat_names"][k])


func build_top() -> Control:
	var btn := float(PlayScreen.lay("top_btn"))
	var row := UiKit.hbox(int(PlayScreen.lay("top_gap")))   # 얼굴·가운데·[?] 사이를 같은 값으로
	row.name = "Top"
	row.custom_minimum_size.y = int(PlayScreen.lay("top_h"))
	name_btn = UiKit.button("", "flat", int(btn))
	name_btn.custom_minimum_size = Vector2(btn, btn)
	name_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_btn.name = "NameBtn"
	name_btn.pressed.connect(func() -> void: App.me.open("me"))
	row.add_child(name_btn)
	var mid := UiKit.vbox(6)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	var r1 := UiKit.hbox(8)
	time_label = UiKit.label("", UiKit.FS_NUM, UiKit.HEAD_TEXT, false)
	time_label.add_theme_font_override("font", UiKit.bold())
	time_label.name = "TimeLabel"
	time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_label.clip_text = true   # 날짜가 아주 길어져도 화면 밖으로 밀지 않고 자른다
	time_label.resized.connect(_fit_clock)
	r1.add_child(time_label)
	cash_label = UiKit.label("", UiKit.FS_TITLE, UiKit.TEXT, false)
	cash_label.add_theme_font_override("font", UiKit.bold())
	cash_label.name = "CashLabel"
	cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# 폭 고정(SCREEN_PLAN 1~3편 테스트 2): 가장 긴 줄인 금액 폭으로 두고 넘치면 자른다. 큰 금액은 Fmt.won_short로 줄인다.
	cash_label.clip_text = true
	cash_label.custom_minimum_size.x = UiKit.bold().get_string_size(str(Db.file("main_ui")["cash_widest"]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.FS_TITLE).x
	r1.add_child(cash_label)
	mid.add_child(r1)
	var r2 := UiKit.hbox(18)
	r2.name = "StatBand"
	for k: String in STATS:
		var col := UiKit.vbox(4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := UiKit.label("", UiKit.FS_SMALL, UiKit.TEXT, false)
		l.name = "Stat_" + k
		col.add_child(l)
		var bar := StatBar.new()
		bar.custom_minimum_size.y = UiKit.BAR_H
		col.add_child(bar)
		stat_labels[k] = l
		bars[k] = bar
		r2.add_child(col)
	mid.add_child(r2)
	row.add_child(mid)
	help_btn = UiKit.button("?", "plain", int(btn), UiKit.FS_TITLE)
	help_btn.custom_minimum_size = Vector2(btn, btn)
	help_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	help_btn.name = "HelpBtn"
	help_dot = UiKit.label("•", UiKit.FS_TITLE, UiKit.TEXT, false)   # 새 해설 점은 소식이지 위험이 아니라 경고색을 쓰지 않는다
	help_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_dot.position = Vector2(btn - 22, -16)
	help_btn.add_child(help_dot)
	row.add_child(help_btn)
	top = row
	return row


func refresh(s: GameState) -> void:
	var first := shown.is_empty()
	var quick := snap
	snap = false
	_face(s)
	_clock(s.clock, first, quick)
	_cash(s.cash, first, quick)
	for k: String in STATS:
		_stat(s, k, first, quick)
	help_dot.visible = Helper.has_dot(s)
	_first_day_glow(s)


## 첫날만 [?]가 살짝 반짝인다(SCREEN_PLAN 04 H1 점). 연출을 끄면 멈춘 채로 둔다.
func _first_day_glow(s: GameState) -> void:
	var on := Fmt.day_of(s.clock) == 1 and Motion.moving()
	if on and _glow == null:
		_glow = help_btn.create_tween().set_loops()
		_glow.tween_property(help_btn, "modulate", Color(1.35, 1.25, 1.0), 0.9)
		_glow.tween_property(help_btn, "modulate", Color.WHITE, 0.9)
	elif not on and _glow != null:
		_glow.kill()
		_glow = null
		help_btn.modulate = Color.WHITE


func _face(s: GameState) -> void:
	var letter := FirstMonth.short_name(s).substr(0, 1)
	if face != null and face.letter == letter:
		return
	if face != null:
		face.queue_free()
	face = IconView.person(FirstMonth.short_name(s), "", 72)
	face.name = "Face"
	face.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	face.offset_left = -36
	face.offset_top = -36
	face.offset_right = 36
	face.offset_bottom = 36
	name_btn.add_child(face)


static func clock_text(m: int) -> String:
	return Fmt.when(m)


## 칸에 다 들어가게(7편 테스트 상1: 1000일부터 '1800일 차 05:'로 잘림): 숫자 글자 → 보조 글자 → '차'를 뺀 짧은 꼴 순서로 맞춘다.
func _set_clock(m: int) -> void:
	time_label.set_meta("clock", m)
	_fit_clock()


func _fit_clock() -> void:
	if not time_label.has_meta("clock"):
		return
	var m := int(time_label.get_meta("clock"))
	var w := time_label.size.x
	var f := UiKit.bold()
	var tries := [[Fmt.when(m), UiKit.FS_NUM], [Fmt.when(m), UiKit.FS_SMALL], ["%d일 %s" % [Fmt.day_of(m), Fmt.hhmm(m)], UiKit.FS_SMALL]]
	for t: Array in tries:
		if w <= 0.0 or f.get_string_size(str(t[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(t[1])).x <= w:
			time_label.text = str(t[0])
			time_label.add_theme_font_size_override("font_size", int(t[1]))
			return
	time_label.text = str(tries.back()[0])
	time_label.add_theme_font_size_override("font_size", UiKit.FS_SMALL)


func _clock(to: int, first: bool, quick: bool = false) -> void:
	var from := int(shown.get("clock", to))
	shown["clock"] = to
	if first or from == to or quick:
		_set_clock(to)
		return
	Motion.count(time_label, "count", from, to, Motion.val("clock", "sec"), func(v: float) -> void:
		_set_clock(int(round(v))))


func _cash(to: int, first: bool, quick: bool = false) -> void:
	var from := int(shown.get("cash", to))
	shown["cash"] = to
	if first or from == to:
		cash_label.text = Fmt.won_short(to)
		return
	var d := to - from
	if not _covered():
		Motion.float_text(cash_label, Fmt.signed_short(d).trim_suffix(" 원"), UiKit.MONEY if d > 0 else UiKit.WARN, int(Motion.val("float_text", "font_money")), true, _below())
	if d > 0:
		Motion.flash(cash_label)
	if quick:
		cash_label.text = Fmt.won_short(to)
		return
	Motion.count(cash_label, "count", from, to, Motion.val("count", "money_sec"), func(v: float) -> void:
		cash_label.text = Fmt.won_short(Motion.money_step(v, to)))


## 자기 현금·체력을 보이는 장(사람 탭)이 덮고 있으면 메인 상단의 튐 글을 띄우지 않는다(그 장의 막대 위에 겹친다, 6편 테스트 하2).
func _covered() -> bool:
	if App.me == null:
		return false
	for c: Control in App.me.stack:
		if c.has_meta("covers_hud") and not c.has_meta("closing"):
			return true
	return false


## 변화량은 상단 막대 아래 줄에서 뜬다(시각·금액 글을 가리지 않게).
func _below() -> float:
	var y := top.get_global_rect().end.y if top != null and top.is_inside_tree() else -1.0
	if y >= 0.0 and below_ref != null and is_instance_valid(below_ref) and below_ref.is_visible_in_tree():
		y = maxf(y, below_ref.get_global_rect().end.y)   # 장소 이름표와 겹치지 않게 그 아래
	return y


func _stat(s: GameState, k: String, first: bool, quick: bool = false) -> void:
	var to := Fmt.stat(float(s.get(k)))
	var mx := int(s.get(k + "_max"))
	var from := int(shown.get(k, to))
	shown[k] = to
	var l: Label = stat_labels[k]
	var bar: StatBar = bars[k]
	var low := int(Motion.val("stat_bar", "low"))
	var title := stat_name(k)
	var apply := func(v: float) -> void:
		var n := int(round(v))
		var warn := n <= low
		l.text = "%s %d%s" % [title, n, " !" if warn else ""]
		bar.ratio = v / maxf(1.0, mx)
		bar.low_warn = warn
		l.add_theme_color_override("font_color", UiKit.WARN if warn else UiKit.TEXT)
		if warn:
			l.add_theme_font_override("font", UiKit.bold())
		else:
			l.remove_theme_font_override("font")
	if first or from == to:
		apply.call(float(to))
		return
	var d := to - from
	if not _covered():
		Motion.float_text(l, "%s%d" % ["+" if d > 0 else "", d], UiKit.TEXT if d > 0 else UiKit.WARN, int(Motion.val("float_text", "font_stat")), false, _below())
	if quick:
		apply.call(float(to))
		return
	Motion.count(l, "count", from, to, Motion.val("count", "stat_sec"), apply)
