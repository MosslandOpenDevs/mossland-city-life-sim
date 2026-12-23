class_name ActionRow
extends Button
## "이곳에서 할 수 있는 것" 한 줄(17 4번): 윗줄 이름, 아랫줄 미리 보기("체력 −20 · +4만 · 배고픔 +10").
## 못 하는 행동도 누를 수 있다(누르면 흔들림과 까닭 한 줄). 그래서 disabled를 쓰지 않는다.

var action_id := ""
var ok := true
var reason := ""


static func delta(n: int) -> String:
	return ("+" if n > 0 else Fmt.MINUS) + str(absi(n))


static func preview_text(p: Dictionary) -> String:
	var parts: Array = []
	var m := int(p.get("money", 0))
	if m > 0:   # 버는 돈이 먼저(일 카드), 쓰는 돈은 체력 뒤
		parts.append("+" + UiStyle.short_money(m))
	if int(p.get("energy", 0)) != 0:
		parts.append(Data.text("preview.energy", {"n": delta(int(p["energy"]))}))
	if m < 0:
		parts.append(Fmt.MINUS + UiStyle.short_money(absi(m)))
	if int(p.get("hunger", 0)) != 0:
		parts.append(Data.text("preview.hunger", {"n": delta(int(p["hunger"]))}))
	if int(p.get("stress", 0)) != 0:
		parts.append(Data.text("preview.stress", {"n": delta(int(p["stress"]))}))
	return Data.text("preview.sep").join(PackedStringArray(parts))


## Menus 줄 하나({title, sub, ok, reason, warn, cmd})로 만든다. 누르면: 되면 on_cmd(cmd), 안 되면 흔들림과 까닭 한 줄.
static func from_row(r: Dictionary, on_cmd: Callable) -> ActionRow:
	var a := ActionRow.new()
	a.setup(str(r.get("title", "")), str(r.get("sub", "")), bool(r.get("ok", true)), str(r.get("reason", "")), bool(r.get("warn", false)))
	var cmd: Dictionary = r.get("cmd", {})
	a.pressed.connect(func() -> void:
		if not a.ok:
			Juice.deny(a)
			Toast.show_text(a.reason)
			return
		on_cmd.call(cmd))
	return a


func setup(title: String, sub: String, is_ok: bool, why: String = "", warn: bool = false) -> void:
	ok = is_ok
	reason = why
	text = ""
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0, UiStyle.num("row_h"))
	var r := UiStyle.num("radius_button")
	add_theme_stylebox_override("normal", UiStyle.box(UiStyle.color("card"), UiStyle.color("line"), r, 2))
	add_theme_stylebox_override("hover", UiStyle.box(UiStyle.color("card"), UiStyle.color("line"), r, 2))
	add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.press_bg(UiStyle.color("card")), UiStyle.color("line"), r, 2))   # 누름: 테 색 그대로, 한 단 어둡게
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 18
	col.offset_right = -18
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var t := UiStyle.label(title, "button", "text" if is_ok else "lock", true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	var s := UiStyle.label(sub if is_ok else why, "small", ("warn" if warn else "muted") if is_ok else "lock")
	s.autowrap_mode = TextServer.AUTOWRAP_OFF
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(s)
	Juice.press(self)
