class_name ResultBox
extends RefCounted
## 결과 카드 숫자 상자(2026-12-16 시안_판, 기획 19번 R1~R3): 돈·체력·배고픔(바뀐 것만 스트레스) 전 → 후.
## 줄을 누르면 그 줄 아래에 까닭 한 줄이 펼쳐진다(한 번에 하나). 값은 Game.last_result(방금 한 행동).

const FRESH_MS := 60000


## 방금 한 행동이 있으면 상자, 없으면 null.
static func make() -> Control:
	var r: Dictionary = Game.last_result
	if r.is_empty() or Time.get_ticks_msec() - int(r.get("at", 0)) > FRESH_MS:
		return null
	var b: Dictionary = r["before"]
	var a: Dictionary = r["after"]
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("card_hi"), Color.TRANSPARENT, UiStyle.num("r2"), 0, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	box.add_child(col)
	var energy_val := "%s → %s" % [b["energy"], a["energy"]]
	var energy_note := _energy_note(a)
	if bool(r.get("collapse", false)):   # 쓰러짐 카드의 "0 → 10"과 같은 이야기: 0까지 떨어졌다가 10
		energy_val = "%s → 0 → %s" % [b["energy"], a["energy"]]
		energy_note = Data.maybe("ui.result.collapse_energy", {"n": int(a["energy"])})
	var rows: Array = [["money", Data.text("h2.bank"), "%s → %s" % [Fmt.money(int(b["money"])), Fmt.money(int(a["money"]))], _money_note(r)],
		["energy", Data.text("body.energy"), energy_val, energy_note],
		["hunger", Data.text("body.hunger"), "%s → %s" % [b["hunger"], a["hunger"]], Data.maybe("ui.result.hunger_note")]]
	if int(a["stress"]) != int(b["stress"]):
		rows.append(["stress", Data.text("body.stress"), "%s → %s" % [b["stress"], a["stress"]], Data.maybe("ui.result.stress_note")])
	# 까닭 칸은 처음부터 자리를 잡아 둔다(펼쳐도 카드 크기·위치가 안 변함). 글이 길면 칸 안에서 스크롤.
	var slot := ScrollContainer.new()
	slot.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	slot.custom_minimum_size = Vector2(0, int(UiStyle.fsize("small") * 1.5) * 2 + 12)
	var note := UiStyle.label(Data.maybe("ui.result.tap_hint"), "small", "muted")
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.add_child(note)
	var shown: Array = [-1]
	for i in rows.size():
		var rw: Array = rows[i]
		var btn := Button.new()
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		btn.custom_minimum_size = Vector2(0, 56)
		btn.set_meta("text", str(rw[1]))
		var hr := HBoxContainer.new()
		hr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(hr)
		var nm := UiStyle.label(str(rw[1]), "small", "muted")
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hr.add_child(nm)
		var v := UiStyle.label(str(rw[2]), "body", "gold" if rw[0] == "money" and int(a["money"]) > int(b["money"]) else "text", true)
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hr.add_child(v)
		col.add_child(btn)
		btn.pressed.connect(func() -> void:   # 하나만 보임, 같은 줄을 또 누르면 안내로 돌아감
			if int(shown[0]) == i or str(rw[3]) == "":
				shown[0] = -1
				note.text = Data.maybe("ui.result.tap_hint")
			else:
				shown[0] = i
				note.text = str(rw[3]))
	col.add_child(slot)
	return box


static func _money_note(r: Dictionary) -> String:
	var b: Dictionary = r["before"]
	var a: Dictionary = r["after"]
	var parts: Array = []
	if str(r.get("kind", "")) == "job":
		var key := str(r["id"]).get_slice(".", 1)
		var j := Rules.job(key)
		var w := Game.weather()
		var season := Clock.season(Clock.now())
		parts.append("%s × %s %s × %s %s" % [UiStyle.short_money(int(j.get("base", 0))), Data.text("weather." + w), Details._x(float((j.get("weather", {}) as Dictionary).get(w, 1.0))),
			Data.text("h2.season_" + season), Details._x(float((j.get("season", {}) as Dictionary).get(season, 1.0)))])
	var repaid := int(b["owed"]) - int(a["owed"])
	if repaid > 0:
		parts.append(Data.text("ui.result.debt_part", {"repaid": Fmt.money(repaid)}))
	if bool(r.get("accident", false)):
		parts.append(Data.maybe("ui.card.storm_accident"))
	return " · ".join(PackedStringArray(parts))


static func _energy_note(a: Dictionary) -> String:
	var left := 100 - int(a["energy"])
	if left <= 0:
		return ""
	return Data.maybe("ui.result.full_in", {"t": Clock.span(Rules.full_at(Game.state, Clock.now()) - Clock.now())})
