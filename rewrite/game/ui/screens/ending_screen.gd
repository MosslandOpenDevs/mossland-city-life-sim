class_name EndingScreen
extends Control
## 7편 결말(SCREEN_PLAN 26): 저장 성공 → 마지막 사진과 '{이름}, {나이}세에 은퇴했다.' 또는 '여든 번째 생일 아침, {이름}의 이야기가 끝났다.'
## → [성적표] [앨범] [새 인생]. 재접속하면 같은 화면(찍는 연출 없이)으로 돌아온다. 끝난 인생은 읽기 전용이다.
## 기록 저장에 실패하면 진행을 잠그고 '기록을 저장하지 못했어.' [다시 저장]만 보인다(같은 결과로 다시 시도).
## 연출(fresh): 어둠 → 셔터 번쩍 → 사진이 기울어 떨어지며 드러남 → 문구가 한 글자씩 → 단추. 누르면 끝 값으로 넘긴다.

var fresh := true
var _box: VBoxContainer


func _init(p_fresh: bool = true) -> void:
	fresh = p_fresh


func _ready() -> void:
	var m := MarginContainer.new()
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 40)
	m.add_theme_constant_override("margin_top", 64)
	m.add_theme_constant_override("margin_bottom", 40 + WebEnv.safe_bottom())
	add_child(UiKit.fill(m))
	_box = UiKit.vbox(20)
	m.add_child(_box)
	build()


func build() -> void:
	UiKit.clear(_box)
	var s := Game.state
	if s == null or s.ended.is_empty():
		return
	if Game.end_failed:
		_failed()
		return
	var e := s.ended
	var line := UiKit.label(str(e.get("line", "")), UiKit.FS_TITLE, UiKit.TEXT)
	line.name = "EndLine"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(line)
	var last := Album.get_photo(e.get("photos", []), "last")
	var center := CenterContainer.new()
	var pv := PhotoView.new(last, 440.0)
	pv.name = "EndPhoto"
	center.add_child(pv)
	_box.add_child(center)
	var cap := UiKit.label(str(last.get("caption", "")), UiKit.FS_BODY, UiKit.TEXT)
	cap.name = "EndCaption"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(cap)
	var sub := UiKit.label("%s · %s" % [Fmt.when(int(e.get("t", 0))), str(last.get("place_name", ""))], UiKit.FS_SMALL, UiKit.SUB)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(sub)
	var helper := UiKit.label("%s\n%s" % [Helper.who(), Helper.line("H32")], UiKit.FS_SMALL, UiKit.SUB)
	helper.name = "EndHelper"
	_box.add_child(helper)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(gap)
	var row := UiKit.hbox(16)
	var rep := UiKit.expand(UiKit.button(Ending.ui("report"), "plain", UiKit.BTN_H)) as Button
	rep.name = "EndReport"
	rep.pressed.connect(func() -> void: App.me.push(AlbumPage.new(Game.state.ended, false, "report")))
	row.add_child(rep)
	var alb := UiKit.expand(UiKit.button(Ending.ui("album"), "plain", UiKit.BTN_H)) as Button
	alb.name = "EndAlbum"
	alb.pressed.connect(func() -> void: App.me.push(AlbumPage.new(Game.state.ended, false, "photos")))
	row.add_child(alb)
	_box.add_child(row)
	var nl := UiKit.button(Ending.ui("new_life"), "primary", UiKit.BTN_H)
	nl.name = "EndNewLife"
	nl.pressed.connect(func() -> void: App.me.show_base(CharSelectScreen.new(true)))
	_box.add_child(nl)
	if fresh:
		fresh = false
		_juice(pv, line, cap, [sub, helper, row, nl])


func _failed() -> void:
	var t := UiKit.label(Ending.ui("save_fail"), UiKit.FS_TITLE, UiKit.TEXT)
	t.name = "EndFail"
	_box.add_child(t)
	var b := UiKit.button(Ending.ui("save_retry"), "primary", UiKit.BTN_H)
	b.name = "EndRetry"
	b.pressed.connect(func() -> void:
		Game.commit_ending()
		build())
	_box.add_child(b)


## 사진이 찍히는 순간: 셔터 → 사진이 기울어 떨어짐 → 문구 타자 → 단추가 차례로.
func _juice(pv: PhotoView, line: Label, cap: Label, rest: Array) -> void:
	if not Motion.moving():
		return
	pv.juice_snap(0.15)
	pv.pivot_offset = pv.custom_minimum_size / 2.0
	pv.rotation = deg_to_rad(-9.0)
	pv.scale = Vector2(1.18, 1.18)
	pv.modulate.a = 0.0
	var t := Motion.tween_for(pv, "drop")
	t.set_parallel(true)
	t.tween_property(pv, "modulate:a", 1.0, 0.2)
	t.tween_property(pv, "rotation", deg_to_rad(-2.5), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(pv, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for l: Label in [line, cap]:
		l.visible_ratio = 0.0
	var tl := Motion.tween_for(line, "type")
	tl.tween_interval(0.9)
	tl.tween_property(line, "visible_ratio", 1.0, 1.0)
	tl.tween_property(cap, "visible_ratio", 1.0, 0.7)
	for i in rest.size():
		var c: Control = rest[i]
		c.modulate.a = 0.0
		var tr := Motion.tween_for(c, "show")
		tr.tween_interval(2.4 + 0.12 * i)
		tr.tween_property(c, "modulate:a", 1.0, 0.3)
