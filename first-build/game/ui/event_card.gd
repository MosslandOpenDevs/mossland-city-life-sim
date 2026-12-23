class_name EventCard
extends Control
## 사건 카드(17 6번, 첫 판 5종). 어둡게 깔고 카드가 0.9 -> 1.0으로 0.25초에 나타난다. [확인]은 0.4초 뒤.
## 줄 모양: card_chip(칩), card_title(제목), card_row(작은 숫자 줄), count_up(금빛 큰 숫자, 세어 오름), 그 밖(인용 상자).
## 흔들림은 큰 일(쓰러짐)에만. 금빛 반짝임·테두리 훑기는 없다(2026-12-15 메인).

signal done

var _ok: Button
var _close: Button
var _closed := false


## art: 그림 경로. lines: runner 걸음 목록(kind line). shake: 카드가 뜰 때 흔들지.
func open(art: String, lines: Array, shake: bool = false) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = UiStyle.color("dim")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("layer_3"), Color.TRANSPARENT, UiStyle.num("radius_board"), 0, 0))   # 그림자 없음(2026-12-17)
	card.custom_minimum_size = Vector2(UiStyle.num("card_w"), 0)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	card.add_child(col)
	var t := UiStyle.tex(art)
	if t != null:
		var img := TextureRect.new()
		img.texture = t
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var w := float(UiStyle.num("card_w"))
		img.custom_minimum_size = Vector2(w, w * 2.0 / 3.0)
		img.material = UiStyle.mask(22, false, img.custom_minimum_size)
		col.add_child(img)
	var inner := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, UiStyle.num("pad_card"))   # 카드 안쪽 여백(참고 28)
	col.add_child(inner)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	inner.add_child(body)
	var counts: Array = []
	for s in lines:
		var st: Dictionary = s
		var mark := str(st.get("mark", ""))
		var text := str(st.get("text", ""))
		match mark:
			"card_chip":
				var chip_row := HBoxContainer.new()
				chip_row.add_child(UiStyle.chip(text, "pill_gray", "muted"))
				body.add_child(chip_row)
			"card_title":
				body.add_child(UiStyle.label(text, "big", "text", true))
			"card_row":
				body.add_child(UiStyle.label(text, "body", "muted"))
			"count_up", "count_down":
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 10)
				var head := str(st.get("count_head", text.get_slice("→", 0).strip_edges() + " →" if text.contains("→") else ""))
				if head != "":
					var hl := UiStyle.label(head, "body", "muted")
					hl.autowrap_mode = TextServer.AUTOWRAP_OFF
					hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					row.add_child(hl)
				var money := str(st.get("count_kind", "money")) == "money"
				var down := mark == "count_down"   # 정산서: 통장 전 -> 후로 세어 내려감, 금빛 아님
				var from := int(st.get("count_from", 0))
				var num := UiStyle.label((Fmt.money(from) if money else str(from)), "big", "text" if down else "gold", true)
				num.autowrap_mode = TextServer.AUTOWRAP_OFF
				row.add_child(num)
				body.add_child(row)
				counts.append({"label": num, "from": from, "to": int(st.get("count_to", 0)), "money": money})
			_:
				body.add_child(_quote(st))
	if not counts.is_empty():   # 돈이 오간 카드: 전 → 후 숫자 상자(줄을 누르면 까닭 한 줄)
		var rb := ResultBox.make()
		if rb != null:
			body.add_child(rb)
	_ok = UiStyle.gold_button(Data.text("card.ok"))
	_ok.modulate.a = 0.0
	_ok.disabled = true
	_ok.pressed.connect(_finish)
	body.add_child(_ok)
	Sfx.play("event")
	await get_tree().process_frame
	_add_close(card)
	Juice.pop_in(card, Juice.cfg("card_from_scale", 0.9), Juice.cfg("card_sec", 0.25))
	if shake:
		Juice.shake(card)
	for c in counts:
		var lab: Label = c["label"]
		var as_money: bool = c["money"]
		var tw := Juice.count(lab, int(c["from"]), int(c["to"]), Juice.cfg("first_money_count_sec", 1.2), func(v: int) -> void: lab.text = Fmt.money(v) if as_money else str(v), Fmt.money_step(int(c["from"]), int(c["to"])) if as_money else 1)
		tw.tween_callback(func() -> void:
			Juice.bounce(lab)
			Sfx.play("money"))
	var t2 := create_tween()
	t2.tween_interval(Juice.cfg("card_ok_delay", 0.4))
	t2.tween_callback(func() -> void:
		_ok.disabled = false
		_close.disabled = false)
	t2.tween_property(_ok, "modulate:a", 1.0, 0.15)


## [확인]과 같게 닫는다(두 번 눌려도 한 번만).
func _finish() -> void:
	if _closed:
		return
	_closed = true
	done.emit()
	queue_free()


## 오른쪽 위 닫기 ✕: 코드로 그린 도형(글꼴 기호 없음), 둥근 단색 바탕 56, 누름 칸 88. 카드 맨 위 오른쪽 모서리 안쪽에 둔다.
func _add_close(card: Control) -> void:
	_close = Board.shape_button("x")
	_close.name = "Close"
	_close.size = _close.custom_minimum_size
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("card_hi"), Color.TRANSPARENT, 28, 0, 0))
	disc.position = Vector2(16, 16)
	disc.size = Vector2(56, 56)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_close.add_child(disc)
	_close.move_child(disc, 0)   # 선 아래에 바탕
	_close.disabled = true
	_close.pressed.connect(_finish)
	add_child(_close)
	var r := card.get_global_rect()
	_close.position = Vector2(r.end.x - 88.0 - 6.0, r.position.y + 6.0) - global_position

## 개발 대체 카드(data/text/cards_ko.json의 카드 하나)를 open()이 받는 줄 목록으로.
static func lines_from_data(c: Dictionary, f: Dictionary) -> Array:
	var lines: Array = []
	for ln in c.get("lines", []):
		var d: Dictionary = (ln as Dictionary).duplicate()
		var sp := ScriptDB.speaker(str(d.get("who", "")))
		d["text"] = Fill.apply(str(d.get("text", "")), f)
		d["name"] = str(sp.get("name", ""))
		d["style"] = str(sp.get("style", "talk"))
		lines.append(d)
	return lines


func _quote(st: Dictionary) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("card_hi"), Color.TRANSPARENT, 16, 0, 14))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var who := str(st.get("who", ""))
	if str(st.get("style", "")) == "talk":
		row.add_child(UiStyle.face(who, 72))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	if str(st.get("name", "")) != "":
		col.add_child(UiStyle.label(str(st["name"]), "small", "text", true))
	col.add_child(UiStyle.label(str(st.get("text", "")), "body", "text"))
	return box
