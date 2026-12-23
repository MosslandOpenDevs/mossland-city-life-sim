class_name HomeFrame
extends Control
## 홈 화면 배치만(2026-12-16 밤 화면 예시 스타일, 제작노트 "방향 되돌림"):
## 장소 장면(PlaceView)이 화면 전체(그림 + 큰 주민 + 말풍선 + 상황 판), 위 상태(TopBar: 얼굴·알약·돈·톱니 / 게이지 셋 / 타이머),
## 오른쪽 도구 줄(SideRail: 휴대폰·지도·가방·수첩·묻기), 아래 행동 4칸 바(BottomBar: 일·밥·지금 장소·쉬기).
## 판(Board)은 위 상태 아래~아래 바 위에서 아래부터 뜬다. 그 위에 대화(장소 장면은 PlaceView 그림을 빌려 씀), 덮개(세부 카드·사건 카드·토스트), 어둠막, 개발판.
## 누르면 무엇을 하나는 main이 신호로 잇는다. 배치를 바꾸면 이 파일만 바뀐다.
## 화면 맞춤 expand: 세로로 긴 폰은 위아래가, 가로 화면(PC)은 좌우가 늘어난다. 게임은 가운데 기둥(최대 stage_w)에만 그린다.

var busy := false   # 행동 손맛·잠 연출 중(아침 장면을 미룸, 누름은 막지 않음)
var stage: Control
var hud: Control       # 장면·위 상태·도구 줄·아래 바(시작 화면에서는 숨김)
var place: PlaceView
var top: TopBar
var rail: SideRail
var reset_btn: Button   # 시험용 [처음부터](디버그 빌드만). 기본 화면(판·카드·대화 없음)에서만 보인다
var talk_tap: Control   # 장면 누름 칸: 대화 중 장면을 누르면 넘김. 장면 바로 위, 도구 줄·아래 바·판·위 상태 아래 층(그쪽 누름이 먼저)
var bottom: BottomBar
var board: Board
var talk: TalkView
var over: Control      # 사건 카드·말풍선·서류가 뜨는 층
var fade: ColorRect    # 잠·연출 어둠막(누름은 막지 않음, 2026-12-16)
var dev: DevPanel      # 디버그 빌드에서만
var _sleep_tw: Tween   # 잠 연출(누르면 빨리 넘김)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = UiStyle.color("side")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	stage = Control.new()
	stage.clip_contents = true
	add_child(stage)
	resized.connect(_fit_stage)
	var page := ColorRect.new()
	page.color = UiStyle.color("page")
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(page)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(hud)
	place = PlaceView.new()
	hud.add_child(place)
	talk_tap = Control.new()
	talk_tap.name = "TalkTap"
	talk_tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	talk_tap.mouse_filter = Control.MOUSE_FILTER_STOP
	talk_tap.visible = false
	hud.add_child(talk_tap)
	rail = SideRail.new()
	hud.add_child(rail)
	bottom = BottomBar.new()
	hud.add_child(bottom)
	board = Board.new()
	board.top_inset = UiStyle.num("hud_top_h")
	board.bottom_inset = UiStyle.num("bar_h")
	board.provider = Pages.build
	board.tap_through = func(at: Vector2) -> bool:   # 판이 열린 채 다른 도구 줄 칸을 누르면 한 번에 그 판(2026-12-17 QA)
		var id := rail.id_at(at)
		if id == "":
			return false
		rail.pressed_id.emit(id)
		return true
	hud.add_child(board)
	top = TopBar.new()
	hud.add_child(top)
	talk = TalkView.new()
	talk.top_offset = UiStyle.num("hud_top_h")
	talk.bottom_offset = UiStyle.num("bar_h")
	talk.scene_view = place
	talk.tap_layer = talk_tap
	talk_tap.gui_input.connect(talk.screen_press)
	talk.z_index = 2   # 휴대폰 기기(z 1)가 위 상태·아래 바까지 덮고, 대화창과 토스트는 그 위
	stage.add_child(talk)
	over = Control.new()
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.z_index = 2
	stage.add_child(over)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.z_index = 3
	stage.add_child(fade)
	if OS.is_debug_build():
		dev = DevPanel.new()
		stage.add_child(dev)
		# 2026-12-17 사용자 "이쯤에 처음부터 시작 버튼 하나": 시험용(디버그 빌드만), 오른쪽 아래 아래 바 위. 확인 한 번 뒤 저장 지우고 타이틀부터.
		reset_btn = UiKit.hit_pill("hud", 48.0, Data.text("dev.reset_short"))
		var rl := UiStyle.label(Data.text("dev.reset_short"), "small", "text", true)
		rl.autowrap_mode = TextServer.AUTOWRAP_OFF
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		reset_btn.add_child(rl)
		reset_btn.pressed.connect(func() -> void:
			var c := ConfirmCard.new()
			over.add_child(c)
			c.answered.connect(func(yes: bool) -> void:
				if yes:
					dev.run("reset"))
			c.open(Data.text("dev.reset_title"), Data.text("dev.reset_line"), Data.text("dev.reset_no"), Data.text("dev.reset_yes")))
		hud.add_child(reset_btn)
		reset_btn.size = Vector2(130, 56)   # 트리에 넣은 뒤에 크기를 줘야 resized가 돌아 알약 바탕(Pill)이 잡힌다(넣기 전 크기는 신호 없음)
	stage.resized.connect(_place_edges)
	_fit_stage()
	hud.visible = false
	set_process(reset_btn != null)


## 시험용 [처음부터]는 기본 화면에서만(판·휴대폰·지도·카드·대화가 떠 있으면 숨김, 2026-12-17 QA: 택시 카드·[먹기] 위에 겹침).
func _process(_d: float) -> void:
	reset_btn.visible = _bare_home()


func _bare_home() -> bool:
	if not hud.visible or talk.visible or board.is_open or not bottom.visible:
		return false
	for c in over.get_children():
		if not c is Toast and not (c is DetailCard and (c as DetailCard).is_closing()):
			return false
	for c in stage.get_children():
		if c is EventCard or c is ConfirmCard:
			return false
	return dev == null or not dev.visible


## 가운데 기둥: 폭은 화면 폭과 stage_w 중 작은 것, 높이는 화면 그대로.
func _fit_stage() -> void:
	var w := minf(size.x, float(UiStyle.num("stage_w")))
	stage.position = Vector2((size.x - w) * 0.5, 0)
	stage.size = Vector2(w, size.y)
	_place_edges()


func _place_edges() -> void:
	if bottom == null:
		return
	var w := stage.size.x
	var h := stage.size.y
	var m := float(UiStyle.num("m2"))
	var bh := float(UiStyle.num("bar_h"))
	place.position = Vector2.ZERO
	place.size = Vector2(w, h)
	top.position = Vector2.ZERO
	top.size = Vector2(w, float(UiStyle.num("hud_top_h")))
	bottom.position = Vector2(0, h - bh)
	bottom.size = Vector2(w, bh)
	var ty := float(UiStyle.num("hud_top_h")) + 44.0   # 셋째 줄(타이머 알약) 자리를 비우고
	rail.position = Vector2(w - m - float(UiStyle.num("rail_w")), ty)
	place.area = Rect2(m, ty, rail.position.x - 12.0 - m, h - bh - 12.0 - ty)
	if reset_btn != null:
		reset_btn.position = Vector2(w - m - reset_btn.size.x, h - bh - 12.0 - reset_btn.size.y)
	place.refresh()


## 연 판에 맞춰 칸 테(아래 바·도구 줄).
func mark_owner(id: String) -> void:
	bottom.set_active(id if id in BottomBar.IDS else "")
	rail.set_active(id if id in SideRail.IDS else "")


func refresh(full: bool) -> void:
	top.refresh()
	bottom.refresh()
	rail.refresh()
	if full:
		place.refresh()


## 이동 직전: 짧게 어두워진다(지도 -> 장면 사이, 2026-12-16 디렉터. 옆으로 미끄러짐 없음).
func dim_out() -> void:
	if Juice.reduce_motion:
		return
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 0.15)
	await t.finished


## 이동해 오면: 어둠이 걷히며 장면(어둡지 않았으면 장면만 살짝 나타남). 자리는 움직이지 않는다.
func slide_in_place() -> void:
	if Juice.reduce_motion:
		fade.color.a = 0.0
		return
	var t := create_tween()
	if fade.color.a > 0.01:
		t.tween_property(fade, "color:a", 0.0, Juice.cfg("travel_sec", 0.3))
	else:
		place.modulate.a = 0.0
		t.tween_property(place, "modulate:a", 1.0, Juice.cfg("travel_sec", 0.3))


## 잠: 어두워졌다가 창밖 한 번, 다시 밝아짐. 화면 누름은 막지 않는다(2026-12-16 디렉터: 투명 덮개 없앰).
func sleep_fade() -> void:
	busy = true
	var t := create_tween()
	_sleep_tw = t
	t.tween_property(fade, "color:a", 1.0, Juice.cfg("sleep_dark_sec", 0.5))
	t.tween_interval(Juice.cfg("sleep_window_sec", 0.8))
	t.tween_property(fade, "color:a", 0.0, Juice.cfg("sleep_light_sec", 0.5))
	await t.finished
	_sleep_tw = null
	busy = false


## 잠 연출 중 화면을 누르면 빨리 넘긴다(회의 다-3 "누르면 넘김"). 누름은 먹지 않는다(누른 단추도 그대로 눌림, "누름은 막지 않음").
func _input(e: InputEvent) -> void:
	if _sleep_tw == null or not _sleep_tw.is_valid() or not (e is InputEventMouseButton or e is InputEventScreenTouch) or not e.is_pressed():
		return
	_sleep_tw.set_speed_scale(8.0)


## 잠깐 기다린다(손맛이 보이게). 누름은 막지 않는다. 같은 행동 두 번은 main.do_action이 막는다.
func hold(sec: float) -> void:
	busy = true
	await get_tree().create_timer(sec).timeout
	busy = false


## 장면·판·카드·연출이 없는 홈인가(시계가 넘어가 아침 묶음을 바로 보여도 되는가).
func idle() -> bool:
	if not hud.visible or talk.visible or board.is_open or busy:
		return false
	for c in over.get_children():
		if not c is Toast and not (c is DetailCard and (c as DetailCard).is_closing()):
			return false
	return true
