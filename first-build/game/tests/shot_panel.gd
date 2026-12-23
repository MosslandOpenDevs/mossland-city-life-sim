extends Node
## 뜨는 판 한 벌(A 크림 시트) 사진. 창을 띄워 찍음 390×844.
## 실행: 고도 --path . res://tests/shot_panel.tscn
## 결과: test-output/game/first-version-screens/판A_<일|밥|쉬기|가방|수첩|수첩_한일|묻기|설정|내정보|돈|날씨|지도>.png

var main: Node
var out := ""


func _ready() -> void:
	out = ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	get_window().size = Vector2i(390, 844)
	SaveStore.path = "user://shot_panel.json"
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
	Game.state["money"] = 30000
	Game.set_flag("ui_phone_button", true)
	main.refresh(true)
	await _wait(0.5)
	for id in ["work", "food", "rest", "bag", "settings", "me"]:
		main.toggle(id)
		await _wait(0.8)
		await _shot("판A_" + {"work": "일", "food": "밥", "rest": "쉬기", "bag": "가방", "settings": "설정", "me": "내정보"}[id])
		main.board.close()
		await _wait(0.4)
	for id in ["diary", "ask"]:
		main.frame.rail.button(id).pressed.emit()
		await _wait(0.8)
		await _shot("판A_" + {"diary": "수첩", "ask": "묻기"}[id])
		main.cards.close()
		await _wait(0.4)
	for k in ["bank", "weather"]:
		main.cards.open(k, "", Rect2(100, 20, 60, 40))
		await _wait(0.8)
		await _shot("판A_" + {"bank": "돈", "weather": "날씨"}[k])
		main.cards.close()
		await _wait(0.4)
	main.toggle("map")
	await _wait(0.8)
	await _shot("판A_지도")
	if main.board.map_view != null:   # 동네 지도에서 장소 하나 고르기(아래 붙는 세부 카드)
		main.board.map_view.picked.emit("convenience")
		await _wait(0.8)
		await _shot("판A_지도_장소")
	main.board.close()
	await _wait(0.4)
	for id in Rules.actions_here(Game.state):   # 한 일 하나(오늘 일지에 줄이 생기게)
		var sid := str(id)
		if sid != "sleep":
			await main.do_action(sid)
			break
	await _finish_talk()
	for i in 20:
		var ev: Node = _find(main, "EventCard")
		if ev == null:
			break
		ev.done.emit()
		ev.queue_free()
		await _finish_talk()
	main.cards.close()
	main.board.close()
	await _wait(0.6)
	main.frame.rail.button("diary").pressed.emit()
	await _wait(0.8)
	await _shot("판A_수첩_한일")
	print("SHOT 끝")
	SaveStore.remove()
	get_tree().quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("SHOT ", name)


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
	for guard in 200:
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
