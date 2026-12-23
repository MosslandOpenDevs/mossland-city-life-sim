class_name SideRail
extends Control
## 오른쪽 도구 세로 줄(2026-12-16 밤 화면 예시 스타일): [휴대폰][지도][가방][수첩][묻기]. 둥근 네모 아이콘 + 이름.
## 휴대폰 칸에만 안 읽은 알림 수(빨강 동그라미). 연 판의 칸은 주황 테. 휴대폰은 대본이 휴대폰을 켠 뒤에 나타난다(자리는 지킴).

signal pressed_id(id: String)

const IDS := ["phone", "map", "bag", "diary", "ask"]

var _btns := {}
var _badge: Panel
var _badge_l: Label
var _active := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := float(UiStyle.num("rail_w"))
	var h := float(UiStyle.num("rail_btn_h"))
	var y := 0.0
	for id in IDS:
		var b := UiKit.cell("hud", Data.text("rail." + id))
		b.set_meta("text", Data.text("rail." + id))
		b.position = Vector2(0, y)
		b.size = Vector2(w, h)
		b.pressed.connect(func() -> void: pressed_id.emit(id))
		add_child(b)
		# 2026-12-17 사용자 "박스는 없고 아이콘만" -> 모양 A(아이콘 + 테두리 두른 이름) 고름
		var isz := 58.0
		var ic := UiKit.icon_rect(id, isz)   # 그림은 assets/art/icons/<id>.png(phone·map·bag·diary·ask)
		ic.position = Vector2((w - isz) * 0.5, 2)
		b.add_child(ic)
		var l := UiKit.put_label(b, Data.text("rail." + id), "tag", "text", true, Vector2(0, h - 30.0), w, HORIZONTAL_ALIGNMENT_CENTER)
		l.size.y = 26
		l.add_theme_color_override("font_outline_color", Color(UiStyle.color("hud"), 1.0))   # 판이 반투명이어도 글 테두리는 진하게
		l.add_theme_constant_override("outline_size", 8)
		_btns[id] = b
		y += h + float(UiStyle.num("rail_gap"))
	size = Vector2(w, y)
	_badge = Panel.new()
	_badge.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("badge"), UiStyle.color("page"), 999, 2, 0))
	_badge.size = Vector2(34, 34)
	_badge.position = Vector2(w - 26, -8)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.name = "Badge"
	(_btns["phone"] as Button).add_child(_badge)
	_badge_l = UiKit.put_label(_badge, "", "tag", "text", true, Vector2.ZERO, 34, HORIZONTAL_ALIGNMENT_CENTER)
	_badge_l.size.y = 34
	_badge_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	set_active("")


func button(id: String) -> Button:
	return _btns.get(id)


## 화면 좌표 at에 있는 누를 수 있는 칸의 아이디("" 이면 없음). 판의 어두운 곳을 눌렀는데 그 자리가 도구 줄 칸이면 판을 바꿔 열려고(2026-12-17 QA).
func id_at(at: Vector2) -> String:
	if not is_visible_in_tree():
		return ""
	for k in _btns:
		var b: Button = _btns[k]
		if b.mouse_filter != Control.MOUSE_FILTER_IGNORE and b.get_global_rect().has_point(at):
			return k
	return ""


## 연 판의 칸에 옅은 주황 동그라미("" 이면 모두 끔). 수첩·묻기(세부 카드)도 같은 표시.
func set_active(id: String) -> void:
	_active = id
	for k in _btns:
		var on: bool = k == id
		var b: Button = _btns[k]
		var sb2: StyleBox = UiStyle.box(Color(UiStyle.color("orange"), 0.35), Color.TRANSPARENT, 999, 0, 0) if on else StyleBoxEmpty.new()   # 상자 없음: 연 판은 옅은 주황 동그라미
		for s in ["normal", "hover", "disabled"]:
			b.add_theme_stylebox_override(s, sb2)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())   # 누른 뒤 남는 포커스 상자가 주황을 두 번 칠하지 않게
		b.add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.press_bg(Color.TRANSPARENT), Color.TRANSPARENT, 999, 0, 0))


func refresh() -> void:
	var st: Dictionary = Game.state
	if st.is_empty():
		return
	var n := int(st.get("unread", 0))
	_badge.visible = n > 0
	_badge_l.text = str(mini(n, 99))
	var phone: Button = _btns["phone"]
	var on := Game.has_flag("ui_phone_button") or Game.has_flag("day1_arrived")   # "휴대폰이 울렸다" 순간에 나타남(대본 ui show phone_button)
	if on and phone.modulate.a < 1.0 and phone.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		Juice.fade_in(phone, 0.2)
	elif not on:
		phone.modulate.a = 0.0   # 자리는 지킨다(아래 칸이 위로 밀리지 않게)
	phone.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
