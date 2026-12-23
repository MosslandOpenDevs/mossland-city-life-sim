class_name SituationBoard
extends Button
## 장소별 왼쪽 위 상황 판(2026-12-16 밤 화면 예시 스타일). 지금은 시그널 타워 = 도시 신호 판 하나.
## 제목·한 줄 설명(받은 때)·줄 몇 개(도시 분위기, 구역 소식)·맨 아래 "게임 속 이야기이며 투자 조언이 아닙니다." 한 줄.
## 실제 시세 숫자는 금융 감수 전이라 넣지 않는다(도시 공개 상태의 분위기·소식만). 누르면 도시 소식 세부 카드(main이 잇는다).
## 어느 장소에 판이 서는지는 이 파일의 KINDS(구역 -> 종류). 판이 없는 곳에서는 숨는다.

const KINDS := {"signal_tower": "signal"}
const ROWS := 3

var _title: Label
var _sub: Label
var _rows: Array = []
var _note: Label


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	set_meta("aname", Data.text("sit.signal_title"))
	var sb := UiStyle.edge_box("hud", UiStyle.num("radius_card"))
	for k in ["normal", "hover", "focus", "disabled"]:
		add_theme_stylebox_override(k, sb)
	add_theme_stylebox_override("pressed", UiStyle.edge_box("card_press", UiStyle.num("radius_card"), 0))
	Juice.press(self)
	var w := float(UiStyle.num("sit_w"))
	_title = UiKit.put_label(self, Data.text("sit.signal_title"), "small", "text", true, Vector2(20, 14), w - 40.0)
	var dot := Panel.new()
	dot.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("orange"), Color.TRANSPARENT, 999, 0, 0))
	dot.size = Vector2(10, 10)
	dot.position = Vector2(20, 55)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dot)
	_sub = UiKit.put_label(self, "", "tag", "muted", false, Vector2(38, 44), w - 58.0)
	for i in ROWS:
		var line := ColorRect.new()
		line.color = Color(UiStyle.color("line"), 0.8)
		line.position = Vector2(20, 80 + i * 46)
		line.size = Vector2(w - 40.0, 1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
		var name_l := UiKit.put_label(self, "", "tag", "muted", true, Vector2(20, 92 + i * 46), 104)
		var val_l := UiKit.put_label(self, "", "small", "text", true, Vector2(128, 88 + i * 46), w - 148.0)
		_rows.append([name_l, val_l, line])
	_note = UiKit.put_label(self, Data.text("sit.note"), "tag", "muted", false, Vector2(20, 0), w - 40.0)
	size = Vector2(w, 0)


## 지금 구역에 판이 서는가.
static func kind_at(st: Dictionary) -> String:
	return str(KINDS.get(str(st.get("district", "")), ""))


func refresh() -> void:
	var st: Dictionary = Game.state
	visible = not st.is_empty() and kind_at(st) != ""
	if not visible:
		return
	var c: Dictionary = Game.city
	var at := Clock.iso_to_unix(str(c.get("generated_at", ""))) if str(c.get("generated_at", "")) != "" else 0.0
	_sub.text = Data.text("sit.signal_sub", {"ago": Clock.ago_text(at)}) if at > 0.0 and str(c.get("source", "")) != "default" else Data.text("sit.signal_sub_default")
	var items: Array = []
	if bool(c.get("mood_ok", false)) and str(c.get("mood", "")) != "":
		items.append([Data.text("sit.mood"), str(c["mood"])])
	for n in c.get("news", []):
		items.append([str((n as Dictionary).get("source", "")), str(n.get("title", ""))])
	if items.is_empty():
		items.append(["", Data.text("sit.empty")])
	# 줄마다 이름(작은 글) 아래에 값을 판 폭 전체로 최대 3줄까지 이어 쓴다(말줄임 없이 문장이 읽히게, QA 2026-12-16)
	var y := 80.0
	var w := float(UiStyle.num("sit_w")) - 40.0
	for i in ROWS:
		var r: Array = _rows[i]
		var on := i < items.size()
		for x in r:
			(x as CanvasItem).visible = on
		if not on:
			continue
		var name_l: Label = r[0]
		var val_l: Label = r[1]
		name_l.text = str(items[i][0])
		name_l.size = Vector2(w, 24)
		name_l.position = Vector2(20, y + 8)
		var ny := 24.0 if name_l.text != "" else 0.0
		var fnt := val_l.get_theme_font("font")
		var fs := val_l.get_theme_font_size("font_size")
		var txt := UiStyle.wrap_even(str(items[i][1]), fnt, fs, w)
		var lines := txt.split("\n")
		if lines.size() > 3:
			txt = "\n".join(lines.slice(0, 3))
			lines = txt.split("\n")
			txt += "…"
		val_l.text = txt
		val_l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		val_l.clip_text = false
		var lh := ceilf(fnt.get_height(fs)) + 2.0
		val_l.position = Vector2(20, y + 8 + ny)
		val_l.size = Vector2(w, lh * lines.size())
		(r[2] as ColorRect).position = Vector2(20, y)
		y += 8.0 + ny + lh * lines.size() + 6.0
	_note.position.y = y + 8.0
	size = Vector2(float(UiStyle.num("sit_w")), _note.position.y + 42.0)
