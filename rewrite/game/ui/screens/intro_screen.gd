class_name IntroScreen
extends Control
## 03 이주와 숙소. 사장님 두 줄 뒤 [숙소로 가기] 또는 [다음부터 안내 생략]. 생략해도 숙소·자금·기간은 그대로.


func _ready() -> void:
	var it: Dictionary = Db.text("intro")
	var m := MarginContainer.new()
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 40)
	m.add_theme_constant_override("margin_top", 80)
	m.add_theme_constant_override("margin_bottom", 48)
	add_child(UiKit.fill(m))
	var v := UiKit.vbox(24)
	m.add_child(v)
	v.add_child(UiKit.label(str(it["header"]), UiKit.FS_TITLE, UiKit.TEXT))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	var card := UiKit.card(32)
	var cv := UiKit.vbox(14)
	cv.add_child(UiKit.label(str(it["speaker"]), UiKit.FS_BODY, UiKit.SUB))
	for ln: String in it["lines"]:
		cv.add_child(UiKit.label(ln, UiKit.FS_TITLE))
	card.add_child(cv)
	v.add_child(card)
	var s := Game.state
	v.add_child(UiKit.label("%s · 현금 %s · 무료 숙소 %d일" % [s.name, Fmt.won(s.cash), Life.lodging_days_left(s)], UiKit.FS_SMALL, UiKit.SUB))
	var gap2 := Control.new()
	gap2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap2)
	var go := UiKit.button("숙소로 가기", "primary", UiKit.BTN_H)
	go.name = "GoLodging"
	go.pressed.connect(func() -> void: App.me.start_play())
	v.add_child(go)
	var skip := UiKit.button("다음부터 안내 생략", "plain", UiKit.BTN_H)
	skip.pressed.connect(func() -> void:
		Game.settings["skip_intro"] = true
		Game.save_settings()
		App.me.start_play())
	v.add_child(skip)
