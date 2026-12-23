extends Node
## 모스폰 사진(창을 띄워 찍음). 400×780 창. 결과: test-output/game/first-version-screens/230~231_*.png

var main: Node
var out := ""


func _ready() -> void:
	out = ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	get_window().size = Vector2i(400, 780)
	SaveStore.remove()
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	var title: Node = _find(main.over, "TitleView")
	title.started.emit()
	for guard in 80:
		await get_tree().create_timer(0.05).timeout
		if int(Game.state.get("money", 0)) > 0:
			break
		var form: Node = _find(main.over, "FormView")
		if form != null:
			form._submit()
			continue
		var tv: TalkView = main.talk
		if tv.visible and tv._intro_choices.get_child_count() > 0:
			tv._pick(0)
		elif tv.visible and tv._box.has_choices:
			tv._box.picked.emit(0)
		elif tv.visible:
			tv._advance()
	await get_tree().create_timer(1.5).timeout
	# 첫 일 뒤 장면을 모두 넘기고 집세 이야기를 바로 튼다
	for guard in 40:
		_close_cards()
		var tv: TalkView = main.talk
		if not tv.visible:
			break
		if tv._box.has_choices:
			tv._box.picked.emit(tv._box._choices.get_child_count() - 1)
		else:
			tv._advance()
		await get_tree().create_timer(0.05).timeout
	_close_cards()
	main.board.close()
	await get_tree().create_timer(0.5).timeout
	main.refresh(true)
	main.open_board("phone")   # 처음: 휴대폰 첫 안내(phone.open)가 기기를 덮지 않아야 함
	await get_tree().create_timer(0.8).timeout
	for guard in 20:
		var tv: TalkView = main.talk
		if not tv.visible:
			break
		if tv._box.has_choices:
			tv._box.picked.emit(0)
		else:
			tv._advance()
		await get_tree().create_timer(0.1).timeout
	main.board.close()
	await get_tree().create_timer(0.4).timeout
	Game.notify("NPC 골목 붕어빵 가게 밑 지하 단칸방이 비어 있어요.")
	Game.notify("NPC 골목 붕어빵 가게 밑 지하 단칸방이 비어 있어요.")
	Game.notify("오늘 도시 날씨는 맑음이에요.")
	# 기기 그림 휴대폰 홈과 알림 목록(2026-12-16): 230~
	await _phone_set(13, "230_휴대폰_기기.png", "231_휴대폰_알림.png")
	# QA 고침 확인: 체력 100·돈 20만 8천·시그널 타워(상황 판 + 칩 자리 + 아래 칸 아이콘), 흐림 덧칠
	Game.state["energy"] = 100.0
	Game.state["energy_at"] = Clock.now()
	Game.state["money"] = 208000
	Game.state["district"] = "signal_tower"
	Game.dev_weather = "cloudy"
	main.refresh(true)
	Toast.show_text("걷기 · 체력 -12 · 배고픔 +6")
	await get_tree().create_timer(0.6).timeout
	await _shot("232_QA_상단_시그널타워.png")
	Game.dev_weather = ""
	Clock.dev_offset = 0.0
	get_tree().quit()


## 시각을 맞추고 휴대폰 홈을 찍고, 종을 눌러 알림 목록을 찍는다.
func _phone_set(hour: int, home_png: String, notice_png: String) -> void:
	var h_now := int(Clock.date_of(Clock.real_now()).get("hour", 0))
	Clock.dev_offset = float(posmod(hour - h_now, 24)) * 3600.0
	main.open_board("phone", "", true)
	await get_tree().create_timer(0.7).timeout
	await _shot(home_png)
	var ph: PhoneScreen = main.board._phone
	ph._bell.pressed.emit()
	await get_tree().create_timer(0.6).timeout
	await _shot(notice_png)
	main.board.close()
	await get_tree().create_timer(0.4).timeout


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute((out + name).get_base_dir())
	img.save_png(out + name)


## 앱 첫 안내 대화가 뜨면 넘긴다(사진은 앱 화면만).
func _drain() -> void:
	var tv: TalkView = main.talk
	for guard in 20:
		if not tv.visible:
			return
		if tv._box.has_choices:
			tv._box.picked.emit(0)
		else:
			tv._advance()


func _close_cards() -> void:
	var card: Node = _find(main, "EventCard")
	while card != null:
		card.done.emit()
		card.get_parent().remove_child(card)
		card.queue_free()
		card = _find(main, "EventCard")


func _find(root: Node, cls: String) -> Node:
	for c in root.get_children():
		if (c.get_script() != null and (c.get_script() as Script).get_global_name() == cls):
			return c
		var f := _find(c, cls)
		if f != null:
			return f
	return null
