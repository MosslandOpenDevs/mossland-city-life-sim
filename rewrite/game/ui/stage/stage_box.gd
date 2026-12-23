class_name StageBox
extends Control
## 메인 B 무대(SCREEN_PLAN 12, 375 정사각): 장면 그림(StageView) + 위쪽 장소 이름 + 대화할 수 있는 인물 한 명 + 결과 재생·보상 반응(StageFx)
## + [?] 해설자 말풍선. 계산은 하지 않고 Game.state와 core 결과만 그린다.

var view: StageView
var fx: StageFx
var place_label: Label
var place_plate: PanelContainer   ## 장소 이름 판(바탕색 85% 단색, 외곽선 없이, 디자인 시안 10-4)
var person: PersonMark = null
var bubble: PanelContainer
var bubble_who: Label
var bubble_line: Label
var _person_key := ""


func _init() -> void:
	name = "Stage"
	clip_contents = true
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view = StageView.new()
	add_child(UiKit.fill(view))
	place_plate = PanelContainer.new()
	place_plate.name = "PlacePlate"
	place_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := UiKit.box(Color(UiKit.BG, float(PlayScreen.lay("plate_alpha"))), Color.TRANSPARENT, 0, UiKit.RADIUS, 16)
	plate.content_margin_top = 8
	plate.content_margin_bottom = 8
	place_plate.add_theme_stylebox_override("panel", plate)
	place_label = UiKit.label("", UiKit.FS_TITLE, UiKit.TEXT, false)
	place_label.name = "PlaceName"
	place_label.add_theme_font_override("font", UiKit.bold())
	place_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place_plate.add_child(place_label)
	add_child(place_plate)
	fx = StageFx.new()
	add_child(UiKit.fill(fx))
	_build_bubble()
	resized.connect(_layout)


func _build_bubble() -> void:
	bubble = PanelContainer.new()
	bubble.name = "HelperBubble"
	var st := UiKit.box(UiKit.RAISED, UiKit.BORDER, 2, UiKit.CARD_RADIUS, 22)
	bubble.add_theme_stylebox_override("panel", st)
	var v := UiKit.vbox(6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_who = UiKit.label("", UiKit.FS_SMALL, UiKit.SUB, false)
	bubble_line = UiKit.label("", UiKit.FS_BODY, UiKit.TEXT)
	for l: Label in [bubble_who, bubble_line]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	bubble.add_child(v)
	bubble.visible = false
	bubble.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			bubble.visible = false)
	add_child(bubble)


## 무대 정사각 영역(StageView와 같은 계산). 무대가 정사각보다 높으면 그림은 가운데, 위아래는 장면 색으로 이어진다.
func square() -> Rect2:
	var side := floorf(minf(size.x, size.y))
	return Rect2(((size - Vector2(side, side)) / 2.0).floor(), Vector2(side, side))


## 무대 위 글(장소 이름 판·말풍선)은 화면 좌우 여백 선에 맞춘다(행동칸·띠·상단과 같은 24).
func _layout() -> void:
	var sq := square()
	var m := float(PlayScreen.lay("margin"))
	place_plate.reset_size()
	place_plate.position = Vector2(m, float(PlayScreen.lay("place_pad")))
	if person != null:
		var ps := person.custom_minimum_size * clampf(sq.size.x / 720.0, 0.6, 1.0)
		person.size = ps
		person.position = sq.position + Vector2(sq.size.x * 0.70 - ps.x / 2.0, sq.size.y * 0.97 - ps.y)
	# 글줄 폭을 먼저 정해야 줄바꿈 높이가 맞는다(폭 0으로 재면 세로로 길어진다).
	bubble_line.custom_minimum_size.x = maxf(0.0, size.x - 2.0 * m - 44.0)
	bubble.custom_minimum_size.x = size.x - 2.0 * m
	bubble.reset_size()
	bubble.position = Vector2(m, place_plate.position.y + place_plate.size.y + 16.0)


func refresh(s: GameState) -> void:
	var key := s.home if Life.at_home(s) and s.home.begins_with("house:") else s.location
	if Life.at_home(s) and s.home == "bench":
		key = "park"
	view.show_scene(key, posmod(s.clock, 1440))
	place_label.text = Life.home_name(s) if Life.at_home(s) else str(Db.place(s.location).get("name", ""))
	_person(s)
	if person != null:
		person.visible = s.pending_settlement.is_empty()   # 정산 중에는 숨긴다(3c32582). 밤·정산 직전에는 그대로
	_layout()


## 무대 위 인물 한 명: 대화할 수 있는 사람이 있으면 그 사람(누르면 대화), 없으면 일해 본 일터의 담당자(그림만).
func _person(s: GameState) -> void:
	var pid := ""
	var nm := ""
	var talkable := false
	var here := PlaceMenu.people_here(s)
	if not here.is_empty():
		pid = str(here[0])
		nm = str(Db.person(pid).get("full_name", Db.person(pid).get("name", pid)))
		talkable = true
	elif FirstMonth.place_of_job_place(s.location) and FirstMonth.count(s, s.location) > 0:
		nm = str(FirstMonth.cfg(s.location).get("npc", ""))
		pid = "npc:" + nm
	var key := "%s|%s|%s" % [pid, talkable, FirstMonth.is_regular(s, s.location)]
	if key == _person_key:
		return
	_person_key = key
	if person != null:
		person.queue_free()
		person = null
	if pid == "":
		return
	var letter := nm.substr(1, 1) if nm.length() >= 3 else nm.substr(0, 1)
	person = PersonMark.new(letter, IconView.place_tone(s.location), talkable)
	person.name = "TalkBtn" if talkable else "Person"
	person.stamped = FirstMonth.is_regular(s, s.location)
	if talkable:
		var who := pid
		var full := nm
		person.pressed.connect(func() -> void:   # 현장 인물은 무대 말풍선으로 답한다(새 화면 없음, 1~3편 테스트 32)
			var line := Actions.talk(Game.state, who)
			Game.touch()
			show_helper({"who": full, "line": line}))
	add_child(person)
	move_child(person, fx.get_index())


## 재생은 그 행동이 일어나는 곳(근무면 일터)의 장면 위에서 한다.
func play(plan: Dictionary, done: Callable) -> void:
	bubble.visible = false
	if person != null and hide_person(plan):
		person.visible = false   # 잠·이동 중에만 인물과 누를 곳을 숨긴다(3c32582). 끝나면 refresh가 현재 장소로 복원
	var place := str(plan.get("place", ""))
	if place != "" and not Db.place(place).is_empty():
		view.show_scene(place, posmod(int(plan.get("start", 0)), 1440))
		place_label.text = str(Db.place(place).get("name", ""))
		_layout()
	fx.on_minute = func(m: int) -> void: view.set_minute(m)   # 재생 시각으로 채광을 바꾼다(SCREEN_PLAN 1~3편 테스트 8)
	fx.play(plan, done)


## 재생 중 인물을 숨길까: 잠, 이동(따로 또는 행동 앞 이동), 다른 장소에서 하는 일.
static func hide_person(plan: Dictionary) -> bool:
	var kind := str(plan.get("kind", ""))
	return kind == "sleep" or kind == "move" or int(plan.get("travel", 0)) > 0 or str(plan.get("place", "")) != str(plan.get("from", plan.get("place", "")))


func react(rewards: Array) -> void:
	fx.react(rewards, person)


## [?] 한 행을 말풍선으로. 같은 단추를 다시 누르면 다음 행으로 바뀐다. 말풍선을 누르면 닫힌다.
func show_helper(d: Dictionary) -> void:
	bubble_who.text = str(d.get("who", ""))
	bubble_line.text = str(d.get("line", ""))
	bubble.visible = true
	move_child(bubble, -1)   # 나중에 붙는 인물 실루엣보다 위에
	_layout()
	Motion.fade_in(bubble, 0.15)
