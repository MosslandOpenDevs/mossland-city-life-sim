class_name PhoneParts
## 모스폰 조각(ui/phone_screen.gd가 쓴다): 단색 상자, 글, 시계 위젯, 앱 칸(새 알림 수 숫자), 소식 한 줄. 누르면 on_cmd(cmd).


static func flat(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	return s


static func label(text: String, fs: int, col: Color, bold: bool = false) -> Label:
	var l := UiStyle.label(text, "body", "text", bold)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 시계 위젯: 큰 시각 · 날씨, 날짜, 새 소식 요약(누르면 소식 앱).
static func widget(w: Dictionary, on_cmd: Callable) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(456, 176)
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, flat(scrim(k == "pressed"), 28))
	b.pressed.connect(func() -> void: on_cmd.call(w.get("cmd", {})))
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 26)
	m.add_theme_constant_override("margin_top", 18)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(col)
	var r := HBoxContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(r)
	var t := label(str(w.get("time", "")), 38, Color.WHITE, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	var ic := TextureRect.new()
	ic.texture = UiStyle.icon(str(w.get("weather_icon", "")))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(40, 40)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(ic)
	r.add_child(label(" " + str(w.get("weather", "")), 26, Color.WHITE))
	col.add_child(label(str(w.get("date", "")), 22, Color(1, 1, 1, 0.7)))
	var sm := label(str(w.get("summary", "")), 22, Color.WHITE)
	sm.name = "summary"   # 종 숫자와 같은 값(PhoneScreen이 읽음 처리 때 고침)
	col.add_child(sm)
	return b


## 배경화면 위 글 바탕: 단색 반투명(낮 풀밭·하늘에서도 흰 글이 읽히게). 눌림은 조금 더 진하게.
static func scrim(pressed: bool = false) -> Color:
	var c := UiStyle.color("phone_scrim")
	return c.darkened(0.25) if pressed else c


## 닫기 단추: 어두운 단색 동그라미(지름 close_d) 안에 코드로 그린 ✕, 누름 칸 close_hit. 이름 "Close".
static func close_button() -> Button:
	var ui: Dictionary = UiStyle.cfg().get("phone_ui", {})
	var d := float(ui.get("close_d", 56))
	var hit := float(ui.get("close_hit", 88))
	var b := Board.shape_button("x")
	b.name = "Close"
	b.custom_minimum_size = Vector2(hit, hit)
	b.size = Vector2(hit, hit)
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", flat(UiStyle.color("phone_close_bg"), int(d / 2.0)))
	disc.position = Vector2(hit - d, hit - d) * 0.5
	disc.size = Vector2(d, d)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(disc)
	b.move_child(disc, 0)   # 동그라미 위에 ✕ 선
	return b


## 종 단추(누름 칸 88): 단색 반투명 동그라미 56 위에 2D 종 아이콘, 새 소식이 있으면 오른쪽 위에 숫자 동그라미. 이름 "Bell".
static func bell_button(unread: int) -> Button:
	var b := Button.new()
	b.name = "Bell"
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(88, 88)
	b.size = Vector2(88, 88)
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", flat(scrim(), 28))
	disc.position = Vector2(16, 16)
	disc.size = Vector2(56, 56)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(disc)
	var ic := TextureRect.new()
	ic.texture = UiStyle.icon("bell")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(26, 26)
	ic.size = Vector2(36, 36)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	var badge := PanelContainer.new()
	badge.name = "Badge"
	var bs := flat(Color("#FF5B5B"), 999)
	bs.content_margin_left = 9
	bs.content_margin_right = 9
	badge.add_theme_stylebox_override("panel", bs)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(label("", 22, Color.WHITE, true))
	badge.position = Vector2(52, 6)
	b.add_child(badge)
	Juice.press(b)
	set_bell(b, unread)
	return b


## 종 위 숫자를 바꾼다(0이면 숫자 동그라미 없음).
static func set_bell(b: Button, unread: int) -> void:
	var badge: Control = b.get_node("Badge")
	badge.visible = unread > 0
	(badge.get_child(0) as Label).text = str(unread)


## 앱 한 칸: 단색 둥근 바탕(92) 위 앱 그림, 아래 이름(독은 이름 없음), 새 알림 수는 오른쪽 위 숫자만.
static func app_cell(a: Dictionary, named: bool, on_cmd: Callable) -> Control:
	var cell := VBoxContainer.new()
	cell.custom_minimum_size = Vector2(114.0, 150.0 if named else 128.0)
	cell.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.add_theme_constant_override("separation", 8)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(92.0, 92.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, flat(Color(str(a.get("color", "#5D6BE0"))).darkened(0.15 if k == "pressed" else 0.0), 24))
	Juice.press(b)   # 눌림 0.96 -> 1.0(모든 단추 같은 값)
	b.pressed.connect(func() -> void: on_cmd.call(a.get("cmd", {})))
	var art := TextureRect.new()
	art.texture = UiStyle.tex(str(a.get("art", "")))
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = Vector2(14, 14)
	art.size = Vector2(64, 64)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	var n := int(a.get("count", 0))
	if n > 0:
		var badge := PanelContainer.new()
		var bs := flat(Color("#FF5B5B"), 999)
		bs.content_margin_left = 9
		bs.content_margin_right = 9
		badge.add_theme_stylebox_override("panel", bs)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(label(str(n), 22, Color.WHITE, true))
		badge.position = Vector2(92.0 - 26, -12)
		b.add_child(badge)
	cell.add_child(b)
	if named:
		var l := label(str(a.get("title", "")), 22, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var pill := PanelContainer.new()   # 이름 뒤 반투명 단색 바탕(낮 풀밭 위에서도 읽힘)
		var ps := flat(Color(0, 0, 0, 0), 14)   # 배경화면이 없어 이름 바탕 없음
		ps.content_margin_left = 10
		ps.content_margin_right = 10
		ps.content_margin_top = 1
		ps.content_margin_bottom = 1
		pill.add_theme_stylebox_override("panel", ps)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(l)
		cell.add_child(pill)
	return cell


## 소식 한 줄: 머리("오늘"/"이전"), 접힌 묶음("n개 더 보기"), 또는 [앱 그림 44] "앱 · 상대 시각" + 본문(×n) + [가기].
static func news_row(r: Dictionary, on_cmd: Callable) -> Control:
	if r.has("head"):
		var h := label(str(r["head"]), 22, Color(1, 1, 1, 0.6), true)
		return h
	if r.has("more"):
		var m := UiStyle.button(str(r["more"]), "small")
		m.pressed.connect(func() -> void: on_cmd.call(r.get("cmd", {})))
		return m
	var p := PanelContainer.new()
	var ps := flat(Color("#1A2133"), 22)
	ps.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", ps)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	p.add_child(row)
	if r.has("app"):
		var ad := app_def(str(r["app"]))
		var ic := Panel.new()
		ic.custom_minimum_size = Vector2(44, 44)
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		ic.add_theme_stylebox_override("panel", flat(Color(str(ad.get("color", "#5D6BE0"))), 12))
		var art := TextureRect.new()
		art.texture = UiStyle.tex(str(ad.get("art", "")))
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.position = Vector2(6, 6)
		art.size = Vector2(32, 32)
		ic.add_child(art)
		row.add_child(ic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	if r.has("app_name"):
		col.add_child(label("%s · %s" % [str(r["app_name"]), str(r.get("when", ""))], 22, Color(1, 1, 1, 0.6)))
	var t := label(str(r.get("text", "")) + ("  " + str(r["same"]) if str(r.get("same", "")) != "" else ""), 26, Color.WHITE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	var c: Dictionary = r.get("cmd", {})
	if not c.is_empty():
		var go := UiStyle.button(str(r.get("cmd_text", "")), "small")
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.pressed.connect(func() -> void: on_cmd.call(c))
		col.add_child(go)
	return p


static func app_def(id: String) -> Dictionary:
	for a in Data.dict("world/apps").get("apps", []):
		if str((a as Dictionary).get("id", "")) == id:
			return a
	return Data.dict("world/apps")["apps"][0] if id == "system" else {}
