class_name MainCards
extends RefCounted
## main.gd에서 떼어 낸 "세부 카드" 길(기획 19번): 위 상태(알약·돈·게이지·타이머)·도구 줄(수첩·묻기)·말풍선·상황 판을 누르면 카드 하나(DetailCard)를 연다.
## 같은 칸을 다시 누르면 닫힘, 열린 채 다른 칸을 누르면 그 칸 카드로 바로 바꿔 엶(디렉터 결정 4).
## 카드 단추: act(행동, 카드는 열린 채 값만 새로·장면이 뜨면 닫힘), ride(지도에서 그 구역), open(판), grid(아래 바 그 칸에 잠깐 테), talk(대화).

var m   # main(타입 없이)
var card: DetailCard
var _key := ""


func _init(main_node) -> void:
	m = main_node


## 위 상태·도구 줄·아래 바·장면·대화 신호를 잇는다(main._build에서 한 번).
func wire() -> void:
	m.top.cell_pressed.connect(func(kind: String, arg: String, at: Rect2) -> void: open(kind, arg, at))   # 위 상태는 대화 중에도 카드(19번 D5)
	m.top.settings_pressed.connect(func() -> void: m.toggle("settings"))
	# 2026-12-17 QA: 대화 중에도 판 단추(내 카드·도구 줄·아래 바)는 판을 열고 닫는다(대사만 넘어가던 것). 대화를 끊는 장면은 main._play_hook이 막는다.
	m.top.me_pressed.connect(func() -> void:
		close()
		m.toggle("me"))
	m.frame.rail.pressed_id.connect(func(id: String) -> void:
		if id == "diary" or id == "ask":   # 수첩·묻기는 세부 카드
			if m.board.is_open:
				m.board.close()
			open(id, "", m.frame.rail.button(id).get_global_rect())
			if is_open() and _key == id + ":":   # 연 판 표시(옅은 주황 동그라미)를 판과 같게
				m.frame.rail.set_active(id)
		else:
			close()
			m.toggle(id))
	m.frame.bottom.pressed_id.connect(func(id: String) -> void:   # 아래 4칸: 지금 장소에서 할 수 있는 것 판
		close()
		m.toggle(id))
	m.place.board_pressed.connect(func(at: Rect2) -> void:
		if not m.talk.visible:
			open("news", "", at))
	m.talk.visibility_changed.connect(func() -> void:
		m.place.set_quiet(m.talk.visible)
		m.moves.fit_board())
	m.talk._box.resized.connect(m.moves.fit_board)
	m.talk._box.extent_changed.connect(m.moves.fit_board)
	m.talk._box.visibility_changed.connect(m.moves.fit_board)
	m.talk.sheet_said.connect(func(text: String) -> void:   # display sheet: 열린 탈것 시트 위 한 줄
		if m.board._map_screen != null:
			m.board._map_screen.say(text)
		else:
			Toast.show_text(text))
	m.place.name_pressed.connect(func(who: String, at: Rect2) -> void: open("person", who, at))
	m.place.resident_pressed.connect(func(who: String) -> void:   # 주민 누름(그림·대사 줄): 장면 -> 주된 일 세부 카드
		close()
		if m._play_hook("tap." + who):
			return
		if m.place.resident_act() != "":
			open("job", m.place.resident_act(), m.place.get_global_rect()))


func is_open() -> bool:
	return card != null and is_instance_valid(card) and not card.is_closing()


func close() -> void:
	if is_open():
		card.close()
	_key = ""


static func build(kind: String, arg: String) -> Dictionary:
	var st: Dictionary = Game.state
	match kind:
		"bank":
			return Details.wallet(st)
		"debt":
			return Details.debt(st)
		"settle", "goal_settle":
			return Details.settle(st)
		"today":
			return Details.today(st)
		"weather":
			return Details.weather(st)
		"week":
			return Details.week(st)
		"news":
			return Details.news()
		"goal":
			return Details.goal(st)
		"diary":
			return Details.diary(st)
		"ask":
			return ask(st)
		"timer":
			return DetailsAct.rest(st)
		"bar":
			return Details.bar(st, arg)
		"job":
			return DetailsAct.job(st, arg)
		"food":
			return DetailsAct.food(st, arg)
		"rest":
			return DetailsAct.rest(st)
		"place":
			return DetailsAct.place(st, str(st.get("district", "")), Places.current_id(st))
		"person":
			return DetailsAct.person(st, arg)
	return {}


## 묻기(도구 줄): 지금 가장 할 만한 일 하나(Menus.situation)와 금빛 단추. 미리 쓴 규칙으로 고를 뿐 실시간 생성 아님.
static func ask(st: Dictionary) -> Dictionary:
	var s := Menus.situation(st, Game.weather())
	var c: Dictionary = s.get("cmd", {})
	var spec := {"tag": Data.text("ask.tag"), "title": Data.text("ask.title"), "icon": "", "rows": [],
		"lines": [Data.text("ask.line") if not c.is_empty() else Data.text("ask.none")]}
	if not c.is_empty():
		spec["buttons"] = [{"text": str(s.get("text", "")), "cmd": c, "gold": true}]
	return spec


## 칸 하나를 눌렀다. at은 그 칸(전역).
func open(kind: String, arg: String, at: Rect2) -> void:
	var key := kind + ":" + arg
	if is_open():
		var same := key == _key
		close()
		if same:
			return
	var spec := build(kind, arg)
	if spec.is_empty():
		return
	if UiStyle.icon(str(spec.get("icon", ""))) == null and str(spec.get("face", "")) == "" and UiStyle.icon(kind) != null:
		spec["icon"] = kind   # 머리띠 아이콘이 없거나 그림이 없는 이름(수첩 "me")이면 도구 줄 아이콘(2026-12-17 수첩 아이콘 안 나오던 것)
	_key = key
	card = DetailCard.new()
	card.anchor = at
	card.avoid_top = m.top.get_global_rect().position.y + m.top.bottom_y()
	card.avoid_bottom = m.frame.bottom.get_global_rect().position.y
	card.retap = _retap
	m.over.add_child(card)
	card.cmd.connect(_on_cmd)
	var mine := card
	card.closed.connect(func() -> void:
		_key = ""
		if card == mine:   # 다른 카드로 바뀐 뒤 늦게 닫힌 옛 카드는 표시를 건드리지 않는다
			m.frame.mark_owner(str(m.board.owner_id) if m.board.is_open else ""))
	card.open(spec)


## 밖을 눌러 닫았는데 그 자리가 다른 칸이면 그 칸을 바로 누른 것으로(누름 줄임).
func _retap(at: Vector2) -> void:
	for b in m.hud.find_children("*", "Button", true, false):
		var bb := b as Button
		if bb.is_visible_in_tree() and bb.get_global_rect().has_point(at) and bb.get_meta("aname", "") != "" and not m.board.is_open:
			bb.pressed.emit()
			return


func _on_cmd(c: Dictionary) -> void:
	if c.has("act"):
		var keep := _key
		await m.do_action(str(c["act"]))
		if is_open() and _key == keep and not m.talk.visible:   # 하고 나도 카드는 열린 채로, 값만 새로(19번 1-6)
			card.refill(build(keep.get_slice(":", 0), keep.get_slice(":", 1)))
		elif m.talk.visible:
			close()
	elif c.has("grid"):   # 관련 행동 보기: 아래 바 그 칸에 잠깐 테(다음에 누를 곳)
		var cell: Button = m.frame.bottom.button(str(c["grid"]))
		if cell != null:
			Juice.flash(cell)
	elif c.has("talk"):
		m.place.resident_pressed.emit(str(c["talk"]))
	elif c.has("ride"):
		m.open_board("map", str(c["ride"]))
	else:
		m.run_cmd(c)


## 누름 안내(원고 press-texts.md hint.press): 첫 돈 카드를 닫은 뒤 한 번. 골목이면 사장님 한마디(토스트), 다른 곳이면 문자.
func press_hint() -> void:
	if Game.has_flag("press_hint_seen") or m.talk.visible:
		return
	var f := Facts.build(Game)
	for h in Data.dict("text/press_ko").get("hint", []):
		var hd: Dictionary = h
		if not CondExpr.test(str(hd.get("if", "")), f):
			continue
		Game.set_flag("press_hint_seen", true)
		var text := str(hd.get("text", ""))
		var who := str(hd.get("who", ""))
		if text.begins_with("(문자)"):
			Game.notify(ScriptDB.speaker(who).get("name", "") + ": " + text.trim_prefix("(문자)").strip_edges())
		else:
			Toast.show_text(text, who)
		return
