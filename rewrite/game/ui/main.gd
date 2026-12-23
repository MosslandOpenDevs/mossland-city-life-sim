class_name App
extends Control
## 화면 관리자. 바닥 화면(시작·선택·안내·메인) 하나와 그 위에 덮는 장(목록·확인창)들을 쌓는다.

static var me: App

var base: Control = null
var layer: Control
var fx: Control       ## 맨 위 연출 층(떠오르는 변화량). 누름을 받지 않는다.
var stack: Array[Control] = []
var cached: Dictionary = {}   ## 다시 열 때 필터·스크롤을 지킬 장
var playing := false   ## 무대가 근무·행동 결과를 재생하는 중(그동안 누름은 넘기기로만 쓴다)


func _ready() -> void:
	me = self
	UiTheme.apply()
	theme = UiKit.theme()
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	add_child(UiKit.fill(bg))
	layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.fill(layer))
	fx = Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.fill(fx))
	Motion.fx_layer = fx
	print("모스랜드 시티 시작: 캐릭터 %d명, 공고 %d개, 집 %d채" % [Db.characters().size(), Db.jobs().size(), Db.houses().size()])
	show_base(TitleScreen.new())


func _exit_tree() -> void:
	if me == self:
		me = null
	Motion.clear()


## 연출 중에 누르면 연출을 끝 값으로 건너뛴다. 누름은 먹지 않고 그대로 단추로 흘려보낸다.
func _input(e: InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
		Motion.finish_all()


func show_base(c: Control) -> void:
	close_all()
	_stop_playing()
	for k: String in cached:
		(cached[k] as Control).queue_free()
	cached.clear()
	if base != null:
		base.queue_free()
	base = c
	add_child(UiKit.fill(c))
	move_child(c, layer.get_index())
	Motion.fade_in(c, Motion.val("page", "sec"))


## 바닥 화면이 바뀌면 재생 중이던 무대도 사라지니, 재생 상태와 누름 막을 같이 걷는다(안 걷으면 막이 남아 모든 누름을 먹는다).
func _stop_playing() -> void:
	playing = false
	var c := get_node_or_null("PlayCatcher")
	if c != null:
		c.queue_free()
		c.name = "PlayCatcherOld"


func start_play() -> void:
	if Game.state != null and not Game.state.ended.is_empty():   # 7편: 끝난 인생은 결말·앨범으로 돌아온다
		show_base(EndingScreen.new(false))
		return
	show_base(PlayScreen.new())
	_check_settlement()


func push(c: Control) -> void:
	if c.get_parent() == null:
		layer.add_child(c)
	else:
		layer.move_child(c, -1)
	c.visible = true
	c.remove_meta("closing")
	_mute(c, false)
	stack.erase(c)
	stack.append(c)
	if c is Sheet:
		Motion.sheet_in((c as Sheet).dim, (c as Sheet).mover)
	elif c is SettlementPage:   # 정산은 메인과 반투명으로 겹치지 않게 바로 덮는다(1~3편 테스트 4)
		c.modulate.a = 1.0
	else:
		Motion.page_in(c)
	if c is Page:
		(c as Page).refresh()
		(c as Page).paint_tab()


func pop(c: Control = null) -> void:
	if stack.is_empty():
		return
	if c == null:
		c = stack.back()
	stack.erase(c)
	# 닫히는 동안에는 시험·검사가 보지 않도록 표시해 두고, 연출이 끝나면 숨기거나 지운다.
	c.set_meta("closing", true)
	_mute(c, true)
	var keep := cached.values().has(c)
	var done := func() -> void:
		if not is_instance_valid(c) or not c.has_meta("closing"):
			return
		c.remove_meta("closing")
		_mute(c, false)
		c.visible = false
		if not keep:
			c.queue_free()
	if c is Sheet:
		Motion.sheet_out((c as Sheet).dim, (c as Sheet).mover, done)
	else:
		Motion.page_out(c, done)
	if not stack.is_empty() and stack.back() is Page:
		(stack.back() as Page).refresh()


## 닫히는 장(내려가는 확인창·밀려나는 화면)은 연출이 끝날 때까지 누름을 받지 않는다.
## 안 그러면 닫힘 0.15~0.2초 동안 아래 화면 단추 누름을 먹는다(5편 테스트 하1). 칸마다 원래 값을 기억했다가 되돌린다.
func _mute(c: Control, on: bool) -> void:
	if on:
		var keep: Array = []
		for n: Node in [c] + c.find_children("*", "Control", true, false):
			var k := n as Control
			if k.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				keep.append([k, k.mouse_filter])
				k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_meta("muted", keep)
	elif c.has_meta("muted"):
		for e: Array in c.get_meta("muted"):
			if is_instance_valid(e[0]):
				(e[0] as Control).mouse_filter = e[1]
		c.remove_meta("muted")


func close_all() -> void:
	while not stack.is_empty():
		pop()


## 행동 실행. 연출이 켜져 있으면 덮은 장을 닫고 메인 무대에서 1~3초 재생한 뒤 갱신한다(별도 진행 화면 없음, SCREEN_PLAN 12).
## 동작 줄이기·시험 모드(연출 끔)·계약은 재생 없이 바로 끝난다. 저장은 실행 즉시 한다(급여 한 번).
func run_action(spec: Dictionary, from: Control) -> void:
	if playing:
		return
	if ["stock", "shop"].has(str(spec.get("t", ""))):   # 4편 주문·5편 가게 장부는 그 화면에 머문 채 반응한다(ROADMAP 4·5편 한 화면)
		var rs := Game.run(spec)
		if from != null and stack.has(from):
			pop(from)
		if rs.has("ended"):
			after_action(null)
			return
		if not stack.is_empty() and stack.back().has_method("react"):
			stack.back().call("react", rs)
		return
	if str(spec.get("t", "")) == "bond":   # 6편 안부·코스는 사람 탭(연락처)에 머문 채 그 장면에서 반응한다(ROADMAP 6편 한 화면)
		var rb := Game.run(spec)
		if from != null and stack.has(from):
			pop(from)
		if rb.has("ended"):   # 7편: 다녀오는 길에 끝 시각이면 결말로
			after_action(null)
			return
		if rb.has("collapse"):   # 다녀와 쓰러졌으면 현장으로 돌아가 띠에 원인을 보인다
			after_action(null)
			return
		if not rb.is_empty() and not stack.is_empty() and stack.back().has_method("react"):
			stack.back().call("react", rb)
			if not Game.state.pending_settlement.is_empty() and "replay" in stack.back():
				stack.back().set("replay", rb)   # 정산 창이 연출을 덮으면 닫고 돌아왔을 때 한 번 더(6편 테스트 하4)
		_check_settlement()
		return
	var s := Game.state
	var p := Actions.preview(s, spec)
	var before := ProgressPlan.snapshot(s)
	var r := Game.run(spec, true)
	if r.is_empty() or not Motion.moving() or not ProgressPlan.shows(r) or not (base is PlayScreen):
		Game.announce()
		after_action(from)
		if not r.is_empty() and base is PlayScreen:
			(base as PlayScreen).stage.react(r.get("rewards", []))   # 계약 같은 즉시 행동의 보상 반응
		return
	close_all()
	playing = true
	(base as PlayScreen).play(ProgressPlan.make(p, before, r, s), func() -> void:
		playing = false
		(base as PlayScreen).hud.snap = true   # 재생에서 이미 시계·돈을 보였으니 상단은 세지 않고 바로 끝 값(1~3편 테스트 11)
		Game.announce()
		after_action(null))


## 행동을 마치면 덮은 장을 모두 닫고 현장(메인)으로 돌아간다.
func after_action(_from: Control) -> void:
	if Game.state != null and not Game.state.ended.is_empty():   # 7편: 마지막 정산까지 끝나면 마지막 사진(결말)으로
		show_base(EndingScreen.new(true))
		return
	close_all()
	if base is PlayScreen:
		(base as PlayScreen).refresh()
	_check_settlement()


func _check_settlement() -> void:
	if Game.state != null and not Game.state.pending_settlement.is_empty():
		Motion.finish_all()
		Motion.clear_floats()   # 상단 튐 글이 정산 제목 위에 남지 않게
		push(SettlementPage.new())


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and not stack.is_empty():
		pop()
		get_viewport().set_input_as_handled()


## 단추 사전 처리: spec이면 실행(확인이 필요한 행동만 확인창), open이면 화면 열기.
func handle(b: Dictionary) -> void:
	if b.has("spec"):
		act(b["spec"])
	elif b.has("open"):
		open(str(b["open"]), b)


## 행동 하나: 계약·이직·퇴사·숙소 만료를 넘기는 행동만 한 번 묻고, 나머지는 바로 한다(단순화 6).
func act(spec: Dictionary, from: Control = null) -> void:
	if Actions.needs_confirm(Game.state, spec):
		confirm(spec)
	else:
		run_action(spec, from)


func confirm(spec: Dictionary) -> void:
	if str(spec.get("t", "")) == "life" and str(spec.get("op", "")) == "retire":
		push(RetireSheet.new())   # 7편 은퇴 검토
		return
	push(ConfirmSheet.new(spec))


func open(what: String, args: Dictionary = {}) -> void:
	match what:
		"jobs", "move", "wallet", "news", "contacts":
			go_tab({"jobs": "work", "move": "map", "wallet": "money"}.get(what, "people"), args)
		"houses":
			push(_cached("houses", func() -> Control: return HousesPage.new()))
		"me", "myinfo":
			push(MePage.new())
		"careers":
			push(CareerPage.new())
		"stocks":
			push(StocksPage.new())
		"shop":
			push(ShopPage.new())
		"album":
			push(AlbumPage.new())
		"past_album":
			push(AlbumPage.new(args.get("rec", {}), true))
		_:
			push(InfoPage.new(what, args))


## 하단 탭으로 간다. [지금]은 덮은 장을 모두 닫고 현장으로, 나머지는 그 분야 첫 화면(일·지도는 필터·스크롤을 지킨다).
func go_tab(id: String, args: Dictionary = {}) -> void:
	if Game.state != null and not PlaceMenu.tab_open(Game.state, id):
		return
	close_all()
	match id:
		"map":
			push(_cached("move", func() -> Control: return MovePage.new()))
		"work":
			var j: JobsPage = _cached("jobs", func() -> Control: return JobsPage.new())
			j.set_args(args)
			push(j)
		"money":
			push(MoneyPage.new())
		"people":
			push(PeoplePage.new())


func _cached(key: String, make: Callable) -> Control:
	if not cached.has(key) or not is_instance_valid(cached[key]):
		var c: Control = make.call()
		cached[key] = c
		layer.add_child(c)
		c.visible = false
	return cached[key]
