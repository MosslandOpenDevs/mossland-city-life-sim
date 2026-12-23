extends Node
## 내 정보 판(컨셉 B 확정) 사진. 체력 30·배고픔 0·스트레스 26(표정 "지쳤어요")으로 맞추고
## 주민을 만난 상태(만남: 사장님 호감 17, 알파 4, 단칸방, 노점, 외상 있음)와 아무도 안 만난 상태(처음)를 찍음(390×844).
## 실행: 고도 --path . res://tests/shot_info.tscn
## 결과: test-output/game/first-version-screens/정보판_B확정_<만남|처음>.png

var main: Node
var out := ""


func _ready() -> void:
	out = ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	get_window().size = Vector2i(390, 844)
	SaveStore.path = "user://shot_info.json"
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
	Game.state["energy"] = 30
	Game.state["energy_at"] = Clock.now()
	Game.state["hunger"] = 0
	Game.state["stress"] = 26
	for case in ["만남", "처음"]:
		_set_case(case)
		main.refresh(true)
		await _wait(0.5)
		main.toggle("me")
		await _wait(0.8)
		await _shot("정보판_B확정_" + case)
		main.board.close()
		await _wait(0.4)
	print("SHOT 끝")
	SaveStore.remove()
	get_tree().quit()


func _set_case(case: String) -> void:
	var flags: Dictionary = Game.state["flags"]
	var vars: Dictionary = Game.state["vars"]
	if case == "만남":
		Game.state["likes"] = {"boss": 17, "alpha": 4}
		flags["day1_roomed"] = true
		Game.state["room"] = "jjokbang"
		vars["last_job"] = "stall"
		Game.state["money"] = 12000
		Game.state["owed"] = 8000
	else:
		Game.state["likes"] = {}
		flags.erase("day1_roomed")
		vars.erase("last_job")
		Game.state["money"] = 3000
		Game.state["owed"] = 0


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
