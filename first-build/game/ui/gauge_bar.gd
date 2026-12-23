class_name GaugeBar
extends Button
## 위 상태 카드의 게이지 한 칸(체력·배고픔·스트레스). 얇은 단색 막대(그림자·그라데이션 없음).
##   윗줄에 아이콘 + 글("체력 74", 체력은 오른쪽에 "21:10 가득"이 들어갈 때만), 아래 끝에 얇은 막대. 칸 바탕 없음.
## 누름 칸은 단추 전체(높이 56 이상), 눈에 보이는 몫은 vis_h. 자식 "Pill"(UiKit.pill_rect가 찾는다)이 보이는 몫을 그린다(눌림 색).

const BAR_R := 3
const LABEL_H := 34.0

var key := ""
var vis_h := 38.0
var bar_h := 9.0
var icon_px := 22.0
var frac := 0.0
var num: Label
var extra: Label
var _pill: Panel
var _track: Panel
var _fill: Panel
var _icon: TextureRect


## p: style.json top_bar의 g_h·g_bar·g_icon·g_font
static func make(k: String, icon_id: String, aname: String, radius: int, p: Dictionary) -> GaugeBar:
	var g := GaugeBar.new()
	g.key = k
	g.vis_h = float(p.get("g_h", 38))
	g.bar_h = float(p.get("g_bar", 9))
	g.icon_px = float(p.get("g_icon", 22))
	g.focus_mode = Control.FOCUS_NONE
	g.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	for s in ["normal", "hover", "focus", "disabled", "pressed"]:
		g.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	g.tooltip_text = ""
	g.set_meta("aname", aname)
	g._pill = g._panel("Pill", UiStyle.box(Color.TRANSPARENT, Color.TRANSPARENT, radius, 0, 0))
	g._track = g._panel("Track", UiStyle.box(UiStyle.color("track"), Color.TRANSPARENT, BAR_R, 0, 0))
	g._fill = g._panel("Fill", UiStyle.box(UiStyle.color(k), Color.TRANSPARENT, BAR_R, 0, 0))
	g._icon = UiKit.icon_rect(icon_id, g.icon_px)
	g._icon.name = "Icon"
	g.add_child(g._icon)
	g.num = g._label(str(p.get("g_font", "name")), "text", true, HORIZONTAL_ALIGNMENT_LEFT)
	g.extra = g._label("tag", "muted", false, HORIZONTAL_ALIGNMENT_RIGHT)
	g.resized.connect(g._fit)
	g.button_down.connect(func() -> void: (g._pill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UiStyle.press_bg(Color.TRANSPARENT))
	g.button_up.connect(func() -> void: (g._pill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color.TRANSPARENT)
	Juice.press(g)
	return g


func _panel(n: String, sb: StyleBoxFlat) -> Panel:
	var p := Panel.new()
	p.name = n
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


func _label(size_key: String, color_key: String, is_bold: bool, align: int) -> Label:
	var l := UiStyle.label("", size_key, color_key, is_bold)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func set_value(label_text: String, f: float, extra_text: String) -> void:
	frac = clampf(f, 0.0, 1.0)
	num.text = label_text
	extra.text = extra_text
	_fit()


## 글이 시작하는 x(아이콘 오른쪽).
func text_x() -> float:
	return icon_px + 6.0


## 이 칸에 라벨 글과 오른쪽 글(가득 시각)이 다 들어가는 폭.
func need_w(label_text: String, extra_text: String) -> float:
	return text_x() + UiKit.text_w_of(num, label_text) + ((8.0 + UiKit.text_w_of(extra, extra_text)) if extra_text != "" else 0.0) + 2.0


func _bar(x: float, y: float, w: float) -> void:
	_track.position = Vector2(x, y)
	_track.size = Vector2(maxf(0.0, w), bar_h)
	_fill.position = _track.position
	_fill.size = Vector2(maxf(bar_h, w * frac), bar_h)
	_fill.visible = frac > 0.0


func _fit() -> void:
	if _pill == null:
		return
	var py := roundf((size.y - vis_h) * 0.5)
	_pill.position = Vector2(0, py)
	_pill.size = Vector2(size.x, vis_h)
	var tx := text_x()
	var tr := vis_h - bar_h - 4.0   # 윗줄 높이
	var cy := py + tr * 0.5
	_icon.position = Vector2(0, roundf(cy - icon_px * 0.5))
	var ew := UiKit.text_w(extra) if extra.text != "" else 0.0
	extra.visible = ew > 0.0 and tx + UiKit.text_w(num) + 8.0 + ew <= size.x
	num.position = Vector2(tx, roundf(cy - LABEL_H * 0.5))
	num.size = Vector2(maxf(0.0, size.x - tx - ((ew + 8.0) if extra.visible else 0.0)), LABEL_H)
	extra.position = Vector2(size.x - ew - 1.0, roundf(cy - LABEL_H * 0.5))
	extra.size = Vector2(ew + 1.0, LABEL_H)
	_bar(0.0, py + vis_h - bar_h, size.x)
