class_name TopBar
extends Control
## 위 상태(2026-12-17 사용자가 "A: 얇은 줄 + 내 카드"로 확정, 제작노트 2026-12-17):
##   1줄(얇은 자원 줄): 날씨 아이콘 + 날씨·날짜·때 | 돈 | 톱니
##   카드(폭 가득): 얼굴(누르면 "나" 판), 이름, 정산까지 남은 날, 게이지 셋(GaugeBar: 아이콘 + 글 + 얇은 막대, 체력은 "21:10 가득")
##   카드 아래: 필요할 때만 타이머·외상 칸(쓰러져 쉬는 중, 다음 잠까지, 외상)
## 칸을 누르면 세부 카드(cell_pressed: today, bank, debt, timer, bar:energy …). 돈이 바뀌면 세어 오르내리고 끝에 한 번 깜박.
## 자리는 모두 코드로 정한다(컨테이너 없음): 글이 바뀌어도 칸이 안 흔들리게 가장 긴 글로 잰다. 수치는 style.json top_bar.
## 모서리는 radius 하나, 테두리·그림자·그라데이션 없음. 누름 칸은 높이 56 이상(보이는 칸이 낮으면 투명하게 늘림).

signal cell_pressed(kind: String, arg: String, at: Rect2)   # today, bank, debt, timer, bar(arg: energy/hunger/stress)
signal me_pressed
signal settings_pressed

const GAUGES := ["energy", "hunger", "stress"]
const MONEY_WIDEST := "9,999만 9천"   # 칸 폭을 이 글로 잡는다(이보다 길면 글자를 줄여 맞춤)
const GAUGE_ICON := {"energy": "stamina", "hunger": "hunger", "stress": "stress"}

var _face: Button
var _face_l: Label
var _face_img: TextureRect
var _info: Button
var _info_l: Label
var _money: Button
var _money_l: Label
var _gear: Button
var _gauges := {}      # key -> GaugeBar
var _timer: Button
var _timer_l: Label
var _owed: Button
var _owed_l: Label
var _name_l: Label
var _settle_l: Label
var _strip: Panel      # 자원 줄 바탕
var _card: Panel       # 내 카드 바탕
var _lk: Dictionary    # style.json top_bar
var _r := 14
var _shown := 0
var _body_bottom := 0.0
var _date_short := ""
var _face_px := -1.0
var _tween: Tween


func _n(key: String, fb: float) -> float:
	return float(_lk.get(key, fb))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lk = UiStyle.cfg().get("top_bar", {})
	_r = int(_lk.get("radius", 14))
	_strip = _panel()
	_card = _panel()
	# 얼굴(2026-12-17 사용자가 주인공 얼굴 1번 고름. 그림이 있으면 이름 첫 글자 대신)
	_face = _cell("card", _n("card_h", 96.0) - 2.0 * _n("pad", 8.0), Data.text("hud.me"), "", 0.0)
	_face.pressed.connect(func() -> void: me_pressed.emit())
	_face_img = TextureRect.new()
	_face_img.texture = UiStyle.tex("res://assets/art/people/player_face.png")
	_face_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_face_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(_face_img)
	_face_l = _text(_face, "title", "text", true, HORIZONTAL_ALIGNMENT_CENTER)
	_face_l.visible = _face_img.texture == null
	_name_l = _text(self, "body", "text", true)
	_settle_l = _text(self, "small", "muted", false, HORIZONTAL_ALIGNMENT_RIGHT)
	# 자원 줄: 날씨·날짜, 돈, 톱니
	var big := _n("icon_big", 50.0)
	var sh := _n("strip_h", 44.0)
	_info = _cell("clear", sh, Data.text("h2.today"), "weather_clear", big)
	_info.pressed.connect(func() -> void: cell_pressed.emit("today", "", UiKit.pill_rect(_info)))
	_info_l = _text(_info, "name", "text", true)
	_money = _cell("clear", sh, Data.text("h2.bank"), "money", big)
	_money.pressed.connect(func() -> void: cell_pressed.emit("bank", "", UiKit.pill_rect(_money)))
	_money_l = _text(_money, "small", "gold", true, HORIZONTAL_ALIGNMENT_RIGHT)
	_gear = _cell("clear", sh, Data.text("board.settings"), "settings", _n("icon_gear", 34.0))
	_gear.pressed.connect(func() -> void: settings_pressed.emit())
	# 게이지 셋
	for k in GAUGES:
		var g := GaugeBar.make(k, GAUGE_ICON[k], Data.text("hud." + k), _r, _lk)
		add_child(g)
		g.pressed.connect(func() -> void: cell_pressed.emit("bar", k, UiKit.pill_rect(g)))
		_gauges[k] = g
	# 타이머·외상(필요할 때만)
	var ti := _n("icon_timer", 32.0)
	var th := _n("timer_h", 44.0)
	_timer = _cell("hud", th, Data.text("hud.timer_sleep"), "timer", ti)
	_timer.pressed.connect(func() -> void: cell_pressed.emit("timer", "", UiKit.pill_rect(_timer)))
	_timer_l = _text(_timer, "small", "text", true)
	_owed = _cell("hud", th, Data.text("h2.debt"), "debt", ti)
	_owed.pressed.connect(func() -> void: cell_pressed.emit("debt", "", UiKit.pill_rect(_owed)))
	_owed_l = _text(_owed, "small", "warn", true)
	resized.connect(_layout)
	Game.money_moved.connect(_on_money)


# ---------- 만들기 ----------

func _panel() -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("hud"), Color.TRANSPARENT, _r, 0, 0))
	add_child(p)
	return p


## 누름 칸 + 보이는 판(모서리 radius 하나, 테두리 없음). icon_id가 있으면 "Icon" 자식.
func _cell(bg_key: String, vis_h: float, aname: String, icon_id: String, icon_px: float) -> Button:
	var b := UiKit.hit_pill(bg_key, vis_h, aname)
	var sb := (b.get_node("Pill") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	sb.set_corner_radius_all(_r)
	sb.set_border_width_all(0)
	if icon_id != "":
		var ic := UiKit.icon_rect(icon_id, icon_px)
		ic.name = "Icon"
		b.add_child(ic)
	add_child(b)
	return b


func _text(b: Control, size_key: String, color_key: String, is_bold: bool, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := UiKit.put_label(b, "", size_key, color_key, is_bold, Vector2.ZERO, 100, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


# ---------- 자리 ----------

## 보이는 칸 r을 누름 칸(최소 56)으로 놓는다. 단추 안 보이는 칸(Pill)도 r에 맞춘다.
func _put(b: Button, r: Rect2) -> void:
	var hh := maxf(r.size.y, 56.0)
	b.position = Vector2(roundf(r.position.x), roundf(r.position.y - (hh - r.size.y) * 0.5))
	b.size = Vector2(roundf(r.size.x), hh)


func _icon_at(b: Button, x: float) -> void:
	var ic := b.get_node("Icon") as TextureRect
	var px := ic.size.x
	ic.position = Vector2(roundf((b.size.x - px) * 0.5) if x < 0.0 else x, roundf((b.size.y - px) * 0.5))


func _lab(l: Label, x: float, cy: float, w: float, h: float = 36.0) -> void:
	l.position = Vector2(roundf(x), roundf(cy - h * 0.5))
	l.size = Vector2(maxf(0.0, w), h)


## 아이콘 + 글 한 줄 칸(날짜·돈·타이머): 아이콘은 왼쪽 padl, 글은 그 오른쪽.
func _icon_text(b: Button, l: Label, padl: float, padr: float) -> void:
	_icon_at(b, padl)
	var x := padl + (b.get_node("Icon") as TextureRect).size.x + 8.0
	_lab(l, x, b.size.y * 0.5, b.size.x - x - padr)


func _face_fit(px: float) -> void:
	_face_img.position = Vector2.ZERO
	_face_img.size = Vector2(px, px)
	_face_l.position = Vector2.ZERO
	_face_l.size = Vector2(px, px)
	if px != _face_px:
		_face_px = px
		_face_img.material = UiStyle.mask(float(_r) - 1.0, false, Vector2(px, px))


func _layout() -> void:
	if _gear == null or size.x <= 0.0:
		return
	var w := size.x
	var m := float(UiStyle.num("m2"))
	var top := _n("top", 8.0)
	var sh := _n("strip_h", 44.0)
	var ch := _n("card_h", 96.0)
	var pad := _n("pad", 8.0)
	var gp := 12.0   # 아이콘 칸 안쪽 왼쪽·오른쪽 여백
	# 자원 줄
	_strip.position = Vector2(m, top)
	_strip.size = Vector2(w - 2.0 * m, sh)
	_put(_gear, Rect2(w - m - 56.0, top, 56.0, sh))
	_icon_at(_gear, -1.0)
	var mw := gp + (_money.get_node("Icon") as TextureRect).size.x + 8.0 + UiKit.text_w_of(_money_l, MONEY_WIDEST) + gp + 2.0
	_put(_money, Rect2(_gear.position.x - 4.0 - mw, top, mw, sh))
	_icon_text(_money, _money_l, gp, gp)
	_put(_info, Rect2(m, top, _money.position.x - 4.0 - m, sh))
	_icon_text(_info, _info_l, gp, 8.0)
	# 내 카드
	var cy0 := top + sh + _n("card_gap", 6.0)
	_card.position = Vector2(m, cy0)
	_card.size = Vector2(w - 2.0 * m, ch)
	var f := ch - 2.0 * pad
	_put(_face, Rect2(m + pad, cy0 + pad, f, f))
	_face_fit(f)
	var x0 := m + pad + f + 12.0
	var right := w - m - pad
	var sw := UiKit.text_w_of(_settle_l, Data.text("hud.settle", {"n": 88})) + 2.0
	_lab(_settle_l, right - sw, cy0 + pad + 16.0, sw)
	_lab(_name_l, x0, cy0 + pad + 16.0, right - x0 - sw - 8.0)
	UiKit.fit_font(_name_l, _name_l.size.x)
	_layout_gauges(x0, right, cy0 + ch - pad + 2.0 - _n("g_h", 44.0))
	_body_bottom = cy0 + ch
	_layout_extras(m, _body_bottom + 4.0)


## 게이지 셋: 칸마다 가장 긴 글(라벨 100, 체력은 88:88 가득까지)이 다 들어가는 폭을 먼저 주고 남는 폭은 고르게(값이 바뀌어도 칸이 안 흔들림).
func _layout_gauges(x0: float, right: float, gy: float) -> void:
	var gap := _n("g_gap", 14.0)
	var avail := right - x0 - gap * float(GAUGES.size() - 1)
	var need := []
	var need_sum := 0.0
	for k in GAUGES:
		var g: GaugeBar = _gauges[k]
		need.append(g.need_w(Data.text("hud." + k) + " 100", Data.text("hud.full_at_next", {"t": "88:88"}) if k == "energy" else ""))
		need_sum += float(need[-1])
	var spare := (avail - need_sum) / float(GAUGES.size())
	var x := x0
	for i in GAUGES.size():
		var gw := floorf(float(need[i]) + spare) if spare >= 0.0 else floorf(float(need[i]) * avail / need_sum)
		_put(_gauges[GAUGES[i]], Rect2(x, gy, gw, _n("g_h", 44.0)))
		x += gw + gap


## 타이머·외상: 필요할 때만, 카드 아래 왼쪽에서부터 늘어놓는다.
func _layout_extras(x: float, y: float) -> void:
	var th := _n("timer_h", 44.0)
	var cx := x
	for pair in [[_timer, _timer_l], [_owed, _owed_l]]:
		var b: Button = pair[0]
		if not b.visible:
			continue
		var l: Label = pair[1]
		var tw := 12.0 + (b.get_node("Icon") as TextureRect).size.x + 8.0 + UiKit.text_w(l) + 14.0
		_put(b, Rect2(cx, y, tw, th))
		_icon_text(b, l, 12.0, 12.0)
		cx += tw + 8.0
		_body_bottom = maxf(_body_bottom, y + th)


## 위 상태가 차지하는 아래 끝(타이머·외상이 보이면 그 아래까지).
func bottom_y() -> float:
	return maxf(float(UiStyle.num("hud_top_h")), _body_bottom + 8.0)


func cell(kind: String) -> Button:
	match kind:
		"bank":
			return _money
		"today":
			return _info
		"debt":
			return _owed
		"timer":
			return _timer
		"me":
			return _face
		"settings":
			return _gear
	return (_gauges[kind] as Button) if _gauges.has(kind) else null


static func tod_name(unix: float) -> String:
	var hour := int(Clock.date_of(unix).get("hour", 12))
	var name := "day"
	for e in (UiStyle.cfg().get("top_bar", {}) as Dictionary).get("tod", []):
		if hour >= int((e as Array)[0]):
			name = str(e[1])
	return Data.text("hud.tod." + name)


func refresh() -> void:
	var st: Dictionary = Game.state
	if st.is_empty():
		return
	var now := Clock.now()
	var d := Clock.date_of(now)
	var n := Days.days_to_settle(Clock.today())
	UiKit.set_pill_icon(_info, "weather_" + Game.weather())
	var date := {"w": Data.text("weather." + Game.weather()), "m": d["month"], "d": d["day"], "wd": Clock.wd_name(now), "tod": tod_name(now)}
	_info_l.text = Data.text("hud.date_w", date)
	_date_short = Data.text("hud.date", date)
	_name_l.text = Game.player_name()
	_settle_l.text = Data.text("hud.settle", {"n": n})
	_face_l.text = Game.player_name().left(1)
	var e := Rules.energy_now(st, now)
	var fa := Rules.full_at(st, now)
	var next_day := fa > 0.0 and floorf(Clock.local(fa) / 86400.0) != floorf(Clock.local(now) / 86400.0)   # 달력으로 다음 날이면 "내일"(2026-12-17 QA)
	_gauge("energy", int(floor(e + 0.001)), e / maxf(1.0, Rules.energy_max(st)), Data.text("hud.full_at_next" if next_day else "hud.full_at", {"t": Clock.hhmm(fa)}) if fa > 0.0 else "")
	_gauge("hunger", int(st.get("hunger", 0)), int(st.get("hunger", 0)) / 100.0, "")
	_gauge("stress", int(st.get("stress", 0)), int(st.get("stress", 0)) / 100.0, "")
	var bw := Rules.blocked_wait(st, now)
	var sw := Rules.sleep_wait(st, now)
	_timer.visible = bw > 0.0 or (sw > 0.0 and Game.has_flag("day1_roomed"))
	_timer_l.text = Data.text("hud.timer_blocked", {"t": Clock.span(bw)}) if bw > 0.0 else Data.text("hud.timer_sleep", {"t": Clock.span(sw)})
	var owed := int(st.get("owed", 0))
	_owed.visible = owed > 0
	_owed_l.text = Data.text("hud.owed", {"n": UiKit.short(owed)})
	if _tween == null or not _tween.is_running():
		_set_money(int(st.get("money", 0)))
	_layout()
	if UiKit.text_w(_info_l) > _info_l.size.x:   # 안 들어가면 날씨 글을 뺀다(아이콘이 날씨를 보임)
		_info_l.text = _date_short
	UiKit.fit_font(_info_l, _info_l.size.x)
	UiKit.fit_font(_money_l, _money_l.size.x)


func _gauge(k: String, v: int, frac: float, extra: String) -> void:
	_gauges[k].set_value("%s %d" % [Data.text("hud." + k), v], frac, extra)


func _set_money(v: int) -> void:
	_shown = v
	_money_l.text = UiKit.short(v) if v != 0 else "0"
	UiKit.fit_font(_money_l, _money_l.size.x)


func _on_money(delta: int) -> void:
	if _tween != null:
		_tween.kill()
	var to := int(Game.state.get("money", 0))
	var sec := Juice.cfg("money_count_sec", 0.5) if delta > 0 else Juice.cfg("spend_count_sec", 0.3)
	_tween = Juice.count(self, _shown, to, sec, _set_money, Fmt.money_step(_shown, to))
	_tween.tween_callback(func() -> void: Juice.bounce(_money_l))
	if delta > 0:
		Sfx.play("money")


func money_label() -> Control:
	return _money_l
