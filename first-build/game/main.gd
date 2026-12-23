extends Control
## 첫 장면. 화면 배치(HomeFrame: 장면 전체·위 상태·도구 줄·아래 4칸 바·판)와 덮개(대화, 세부 카드, 사건 카드, 토스트, 개발판)를 잇고 흐름을 돌린다.
## 흐름: [시작] -> 훅 start(인트로·서류·도착) -> 장소 화면. 장소 화면을 보일 때마다 훅 here.any(돌아왔을 때·정산·아침 묶음)
## -> here.<구역>. 행동·이동·잠 뒤에는 훅 after.<행동>(data/script/hooks.json).
## 위 상태·수첩·묻기는 세부 카드(screens/main_cards.gd), 도구 줄의 휴대폰·지도·가방과 아래 바 4칸은 판(같은 칸을 다시 누르면 닫힘). 판 안의 누름은 모두 run_cmd로 모인다.
## 도시 신호는 기다리지 않는다: 지난번 값(없으면 기본값)으로 바로 시작하고, 공개 상태가 오면 바꾼다.
## 판 맞춤·이동·돈 반응은 screens/main_moves.gd(MainMoves), 행동과 그 반응 훅은 screens/main_acts.gd(MainActs). 행동 하나에 글 반응 하나: 한 행동에서 나온 훅은 묶음(group)이라 하나가 돌면 나머지는 건너뜀.

var use_live := true   # 시험 스크립트는 끈다
var feed: CityFeed
var frame: HomeFrame   # 화면 배치(screens/home_frame.gd). 아래는 그 안의 것들을 짧게 부르는 이름
var top: TopBar
var place: PlaceView
var hud: Control
var board: Board
var talk: TalkView
var over: Control
var dev: DevPanel
var moves: MainMoves
var acts: MainActs
var cards: MainCards
var _hooks: Array = []          # 대화가 끝나면 차례로 볼 훅
var _travel: Dictionary = {}    # 대화 중에 일어난 이동(대화가 끝나면 연출)
var _acting := false            # 행동 손맛을 기다리는 중(같은 행동 두 번 막기)
var _sliding := false           # 지도 핀이 미끄러지는 중(두 번 누름 막기)
var _after_today := false       # 새 날 오늘 카드를 닫으면 show_place로 훅을 잇는다
var _auto_phone := false        # 훅이 연 휴대폰 판(알림 묶음 장면): 이어지는 장면이 없으면 닫는다
var _clear_away := false        # 돌아왔을 때 장면을 봤으면 그 묶음을 비운다
var _groups_done := {}          # 무언가 돈 묶음
var _hook_played := false       # 마지막 _play_hook이 장면이나 말풍선을 틀었나
var _tick := 0.0
var _save_t := 0.0
var _list_t := 0.0


func _ready() -> void:
	theme = UiStyle.theme()
	ScriptDB.load_all()
	moves = MainMoves.new(self)
	acts = MainActs.new(self)
	cards = MainCards.new(self)
	_build()
	var loaded := Game.load_game()
	Game.set_city(_fallback_city())
	if loaded:
		Game.catch_up()
	Game.traveled.connect(moves.on_traveled)
	Game.money_moved.connect(moves.on_money)   # 돈이 바뀌는 길 하나: 위 띠 세기 + 일어난 자리에서 튐
	Game.acted.connect(acts.on_acted)
	Game.ui_shown.connect(func(_w: String) -> void: frame.refresh(false))
	print("모스랜드시티 시작: 대본 장면 %d개, 저장 %s, 도시 신호 %s(%s)" % [ScriptDB.count(), "있음" if loaded else "없음", Game.city.get("source", ""), Game.weather()])
	var title := TitleView.new()
	title.build(loaded)
	over.add_child(title)
	title.started.connect(func() -> void:
		title.queue_free()
		_start(loaded))
	if use_live:
		feed = CityFeed.new()
		add_child(feed)
		feed.loaded.connect(_on_city)
		feed.fetch()


## 배치는 HomeFrame이 만들고, 여기서는 누르면 할 일만 잇는다.
func _build() -> void:
	frame = HomeFrame.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	top = frame.top
	place = frame.place
	hud = frame.hud
	board = frame.board
	talk = frame.talk
	over = frame.over
	dev = frame.dev
	Toast.host = over
	Toast.avoid = Callable()
	frame.resized.connect(moves.place_toast)
	place.resized.connect(moves.place_toast)
	cards.wire()
	board.cmd_chosen.connect(run_cmd)
	board.page_shown.connect(func(page_name: String, arg: String) -> void:
		if page_name == "app":
			if arg.begins_with("news"):   # 소식 앱을 열면 새 알림 0
				Game.read_notices()
				frame.refresh(true)
			_play_hook("app." + arg))
	board.closed.connect(func() -> void:
		frame.mark_owner("")
		if _after_today:   # 아침 오늘 카드를 닫으면 남은 훅을 잇는다
			_after_today = false
			show_place()
		elif not _hooks.is_empty() and not talk.visible and not _acting:   # 판을 보는 동안 미룬 장면(행동 뒤 다른 것을 누름)
			_run_hooks.call_deferred())
	talk.finished.connect(_on_talk_done)
	talk.ui_asked.connect(acts.on_ui)
	talk.scene_started.connect(_on_scene_started)
	talk.place_moved.connect(func() -> void: refresh(true))
	if dev != null:
		dev.applied.connect(_on_dev)


## 판 단추 하나(격자 열기 칸·설정): 열려 있으면 닫고, 아니면 그 판을 연다.
func toggle(id: String) -> void:
	if board.is_open and board.owner_id == id:
		board.close()
	else:
		open_board(id)


## 판을 연다. id는 단추(초록 테), page는 쪽 이름(기본은 id), arg는 쪽 인자(지도면 고른 구역).
## quiet면 훅(phone.open)을 돌지 않는다(장면이 휴대폰 판을 열 때).
func open_board(id: String, arg: String = "", quiet: bool = false) -> void:
	if _after_today and id != "today":   # 아침 오늘 판 뒤에 다른 것을 눌렀다: 미뤄 둔 아침 장면은 버린다(늦게 떠서 누름을 먹지 않게, 재시험 61). 다음 장소 화면에서 다시 고른다
		_after_today = false
	var town := id == "map" and arg == "" and Places.has_town(str(Game.state.get("district", "")))   # [지도]: 지금 동네 지도가 먼저(기획 18번)
	board.open("town" if town else id, str(Game.state.get("district", "")) if town else arg, id)
	moves.fit_board()
	frame.mark_owner(id)
	if id == "map":
		Game.set_flag("map_hint_seen", true)   # 지도 덧말은 한 번 본 뒤 숨김
	elif id == "phone":
		if not quiet:
			_play_hook("phone.open")


func _fallback_city() -> Dictionary:
	var c: Dictionary = Game.state.get("city_cache", {})
	return c if not c.is_empty() else CityState.from_default()


func _on_city(c: Dictionary) -> void:
	if not c.is_empty():
		Game.set_city(c)
	refresh()


func _start(loaded: bool) -> void:
	if not loaded:
		Game.new_game(str(Rules.start().get("name_default", "이주민")), int(Rules.start().get("age_default", 25)))
	if not Game.has_flag("seen_welcome"):
		var id := ScriptDB.hook_scene("start", Game)
		if id != "" and talk.play(id):
			return
	show_place()


## 누르는 것 하나: screens/main_acts.gd route가 나눈다.
func run_cmd(cmd: Dictionary) -> void:
	acts.route(cmd)   # screens/main_acts.gd


## 장소 화면을 보이고 이곳 훅을 돈다: 쌓인 훅 -> here.any(돌아왔을 때·정산·아침) -> here.<구역> -> 말풍선.
func show_place() -> void:
	hud.visible = true
	refresh(true)
	if not _hooks.is_empty():
		_run_hooks()
		return
	if _morning_quiet():
		return
	if not Game.away.is_empty() and ScriptDB.hook_scene("here.any", Game) != "welcome_back":
		Game.away.clear()   # 돌아왔을 때 장면을 틀 수 없으면(오늘 이미 봄 등) 묶음은 버린다
	if _play_hook("here.any") or _play_hook("here." + str(Game.state.get("district", ""))):
		return
	_play_hook("toast.place")


## 새 날 첫 접속(1나부터, numbers/start.json today_auto): 아침 알림 묶음은 휴대폰 알림에만 접고(Morning)
## 오늘 카드 하나만 띄운다. 닫으면 show_place로 남은 훅(첫 정산서, 사장님)을 잇는다. 첫날은 인트로 흐름이라 하지 않는다.
func _morning_quiet() -> bool:
	var stage := str(Rules.start().get("today_auto", ""))
	if stage == "" or not Rules.stage_ok(stage) or Game.day() < 2 or board.is_open or talk.visible:
		return false
	if int(Game.state.get("today_card_day", 0)) == Game.today():
		return false
	Morning.fold(Game)
	Game.state["today_card_day"] = Game.today()
	Game.save_game()
	refresh(true)
	open_board("today")
	_after_today = true
	return true


func refresh(full: bool = false) -> void:
	if Game.state.is_empty():
		return
	frame.refresh(full)
	moves.place_toast()
	if full and board.is_open:
		board.refresh()


## 훅에서 들어갈 수 있는 장면을 튼다(말풍선이면 말풍선으로). 대화 장면을 틀었으면 true(_hook_played는 말풍선도 참).
func _play_hook(hook: String) -> bool:
	_hook_played = false
	var id := ScriptDB.hook_scene(hook, Game)
	if id == "":
		return false
	var sc := ScriptDB.scene(id)
	if talk.visible and str(sc.get("display", "")) != "toast":
		return false   # 대화 중에 판·휴대폰을 열었다: 지금 대화를 끊고 다른 장면을 틀지 않는다(2026-12-17, 대화 중에도 판이 눌리게 되면서)
	_hook_played = true
	if str(sc.get("display", "")) == "toast":
		Toast.play_scene(id)
		return false   # 말풍선은 흐름을 막지 않는다
	if str(sc.get("screen", "")) == "phone" and not (board.is_open and board.owner_id == "phone"):
		_auto_phone = not board.is_open
		open_board("phone", "", true)   # 휴대폰 장면(알림 묶음 등)은 휴대폰 판 위에
	return talk.play(id)


func _run_hooks() -> void:
	if talk.visible:
		return   # 대화 중(판에서 행동을 누름 등): 쌓인 훅은 대화가 끝나면(_on_talk_done -> show_place) 돈다
	while not _hooks.is_empty():
		var h: Dictionary = _hooks.pop_front()
		if bool(h.get("shake", false)):
			Juice.shake(hud)   # 흔들림은 큰 일(쓰러짐)에만
		var g := int(h.get("group", 0))
		if g != 0 and _groups_done.has(g):   # 같은 행동의 반응이 이미 하나 돌았음
			continue
		if h.has("hook"):
			var playing := _play_hook(str(h["hook"]))
			if _hook_played and g != 0:
				_groups_done[g] = true
			if playing:
				return
		if h.has("fallback") and _fallback_card(str(h["fallback"])):
			return
	refresh(true)
	_play_hook("toast.place")
	_morning_quiet()


func _on_talk_done(_next: String) -> void:
	Game.save_game()
	talk.box_at_top(false)
	acts.queue_talk_acts()
	if _clear_away:
		_clear_away = false
		Game.away.clear()
	if not _travel.is_empty():
		var r := _travel
		_travel = {}
		moves.travel_juice(r)
		return
	for e in Game.events:
		_hooks.append(e)
	Game.events.clear()
	if board.is_open and board._map_screen != null and _hooks.is_empty():   # 시트(탈것) 위 안내가 끝남: 지도는 그대로
		refresh(true)
		return
	show_place()
	cards.press_hint()
	if _auto_phone and not talk.visible:   # 훅이 연 휴대폰 판: 이어지는 장면이 없으면 닫는다
		_auto_phone = false
		board.close()


func _on_scene_started(id: String) -> void:
	Toast.clear()
	cards.close()
	if id == "welcome_back":
		_clear_away = true
	var sc := ScriptDB.scene(id)
	if str(sc.get("screen", "")) != "phone" and _auto_phone:
		board.close()
		_auto_phone = false
	var bare: bool = bool(sc.get("bare", false))   # 데이터 표시: 위 상태 띠·오른쪽 줄·아래 바를 숨김(첫 장면)
	frame.top.visible = not bare
	frame.rail.visible = not bare
	frame.bottom.visible = not bare
	if str(sc.get("display", "")) != "intro" and not Game.state.is_empty():
		hud.visible = true
		top.refresh()


## 장소 행동 하나(판의 금빛 단추·시험): screens/main_acts.gd가 한다.
func do_action(id: String) -> void:
	await acts.run(id)


func _fallback_card(key: String) -> bool:
	return acts.fallback_card(key)


func _process(delta: float) -> void:
	_tick += delta
	if _tick < 1.0 or Game.state.is_empty() or not hud.visible:
		return
	_tick = 0.0
	var had_away := not Game.away.is_empty()
	var days := Game.catch_up()
	if (days > 0 or (not had_away and not Game.away.is_empty())) and frame.idle():
		show_place()   # 새 날·돌아왔을 때: here.any(돌아왔을 때 -> 정산 -> 아침 묶음)
	elif days > 0:
		refresh(true)
	_save_t += 1.0
	_list_t += 1.0
	var full := _list_t >= 30.0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)   # 누르는 중이면 판 다시 그리기를 미룸
	refresh(full)
	if full:
		_list_t = 0.0
	if _save_t >= Juice.cfg("save_every_sec", 20.0):
		_save_t = 0.0
		Game.save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Game.save_game()


## 개발판 단추를 처리한 뒤: 화면을 맞추고, 시계를 넘겼으면 돌아왔을 때·정산·아침 장면을 본다.
func _on_dev(cmd: String) -> void:
	refresh(true)
	if cmd == "weather":
		frame.talk._place_art()
	if cmd in ["h1", "h8", "next_day", "next_mon", "next_fri"] and frame.idle():
		show_place()


func _exit_tree() -> void:
	Toast.avoid = Callable()   # 정적 변수에 남은 람다가 끝날 때 지워진 main을 붙잡아 멈추지 않게
