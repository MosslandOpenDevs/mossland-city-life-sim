extends Node
## 밥·일·쉬기 표 줄 목록 사진(ui/data_list.gd). 돈 3만, 배고픔 70, 스트레스 40, 체력 80으로 맞추고 판을 열어 찍고,
## 밥·일은 처음 되는 줄을 실제 누름으로 눌러 실행한 직후를 찍음(390×844).
## 실행: 고도 --path . res://tests/shot_list.tscn
## 결과: test-output/game/first-version-screens/목록A_<밥|일|쉬기>.png, 목록A_<밥|일>_누른뒤.png

var main: Node
var out := ""


func _ready() -> void:
	out = ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	get_window().size = Vector2i(390, 844)
	SaveStore.path = "user://shot_list.json"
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
	var names := {"food": "밥", "work": "일", "rest": "쉬기"}
	for pg in ["food", "work", "rest"]:
		_reset()
		if pg == "rest":   # 방을 얻은 뒤처럼: 집(NPC 골목)은 다른 동, 다음 잠까지 1시간 25분(남은 시간 알약)
			(Game.state["flags"] as Dictionary)["day1_roomed"] = true
			Game.state["sleep_ready_at"] = Clock.now() + 85 * 60
		main.refresh(true)
		await _wait(0.5)
		main.toggle(pg)
		await _wait(0.8)
		await _shot("목록A_" + str(names[pg]))
		if pg != "rest":
			var b := _pick_row()
			print("누름: ", b.get_meta("list_id") if b != null else "없음", " 배고픔 ", Game.state.get("hunger"), " 돈 ", Game.state.get("money"))
			if b != null:
				await _tap(b.get_global_rect().get_center())
				for i in 200:
					await _wait(0.05)
					if not main._acting:
						break
				await _wait(0.25)
				print("뒤: 판 열림 ", main.board.is_open, " 쪽 ", main.board.current(), " 배고픔 ", Game.state.get("hunger"), " 돈 ", Game.state.get("money"))
				await _shot("목록A_%s_누른뒤" % str(names[pg]))
				await _finish_talk()
		main.board.close()
		await _wait(0.5)
	print("SHOT 끝")
	SaveStore.remove()
	get_tree().quit()


func _reset() -> void:
	Game.state["money"] = 30000
	Game.state["hunger"] = 70
	Game.state["stress"] = 40
	Game.state["energy"] = 80
	Game.state["energy_at"] = Clock.now()


## 누를 줄: 처음 되는 줄(여기 > 같은 동 다른 장소 차례라 같은 동이면 걸어가서 먹음).
func _pick_row() -> Button:
	var first: Button = null
	for c in main.board.find_children("*", "Button", true, false):
		if not c.has_meta("list_id"):
			continue
		if first == null and c.modulate.a > 0.9:
			first = c
	return first


func _tap(pos: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		get_viewport().push_input(e, true)
		await get_tree().process_frame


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
	for guard in 400:
		var card: EventCard = _find(main, "EventCard") as EventCard
		if card != null and not card.is_queued_for_deletion():
			card.done.emit()
			card.queue_free()
			await _wait(0.2)
			continue
		var tv: TalkView = main.talk
		if not tv.visible:
			await _wait(0.3)
			if not tv.visible and _find(main, "EventCard") == null:
				break
			continue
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
