class_name TitleScreen
extends Control
## 01 시작. 기록이 있으면 [이어하기]가 첫 번째(이름·위치·날짜와 시각).


func _ready() -> void:
	var m := MarginContainer.new()
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 56)
	m.add_theme_constant_override("margin_top", 80)
	m.add_theme_constant_override("margin_bottom", 64)
	add_child(UiKit.fill(m))
	var v := UiKit.vbox(20)
	m.add_child(v)
	var t := LogoView.new(str(Db.text("title")), UiTheme.logo())
	t.name = "Logo"
	v.add_child(t)
	var sub := UiKit.label("가상 계획도시에 이주해 시작하는 한 사람의 인생", UiKit.FS_SMALL, UiKit.SUB)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	if Game.has_save():
		var c := UiKit.wrap(UiKit.button("이어하기\n" + Game.save_summary(), "primary", 120))   # 긴 요약은 줄을 바꿔 화면 폭을 밀지 않는다
		c.name = "Continue"
		c.pressed.connect(func() -> void:
			if Game.load_life():
				App.me.start_play())
		v.add_child(c)
	var n := UiKit.button("새 인생 시작", "plain" if Game.has_save() else "primary", 88)
	n.name = "NewLife"
	n.pressed.connect(func() -> void: App.me.show_base(CharSelectScreen.new()))
	v.add_child(n)
	var h := UiKit.button("플레이 방법", "plain", UiKit.BTN_H)
	h.pressed.connect(func() -> void: App.me.open("howto"))
	v.add_child(h)
	var gap2 := Control.new()
	gap2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap2)
	var legal := UiKit.label(str(Db.text("legal")), UiKit.FS_SMALL, UiKit.SUB)
	legal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(legal)
