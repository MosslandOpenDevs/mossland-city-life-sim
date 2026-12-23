class_name MainActs
extends RefCounted
## main.gd에서 떼어 낸 "행동 하나와 그 반응" 길(2026-12-16 UI 점검 회의 다).
## - 장소 행동(판의 금빛 단추)과 대본 효과 act(대화 안의 행동)가 같은 반응을 받는다: 돈 튀기(money_moved), after.<행동> 훅.
## - 행동 하나에 글 반응 하나: 한 행동에서 나온 훅은 묶음(group). main._run_hooks가 묶음에서 하나가 돌면 나머지를 건너뛴다.
## - 원고 장면이 없을 때의 사건 카드도 여기.

var m   # main(타입 없이: main의 함수·변수를 부름)
var _talk_acts: Array = []   # 대화 중 대본 효과 act로 한 행동(대화가 끝나면 after.<행동> 훅)
var _group := 0              # 훅 묶음 번호(행동 하나 = 묶음 하나)


func _init(main_node) -> void:
	m = main_node


## 장소 행동 하나: 다른 장소의 것이면 그리로 옮겨 가는 같은 전환 뒤, 규칙대로 하고, 그 자리에서 손맛, 뒤이어 훅 장면.
## 손맛을 기다리는 동안 다른 것을 눌렀으면(판의 쪽이 바뀜) 장면은 그 판을 닫을 때로 미룬다(늦게 뜬 장면이 누름을 덮지 않게).
func run(id: String) -> void:
	if m._acting:   # 같은 행동 두 번 눌림(손맛 기다리는 동안)
		return
	var pv := Rules.preview(id, Game.state, Game.weather(), Clock.now())
	if not bool(pv.get("ok", false)):
		Sfx.play("fail")
		Toast.show_text(str(pv.get("reason", "")))
		return
	m._acting = true
	var at := Places.of_action(Game.state, id)   # 다른 장소의 일·밥·잠이면 그 장소로 옮겨 가서 한 것(누름 수 그대로)
	if at != "" and at != Places.current_id(Game.state):
		if id == "sleep":
			m.board.close()
		await m.moves.walk_for_action(at)
	var p := Acts.do_action(Game, id)
	if not bool(p.get("ok", false)):
		m._acting = false
		Sfx.play("fail")
		Toast.show_text(str(p.get("reason", "")))
		return
	m.refresh(true)
	var kind := str(p["kind"])
	if kind in ["food", "job"] and m.board.current() in ["food", "work"]:   # 목록 판: 판은 연 채로, 무엇을 했는지 한 줄(UI규칙 7)
		var nm := str((Rules.food(str(pv["key"])) if kind == "food" else Rules.job(str(pv["key"]))).get("name", ""))
		Toast.show_text(Data.text("data_list.done", {"name": nm,
			"fx": ActionRow.preview_text({"money": p.get("money", pv["money"]), "energy": pv["energy"], "hunger": pv["hunger"], "stress": pv["stress"]})}))
	var snap := _board_snap()
	if str(p["kind"]) == "sleep":
		m.board.close()   # 잤으니 쉬기 판은 닫는다(자고 나면 방에 남음)
		await m.frame.sleep_fade()
	else:
		await m.frame.hold(Juice.cfg("money_float_sec", 0.8) * 0.75)   # 그 자리에서 돈이 튀어 오르는 것을 보고 나서 장면
	m._acting = false
	queue_act(id)
	for e in Game.events:
		m._hooks.append(e)
	Game.events.clear()
	if m.board.is_open and _board_snap() != snap:
		return   # 그 사이 다른 쪽을 열었음: 판을 닫을 때 돈다(board.closed)
	m._run_hooks()


func _board_snap() -> String:
	return "%s|%s|%s" % [m.board.is_open, m.board.owner_id, m.board.current()]


## 행동 하나의 반응 훅(after.<행동>, 밥이면 after.food)을 한 묶음으로 쌓는다.
func queue_act(id: String) -> void:
	_group += 1
	m._hooks.append({"hook": "after." + id, "group": _group})
	if id.begins_with("food."):
		m._hooks.append({"hook": "after.food", "group": _group})


## 가방 물건 쓰기처럼 판에서 바로 끝나는 행동: 반응 장면이 있으면 그것을 틀고 true.
func hooks_for(hook: String) -> bool:
	if ScriptDB.hook_scene(hook, Game) == "":
		return false
	_group += 1
	m._hooks.append({"hook": hook, "group": _group})
	m._run_hooks()
	return true


## 대본 효과 act(Game.acted): 대화 중에 한 행동. 돈 튀기는 money_moved가 하고, 반응 장면은 대화가 끝난 뒤.
func on_acted(r: Dictionary) -> void:
	if not bool(r.get("ok", false)):
		Sfx.play("fail")
		return
	var act := str(r.get("act", ""))
	Sfx.play("eat" if act.begins_with("use.") or act.begins_with("food.") else "tap")
	_talk_acts.append(r)


## 대화가 끝나면: 대화 중에 한 행동마다 after.<행동> 훅. 그 훅의 장면을 이번 대화에서 이미 봤으면 건너뜀.
func queue_talk_acts() -> void:
	for r in _talk_acts:
		var act := str((r as Dictionary).get("act", ""))
		if act.begins_with("use.") and ScriptDB.hook_scene("after." + act, Game) == "":   # 가방 물건: 반응 장면이 없으면 한 줄
			Toast.show_text(Data.text("board.item_ate", {"name": str(r.get("name", "")), "n": int(r.get("hunger", 0))}))
			continue
		var hooks := ["after." + act]
		if act.begins_with("food."):
			hooks.append("after.food")
		var seen := false
		for hk in hooks:
			for item in ScriptDB.hook_list(hk):
				for sid in (item if item is Array else [item]):
					seen = seen or m.talk.entered.has(str(sid))
		if not seen:
			queue_act(act)
	_talk_acts.clear()


## 원고 장면을 틀 수 없을 때의 사건 카드(data/text/cards_ko.json). 쓰러짐 대체 카드는 원고 collapse_outside 대신 수와 플래그를 맞춘다.
func fallback_card(key: String) -> bool:
	var c: Dictionary = (Data.dict("text/cards_ko").get("cards", {}) as Dictionary).get(key, {})
	if c.is_empty():
		return false
	var card := EventCard.new()
	m.over.add_child(card)
	card.done.connect(func() -> void:
		if key == "collapse":
			Game.add_count("collapse_count", 1)
			Game.set_flag("collapsed_now", false)
		m._run_hooks())
	card.open(Rules.art_path(str(c.get("art", ""))), EventCard.lines_from_data(c, Facts.build(Game)), key == "collapse")
	return true


## 설정 판 단추(main.run_cmd setting).
func setting(what: String) -> void:
	match what:
		"sound":
			Sfx.set_muted(not Sfx.muted)
		"motion":
			Juice.reduce_motion = not Juice.reduce_motion
		"dev":
			m.board.close()
			if m.dev != null:
				m.dev.open()
			return
		"reset":   # 확인 카드([그만두기]/[처음부터], 금빛 없음)
			var c := ConfirmCard.new()
			m.over.add_child(c)
			c.answered.connect(func(yes: bool) -> void:
				if yes:
					Game.wipe()
					m.get_tree().reload_current_scene())
			c.open(Data.text("confirm.reset_title"), Data.text("confirm.reset_line"), Data.text("confirm.reset_no"), Data.text("confirm.reset_yes"))
			return
	m.board.refresh()


## 대본 효과 ui(서류, 판 열기, 첫 지도).
func on_ui(what: String) -> void:
	if what == "name_age":   # 서류: 뒤는 모아 장면(위 띠·아래 바는 장면 bare 로 이미 숨김) 그대로, 서류를 낸 뒤에야 seen_welcome(닫았다 다시 오면 서류부터)
		Game.set_flag("seen_welcome", false)
		Game.save_game()
		var f := FormView.new()
		m.over.add_child(f)
		f.build()   # 트리에 붙인 뒤(전체 크기를 부모에서 받음)
		f.submitted.connect(func(n: String, age: int) -> void:
			Game.set_player(n, age)
			Game.set_flag("seen_welcome", true)
			Game.save_game()
			f.queue_free()
			m.talk.resume_replay())
	elif what in ["work", "food", "rest", "bag", "phone", "today", "me"]:   # 대본 효과 ui open <판>(예: 사장님 "다른 일 보기" -> 일 판)
		m.open_board(what, "", true)
	elif what.begins_with("travel:"):
		m.open_board("map", what.get_slice(":", 1))
		m.talk.box_at_top(true)   # 첫 지도 안내가 판 아래 [이동]을 가리지 않게


## 누르는 것 하나(Pages·세부 카드의 cmd): 행동, 이동, 지도 판(구역 고름), 물건 쓰기, 판 열기, 인물 카드, 설정.
func route(cmd: Dictionary) -> void:
	if cmd.has("act"):
		m.do_action(str(cmd["act"]))   # 판은 그대로(되풀이 한 번 누름)
	elif cmd.has("travel"):
		m.moves.travel(cmd)
	elif cmd.has("spot"):
		m.moves.walk_to(str(cmd["spot"]))
	elif cmd.has("ride"):
		m.open_board("map", str(cmd["ride"]))
	elif cmd.has("open"):
		m.open_board(str(cmd["open"]))
	elif cmd.has("goal"):   # 동네 지도 할 일 칸
		m.cards.open("goal", "", Rect2())
	elif cmd.has("person"):   # 지도의 주민 얼굴: 인물 카드
		m.cards.open("person", str(cmd["person"]), Rect2())
	elif cmd.has("board"):   # 다른 판의 세부로(휴대폰 앱의 여기 카드 -> 일·밥 판 세부)
		var bd: Array = cmd["board"]
		m.open_board(str(bd[0]))
		m.board.open_detail(str(bd[1]), str(bd[2]))
	elif cmd.has("notices_read"):   # 휴대폰 종 알림 목록을 읽음: 홈의 새 소식 표시도 바로
		m.refresh(true)
	elif cmd.has("app"):   # 휴대폰 앱(1나 맛집·일자리)
		m.open_board("phone", "", true)
		m.board.open_detail("app", str(cmd["app"]))
	elif cmd.has("item"):
		var r := Acts.use_item(Game, str(cmd["item"]))
		if bool(r.get("ok", false)):
			Sfx.play("eat")
			m.refresh(true)
			if Game.item_count(str(cmd["item"])) == 0 and m.board.current() == "item":
				m.board.back()   # 다 먹었으면 가방 목록으로
			if not hooks_for("after.use." + str(cmd["item"])):   # 행동 하나에 글 반응 하나: 장면이 없으면 한 줄
				Toast.show_text(Data.text("board.item_ate", {"name": str(r["name"]), "n": int(r["hunger"])}))
	elif cmd.has("setting"):
		setting(str(cmd["setting"]))
