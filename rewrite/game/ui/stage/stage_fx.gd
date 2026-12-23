class_name StageFx
extends Control
## 무대 위 결과 재생과 보상 반응(SCREEN_PLAN 08·12 주스). 별도 진행 화면 없이 무대 안에서 시계가 돌고 돈이 튄다.
## play(plan): 1~3초 동안 시각·번 돈·막대를 움직인다. 아무 곳이나 누르면 끝 값으로 건너뛴다.
## react(rewards): 돈 받기·단골·첫 방 계약 순간에 반짝임, 튀는 숫자, 작은 흔들림. 금색은 여기(보상)에서만 쓴다.
## 연출을 끄면(나의 [연출 끄기]·시험) 아무것도 하지 않는다.

var _box: VBoxContainer
var _what: Label
var _clock: Label
var _earn: Label
var _bar: StatBar
var _plan: Dictionary = {}
var _done: Callable
var _t := 0.0
var _len := 1.0
var _hold := 0.0
var _coin_acc := 0.0
var _sparks: Array = []   ## [{p, v, life}]
var on_minute: Callable   ## 재생 시각(분)을 무대 그림에 알린다
var _dark: ColorRect = null   ## 쓰러짐 암전
var _skipped := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	_box = UiKit.vbox(6)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_box.visible = false
	add_child(_box)
	_what = _lab(UiKit.FS_SMALL, UiKit.TEXT)
	_clock = _lab(UiKit.FS_REWARD, UiKit.TEXT)
	_earn = _lab(UiKit.FS_BIG, UiKit.ACCENT)
	_bar = StatBar.new()
	_bar.custom_minimum_size = Vector2(360, 10)
	_bar.fill = UiKit.ACCENT
	_box.add_child(_bar)


func _lab(fs: int, c: Color) -> Label:
	var l := UiKit.label("", fs, c, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UiKit.bold())
	l.add_theme_color_override("font_outline_color", UiKit.BG)
	l.add_theme_constant_override("outline_size", 10)
	_box.add_child(l)
	return l


static func seconds(plan: Dictionary) -> float:
	var m: Dictionary = Db.file("ui_motion")["progress"]
	if str(plan.get("kind", "")) == "work":
		return clampf(float(plan["hours"]) * float(m["work_sec_per_hour"]), float(m["work_min_sec"]), float(m["work_max_sec"]))
	return clampf(float(plan["hours"]) * float(m["short_sec_per_hour"]), float(m["short_min_sec"]), float(m["short_max_sec"]))


func play(plan: Dictionary, done: Callable) -> void:
	_plan = plan
	_done = done
	_t = 0.0
	_hold = 0.0
	_skipped = false
	_len = seconds(plan)
	_box.visible = true
	_box.position = Vector2((size.x - 420) / 2.0, size.y * 0.16)
	_box.size.x = 420
	_earn.visible = int(plan.get("earn", 0)) > 0
	_apply(0.0)
	set_process(true)


func playing() -> bool:
	return is_processing() and not _plan.is_empty()


## 누르면 끝 값으로 건너뛰고 곧 닫는다(숫자 세기도 함께 끝, 1~3편 테스트 11). 이미 끝 값이면 바로 닫는다.
func skip() -> void:
	if _plan.is_empty():
		return
	if _t < _len:
		_t = _len
		_apply(1.0)
		_skipped = true
	else:
		_hold = 99.0


func was_skipped() -> bool:
	return _skipped


func _apply(k: float) -> void:
	var a := float(_plan["start"])
	var b := float(_plan["end"])
	var now := a + (b - a) * k
	_what.text = ProgressPlan.label_at(_plan, now)
	_clock.text = Fmt.hhmm(int(now))
	var e := ProgressPlan.earned_at(_plan, now)
	_earn.text = "+" + Fmt.won_short(e)
	_bar.ratio = k
	if on_minute.is_valid():
		on_minute.call(int(now))


func _process(dt: float) -> void:
	_tick_sparks(dt)
	if _plan.is_empty():
		if _sparks.is_empty():
			set_process(false)
		return
	if _t < _len:
		_t = minf(_len, _t + dt)
		_apply(_t / _len)
		if int(_plan.get("earn", 0)) > 0:
			_coin_acc += dt
			if _coin_acc > 0.18:
				_coin_acc = 0.0
				_burst(_earn.get_global_rect().get_center() - get_global_rect().position, 2, false)
		return
	_hold += dt
	var pm: Dictionary = Db.file("ui_motion")["progress"]
	var wait := float(pm["skip_hold_sec" if _skipped else "hold_sec"])
	if bool(_plan.get("collapse", false)):   # 쓰러짐: 근무 끝에서 멈춰 체력 0·암전을 먼저 보인다
		_show_collapse()
		wait = maxf(wait, float(pm["collapse_sec"]))
		if _dark != null:
			_dark.color.a = clampf(_hold / maxf(0.01, wait), 0.0, 1.0) * 0.82
	if _hold >= wait:
		_box.visible = false
		_hide_collapse()
		var cb := _done
		_plan = {}
		if cb.is_valid():
			cb.call()


func _show_collapse() -> void:
	if _dark != null:
		return
	_dark = ColorRect.new()
	_dark.name = "CollapseDark"
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.color = Color(0, 0, 0, 0)
	add_child(UiKit.fill(_dark))
	var l := UiKit.label(str(Db.file("main_ui")["collapse_stage"]), UiKit.FS_BIG, UiKit.WARN, false)
	l.add_theme_font_override("font", UiKit.bold())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.add_child(UiKit.fill(l))
	_earn.visible = false
	_clock.text = Fmt.hhmm(int(_plan["end"]))


func _hide_collapse() -> void:
	if _dark != null:
		_dark.queue_free()
		_dark = null


## 보상 반응. rewards: Rewards/Goal이 결과에 담은 [{id, text, amount}].
func react(rewards: Array, person: PersonMark) -> void:
	if not Motion.moving():
		return
	var mid := size / 2.0
	for rw: Dictionary in rewards:
		match str(rw.get("id", "")):
			"first_pay", "contract":
				_burst(mid, 26, true)
				_pop_text(str(rw.get("text", "")), mid)
				Motion.shake(self)
			"regular":
				if person != null:
					person.stamped = true
					person.queue_redraw()
					Motion.pop(person, 1.12)
				_burst(mid, 14, true)
			"first_job":
				_pop_text(str(rw.get("text", "")), Vector2(mid.x, size.y * 0.3))
			"loan", "paid_off", "hire", "first_reg_pay":   # 은행·입사·첫 정규 급여 도장이 쾅 찍힌다
				_stamp(str(rw.get("text", "")), Vector2(mid.x, size.y * 0.38))
			"house":   # 3편: 이사·새 집
				_burst(mid, 20, true)
				_pop_text(str(rw.get("text", "")), Vector2(mid.x, size.y * 0.62))
			"shop":   # 5편: 자리를 비운 사이 가게 마감. 번 돈은 금색으로 튀고, 손해는 흔들리고, 휴업은 '!'와 경고색
				if bool(rw.get("off", false)):
					_pop_text("! 휴업", Vector2(mid.x, size.y * 0.3), UiKit.WARN)
				elif int(rw.get("net", 0)) < 0:
					Motion.shake(self)
					_pop_text(str(rw.get("pop", "")), Vector2(mid.x, size.y * 0.3), UiKit.TEXT)
				else:
					_burst(mid, 10, true)
					_pop_text(str(rw.get("pop", "")), Vector2(mid.x, size.y * 0.3), UiKit.MONEY)
			"photo":   # 7편: 앨범 사진이 찍힌 순간(셔터 번쩍·작은 사진이 떨어져 기울어 선다)
				StagePhoto.snap(self, str(rw.get("photo", "")), str(rw.get("text", "")))
			"car":   # 3편: 차가 무대 왼쪽에서 들어와 선다
				StageCar.drive_in(self)
				_pop_text(str(rw.get("text", "")), Vector2(mid.x, size.y * 0.3))


func _pop_text(t: String, at: Vector2, color: Color = Color.TRANSPARENT) -> void:
	if t == "":
		return
	var l := UiKit.label(t, UiKit.FS_TITLE, UiKit.ACCENT if color.a == 0.0 else color, false)
	l.add_theme_font_override("font", UiKit.bold())
	l.add_theme_color_override("font_outline_color", UiKit.BG)
	l.add_theme_constant_override("outline_size", 12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var sz := l.get_combined_minimum_size()
	l.position = at - sz / 2.0
	l.pivot_offset = sz / 2.0
	l.scale = Vector2(0.6, 0.6)
	var tw := Motion.tween_for(l, "pop_text")
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


## 도장: 테두리 상자 안 굵은 글이 크게 떨어져 비스듬히 찍히고 무대가 흔들린 뒤 사라진다.
func _stamp(t: String, at: Vector2) -> void:
	if t == "":
		return
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.BG, 0.85), UiKit.ACCENT, 8, 10, 18))
	var l := UiKit.label(t, UiKit.FS_BIG, UiKit.ACCENT, false)
	l.add_theme_font_override("font", UiKit.bold())
	box.add_child(l)
	add_child(box)
	var sz := box.get_combined_minimum_size()
	box.size = sz
	box.position = at - sz / 2.0
	box.pivot_offset = sz / 2.0
	box.rotation = deg_to_rad(-12.0)
	box.scale = Vector2(2.2, 2.2)
	box.modulate.a = 0.0
	var tw := Motion.tween_for(box, "stamp")
	tw.tween_property(box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(box, "modulate:a", 1.0, 0.12)
	tw.tween_callback(func() -> void:
		Motion.shake(self)
		_burst(at, 12, true))
	tw.tween_interval(1.2)
	tw.tween_property(box, "modulate:a", 0.0, 0.4)
	tw.tween_callback(box.queue_free)


## 튀는 동전·반짝임. big이면 사방으로, 아니면 위로 조금.
func _burst(at: Vector2, n: int, big: bool) -> void:
	for i in n:
		var ang := randf_range(0.0, TAU) if big else randf_range(-PI * 0.8, -PI * 0.2)
		var spd := randf_range(260.0, 520.0) if big else randf_range(160.0, 300.0)
		_sparks.append({"p": at, "v": Vector2(cos(ang), sin(ang)) * spd, "life": randf_range(0.5, 0.9)})
	set_process(true)


func _tick_sparks(dt: float) -> void:
	if _sparks.is_empty():
		return
	for sp: Dictionary in _sparks:
		sp["v"] = (sp["v"] as Vector2) + Vector2(0, 900.0) * dt
		sp["p"] = (sp["p"] as Vector2) + (sp["v"] as Vector2) * dt
		sp["life"] = float(sp["life"]) - dt
	_sparks = _sparks.filter(func(sp: Dictionary) -> bool: return float(sp["life"]) > 0.0)
	queue_redraw()


func _draw() -> void:
	for sp: Dictionary in _sparks:
		var a := clampf(float(sp["life"]) * 2.0, 0.0, 1.0)
		draw_circle(sp["p"], 9.0, Color(UiKit.ACCENT, a))
		draw_circle(sp["p"], 4.0, Color(UiKit.BG, a))
