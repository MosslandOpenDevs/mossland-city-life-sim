extends Node
## 누름 효과·그림자 없음 확인 사진(2026-12-17, 창을 띄워 찍음 390×844).
## 칸마다 [누르는 중 | 뗀 뒤] 두 장을 옆으로 붙여 한 장: test-output/game/first-version-screens/누름효과_<곳>.png, 도구줄_누름_<id>.png
## 그림자 없음: 그림자없음_<곳>.png(카드·확인창·판·휴대폰·지도)
## 실행: 고도 --path . res://tests/shot_press.tscn

var main: Node
var out := ""


func _ready() -> void:
	out = ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	get_window().size = Vector2i(390, 844)
	SaveStore.path = "user://shot_press.json"
	SaveStore.remove()
	Sfx.muted = true
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	_find(main.over, "TitleView").started.emit()
	await _to_home()
	await _finish_talk()
	Game.state["money"] = 30000   # 밥 판 카드가 "돈이 모자라요"로 흐려지지 않게
	Game.set_flag("ui_phone_button", true)
	main.refresh(true)
	await _wait(0.5)
	# 도구 줄 5칸: 누르고 뗀 뒤(연 판 표시)
	for id in SideRail.IDS:
		await _press("도구줄_누름_" + id, main.frame.rail.button(id))
		main.board.close()
		main.cards.close()
		await _wait(0.6)
	# 위 줄·내 카드
	await _press("누름효과_날씨", main.top._info)
	main.cards.close()
	await _wait(0.5)
	await _press("누름효과_돈", main.top._money)
	main.cards.close()
	await _wait(0.5)
	await _press("누름효과_톱니", main.top._gear)
	main.board.close()
	await _wait(0.6)
	await _press("누름효과_내카드", main.top._face)
	main.board.close()
	await _wait(0.6)
	await _press("누름효과_게이지", main.top.cell("energy"))
	main.cards.close()
	await _wait(0.5)
	# 아래 바 4칸
	for id in BottomBar.IDS:
		await _press("누름효과_아래바_" + id, main.frame.bottom.button(id))
		if id != "rest":
			main.board.close()
			await _wait(0.6)
	# 판 안 카드 단추와 판 X (밥 판)
	main.board.close()
	await _wait(0.5)
	main.toggle("food")
	await _wait(0.7)
	var card_btn: Button = null
	for b in main.board._panel.find_children("*", "Button", true, false):   # 판 안에서 가장 넓은 칸(행동 카드)
		var bb := b as Button
		if bb.is_visible_in_tree() and bb.name != "Close" and (card_btn == null or bb.get_global_rect().get_area() > card_btn.get_global_rect().get_area()):
			card_btn = bb
	if card_btn != null:
		await _hold_only("누름효과_판카드", card_btn)
	await _shot_one("그림자없음_판")
	await _press("누름효과_판X", _visible_close(main.board))
	await _wait(0.6)
	# 세부 카드 X (수첩)
	main.frame.rail.button("diary").pressed.emit()
	await _wait(0.6)
	await _press("누름효과_카드X", _visible_close(main.over))
	await _wait(0.5)
	# 휴대폰: 앱 아이콘
	main.open_board("phone", "", true)
	await _wait(0.9)
	await _shot_one("그림자없음_휴대폰")
	var app: Button = null
	var ph: Node = main.board._phone
	if ph != null:
		for b in ph.find_children("*", "Button", true, false):
			var bb := b as Button
			if bb.is_visible_in_tree() and bb.size.x >= 80.0 and bb.size.x <= 200.0 and bb.size.y >= 80.0:
				app = bb
				break
	if app != null:
		await _hold_only("누름효과_휴대폰앱", app)
	main.board.close()
	await _wait(0.6)
	# 지도
	main.open_board("map")
	await _wait(0.9)
	await _shot_one("그림자없음_지도")
	main.board.close()
	await _wait(0.6)
	# 사건 카드·확인창
	await _play_talk()
	(main.talk as TalkView).show_card("res://assets/art/events/ev_first_pay.webp", [{"kind": "line", "who": "narration", "style": "card_title", "text": "첫 알바비가 들어왔다!", "scene": "sp_talk"}], false)
	await _wait(0.8)
	await _shot_one("그림자없음_카드")
	var ev: Node = _find(main, "EventCard")
	if ev != null:
		ev.done.emit()
		ev.queue_free()
	await _finish_talk()
	var rc: ConfirmCard = main.dev.ask_reset()
	await _wait(0.6)
	await _shot_one("그림자없음_확인창")
	rc.queue_free()
	print("SHOT 끝")
	SaveStore.remove()
	get_tree().quit()


func _visible_close(root: Node) -> Button:
	for b in root.find_children("Close", "Button", true, false):
		if (b as Button).is_visible_in_tree():
			return b
	return null


## 누르는 중(손 대고 0.08초) 한 장 + 뗀 뒤 0.6초 한 장을 옆으로 붙인다.
func _press(name: String, c: Control) -> void:
	if c == null:
		print("SHOT 없음 ", name)
		return
	var pos := c.get_global_rect().get_center()
	_mouse(pos, true)
	await _wait(0.08)
	await RenderingServer.frame_post_draw
	var a := get_viewport().get_texture().get_image()
	_mouse(pos, false)
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	_save_pair(name, a, b)


## 누르는 중 한 장 + 손을 칸 밖으로 빼고 뗀 뒤(누름 취소, 화면 그대로) 한 장.
func _hold_only(name: String, c: Control) -> void:
	var pos := c.get_global_rect().get_center()
	_mouse(pos, true)
	await _wait(0.08)
	await RenderingServer.frame_post_draw
	var a := get_viewport().get_texture().get_image()
	var mv := InputEventMouseMotion.new()
	mv.position = Vector2(2, 2)
	mv.global_position = mv.position
	mv.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(mv, true)
	_mouse(Vector2(2, 2), false)
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	_save_pair(name, a, b)


func _save_pair(name: String, a: Image, b: Image) -> void:
	var img := Image.create(a.get_width() * 2 + 8, a.get_height(), false, a.get_format())
	img.fill(Color(1, 0, 1))
	img.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
	img.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width() + 8, 0))
	img.save_png(out + name + ".png")
	print("SHOT ", name)


func _mouse(pos: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = pos
	e.global_position = pos
	get_viewport().push_input(e, true)


func _shot_one(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("SHOT ", name)


func _play_talk() -> void:
	ScriptDB._scenes["sp_talk"] = {"screen": "place", "place": "", "display": "dialogue", "speakers": [], "lines": [{"who": "narration", "text": "시험 줄."}]}
	main.talk.play("sp_talk")
	await _wait(0.3)


func _to_home() -> void:
	for guard in 600:
		await _wait(0.03)
		var form: Node = _find(main.over, "FormView")
		if form != null:
			form._submit()
			continue
		var card: EventCard = _find(main, "EventCard") as EventCard
		if card != null:
			card.done.emit()
			card.queue_free()
			continue
		var tv: TalkView = main.talk
		if not tv.visible:
			if int(Game.state.get("money", 0)) > 0:
				break
			continue
		if tv._intro_choices.get_child_count() > 0:
			tv._pick(int(tv._intro_choices.get_child(0).get_meta("index")))
		elif tv._box.has_choices:
			tv._box.picked.emit(maxi(0, tv._box.single_index()))
		elif not tv._waiting:
			tv._advance()
	await _wait(0.5)
	main.board.close()
	main.cards.close()
	await _wait(0.8)


func _finish_talk() -> void:
	for guard in 60:
		var tv: TalkView = main.talk
		if not tv.visible:
			break
		if tv._box.has_choices:
			tv._box.picked.emit(maxi(0, tv._box.single_index()))
		elif not tv._waiting:
			tv._advance()
		await get_tree().process_frame
	await _wait(0.3)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _find(root: Node, cls: String) -> Node:
	for c in root.find_children("*", "", true, false):
		var sc: Script = c.get_script()
		if sc != null and sc.get_global_name() == cls:
			return c
	return null
