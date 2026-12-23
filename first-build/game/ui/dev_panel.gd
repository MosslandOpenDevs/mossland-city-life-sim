class_name DevPanel
extends Control
## 개발 단추판(디버그 빌드에서만, 출시판에는 없음, 16번 3-1). 시험 시계를 앞으로 돌리고 몸·돈을 바꾼다.
## 시계를 넘기면 결석으로 처리된다(돌아왔을 때 규칙 시험 겸용). 처리한 뒤 applied로 알리면 main이 화면과 장면을 맞춘다.

signal applied(cmd: String)

const CMDS := ["fast", "h1", "h8", "next_day", "next_mon", "next_fri", "weather", "full", "sleep_ready", "m100", "m1000", "motion", "reset"]
const WEATHERS := ["", "clear", "cloudy", "foggy", "storm", "aurora"]   # 날씨 고르기(안개 확인용). ""는 도시 신호

var _clock: Label
var _fast: Button
var _weather: Button
var reload := Callable()   # 시험이 바꿔 끼움(기본은 장면 다시 불러오기 = 타이틀 -> 프롤로그 첫 장면)
var fast := false   # 빨리 감기: 1초에 10분


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = UiStyle.color("dim")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := UiStyle.card(22)
	card.custom_minimum_size = Vector2(UiStyle.num("card_w"), 0)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	col.add_child(UiStyle.label(Data.text("dev.title"), "body", "warn", true))
	_clock = UiStyle.label("", "small", "muted")
	col.add_child(_clock)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	col.add_child(grid)
	for c in CMDS:
		var b := UiStyle.button(Data.text("dev." + c), "small")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			if c == "reset":
				ask_reset()
				return
			run(c)
			refresh())
		grid.add_child(b)
		if c == "fast":
			_fast = b
		elif c == "weather":
			_weather = b
	var close := UiStyle.gold_button(Data.text("dev.close"))
	close.pressed.connect(func() -> void: visible = false)
	col.add_child(close)


func open() -> void:
	visible = true
	refresh()


func refresh() -> void:
	var now := Clock.now()
	if _weather != null:
		_weather.text = Data.text("dev.weather", {"w": Data.text("weather." + Game.dev_weather) if Game.dev_weather != "" else Data.text("dev.weather_city")})
	_clock.text = Data.text("dev.clock", {"date": Clock.short_date(now), "time": Clock.hhmm(now), "h": "%.1f" % (Clock.dev_offset / 3600.0)})


func _process(delta: float) -> void:
	if fast:
		Clock.dev_offset += delta * 600.0


## [처음부터]: 확인 카드("저장을 지우고 프롤로그부터 다시 시작해요") -> 예면 저장을 지우고 처음 화면으로.
func ask_reset() -> ConfirmCard:
	var c := ConfirmCard.new()
	add_child(c)
	c.answered.connect(func(yes: bool) -> void:
		if yes:
			run("reset"))
	c.open(Data.text("dev.reset_title"), Data.text("dev.reset_line"), Data.text("dev.reset_no"), Data.text("dev.reset_yes"))
	return c


## 단추 하나를 처리한다(시험 스크립트도 부른다).
func run(cmd: String) -> void:
	var now := Clock.now()
	match cmd:
		"fast":
			fast = not fast
			if _fast != null:
				_fast.text = Data.text("dev.fast") + (" ●" if fast else "")
		"h1":
			Clock.dev_offset += 3600.0
		"h8":
			Clock.dev_offset += 8 * 3600.0
		"next_day":
			Clock.dev_offset += Clock.next_boundary(now) - now + 1.0
		"next_mon":
			Clock.dev_offset += Clock.next_boundary(now, 1) - now + 1.0
		"next_fri":
			Clock.dev_offset += Clock.next_boundary(now, 5) - now + 1.0
		"weather":   # 다음 날씨로(도시 신호 -> 맑음 -> 흐림 -> 안개 -> 폭풍 -> 오로라 -> 도시 신호). 날짜 넘기기와 같이 쓴다
			Game.dev_weather = WEATHERS[(WEATHERS.find(Game.dev_weather) + 1) % WEATHERS.size()]
		"full":
			Game.add_bar("energy", 999)
		"sleep_ready":
			Game.state["sleep_ready_at"] = 0.0
		"m100":
			Game.add_money(1000000, Data.text("dev.money_note"))
		"m1000":
			Game.add_money(10000000, Data.text("dev.money_note"))
		"motion":
			Juice.reduce_motion = not Juice.reduce_motion
		"reset":
			Game.wipe()
			if reload.is_valid():
				reload.call()
			else:
				get_tree().reload_current_scene()
			return
	if cmd in ["h1", "h8", "next_day", "next_mon", "next_fri"]:
		visible = false   # 시계를 넘기면 판을 닫아 돌아왔을 때·정산 장면이 보이게
	Game.catch_up()
	Game.save_game()
	applied.emit(cmd)
