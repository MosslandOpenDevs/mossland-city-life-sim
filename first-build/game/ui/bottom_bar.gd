class_name BottomBar
extends Control
## 아래 행동 4칸 바(2026-12-16 밤 화면 예시 스타일): [일][밥][지금 장소 대표(예: 붕어빵 노점)][쉬기].
## 누르면 지금 장소에서 할 수 있는 것 목록이 아래에서 뜨는 판(work·food·here·rest 쪽)을 연다(main.toggle). 고른 칸은 밝게.
## 셋째 칸 이름은 지금 서 있는 장소, 아이콘은 그 장소의 첫 행동 그림(없으면 지도).
## 막대가 경계를 넘으면 글 색(배고픔 위험이면 [밥] 주황, 체력 위험이면 [쉬기] 초록).

signal pressed_id(id: String)

const IDS := ["work", "food", "here", "rest"]
const ICONS := {"work": "work", "food": "meal", "rest": "rest"}

var _panel: Panel
var _btns := {}
var _labels := {}
var _icons := {}
var _active := ""
var _here_key := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.edge_box("hud", 22, 0))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP   # 칸 사이 틈 누름이 장면으로 새지 않게
	add_child(_panel)
	for id in IDS:
		var b := UiKit.cell("hud", Data.text("bar." + id))
		b.set_meta("text", Data.text("bar." + id))
		b.pressed.connect(func() -> void: pressed_id.emit(id))
		_panel.add_child(b)
		var ic := UiKit.icon_rect(str(ICONS.get(id, "map")), 44)
		b.add_child(ic)
		var l := UiKit.put_label(b, Data.text("bar." + id), "small", "text", true, Vector2.ZERO, 160, HORIZONTAL_ALIGNMENT_CENTER)
		_btns[id] = b
		_labels[id] = l
		_icons[id] = ic
	resized.connect(_layout)
	set_active("")


func _layout() -> void:
	if _panel == null or size.x <= 0.0:
		return
	var m := float(UiStyle.num("m2"))
	var ch := float(UiStyle.num("bar_cell_h"))
	_panel.position = Vector2(m, 4)
	_panel.size = Vector2(size.x - m * 2.0, ch + 12.0)
	var cw := (_panel.size.x - 12.0 - 8.0 * 3.0) / 4.0
	for i in IDS.size():
		var b: Button = _btns[IDS[i]]
		b.position = Vector2(6.0 + i * (cw + 8.0), 6)
		b.size = Vector2(cw, ch)
		(_icons[IDS[i]] as TextureRect).position = Vector2((cw - 44.0) * 0.5, 6)
		var l: Label = _labels[IDS[i]]
		l.position = Vector2(4, ch - 36.0)
		l.size = Vector2(cw - 8.0, 30)


func button(id: String) -> Button:
	return _btns.get(id)


func label(id: String) -> Label:
	return _labels.get(id)


## 연 판의 칸을 밝게("" 이면 모두 보통).
func set_active(id: String) -> void:
	_active = id
	for k in _btns:
		var on: bool = k == id
		var b: Button = _btns[k]
		# 도구 줄과 같은 표시: 연 판은 옅은 주황 바탕(테두리 없음), 누르는 순간 한 단 어둡게(2026-12-17 사용자 "누르면 박스")
		var sb := UiStyle.box(Color(UiStyle.color("orange"), 0.35) if on else Color(0, 0, 0, 0), Color.TRANSPARENT, UiStyle.num("r2"), 0, 0)
		for s in ["normal", "hover", "disabled"]:
			b.add_theme_stylebox_override(s, sb)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.press_bg(Color.TRANSPARENT), Color.TRANSPARENT, UiStyle.num("r2"), 0, 0))
	refresh()


func refresh() -> void:
	var st: Dictionary = Game.state
	if st.is_empty():
		return
	var name := here_name(st)
	(_labels["here"] as Label).text = name
	(_btns["here"] as Button).set_meta("text", name)
	var key := here_icon(st)
	if key != _here_key:
		_here_key = key
		(_icons["here"] as TextureRect).texture = UiStyle.icon(key)
	var hungry := BodyBars.danger("hunger", int(st.get("hunger", 0)))
	var tired := BodyBars.danger("energy", int(floor(Rules.energy_now(st, Clock.now()))))
	_tint("food", "hunger" if hungry else "")
	_tint("rest", "energy" if tired else "")
	_tint("work", "")
	_tint("here", "")


## 지금 장소 칸 이름: 장소 목록이 있는 동이면 그 장소(붕어빵 노점), 없으면 구역 이름(시그널 타워).
static func here_name(st: Dictionary) -> String:
	var pl := Places.current(st)
	if not pl.is_empty() and str(pl.get("name", "")) != "":
		return str(pl["name"])
	return Rules.district_name(str(st.get("district", "")))


## 지금 장소 칸 아이콘: 그 장소에서 할 수 있는 첫 행동의 그림(job.stall -> stall), 없으면 지도.
static func here_icon(st: Dictionary) -> String:
	var here := Places.current_id(st)
	var dist := str(st.get("district", ""))
	if here == "" and UiStyle.icon(dist) != null:   # 장소 목록 없는 구역(시그널 타워): 그 구역 아이콘(배달 스쿠터가 뜨던 것 고침)
		return dist
	for id in Rules.actions_here(st):
		var sid := str(id)
		if sid == "sleep" or (here != "" and Places.of_action(st, sid) != here):
			continue
		var k := sid.get_slice(".", 1)
		if UiStyle.icon(k) != null:
			return k
	return "map"


func _tint(id: String, color_key: String) -> void:
	var c := UiStyle.color(color_key) if color_key != "" else (UiStyle.color("moss") if id == _active else UiStyle.color("text"))
	(_labels[id] as Label).add_theme_color_override("font_color", c)
