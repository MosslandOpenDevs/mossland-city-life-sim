class_name MapScreen
extends Control
## [지도](2026-12-16 다시 짬, 근거 기획/조사/그림자료_지도.md, 기획 17_화면_첫판 2번): 판 틀 없이 위 띠와 아래 바 사이를
## 지도 그림이 가득 채운다. 넓은 세계 지도(2026-12-16, 세로로 긴 한 장)를 places.json map_scale 배율로 그리고
## 상하좌우로 끈다(확대 없음). 처음엔 지금 있는 곳을 가운데로. 오른쪽 위 [✕]만.
## 처음엔 시트 없음. 구역을 고르면 아래에서 시트(구역 이름·대표 장소, 탈것 알약 한 줄, 금빛 [이동])가 올라오고,
## 고른 구역이 가려지지 않게 지도를 밀어 올린다. 지도 빈 곳을 누르면 시트가 내려간다.
## 2026-12-16 시안_동네지도·도시지도: 위에 머리 카드(제목 28 + 흐린 한 줄 18 + 오른쪽 알약 [도시 지도 ›]/[‹ 동네], ✕),
## 그 아래 지도는 둥근 카드(좌우·아래 16 안쪽) 안. 이름표·얼굴·자물쇠는 MapView, 아래 시트는 카드 위로 올라온다.
## 쪽 사전은 Pages._map 그대로(map, head, head_sub, cards, action, aside). 누름은 cmd(사전) -> Board._cmd.

signal cmd(c: Dictionary)
signal close_pressed

const SHEET_H := 320.0   # 머리(59)+탈것(96)+금빛(80)+여백이 들어가는 높이 한 값(넘치면 시트가 커져 흔들림)
const TAP_PX := 18.0               # 뗄 때 이만큼 안 움직였고
const TAP_SEC := 0.5               # 이만큼 안에 뗐으면 누름(아니면 끌기)
const SEC := 0.22
var map_view: MapView
var _page: Dictionary = {}
var _off := Vector2.ZERO          # 지도 끌림(상하좌우, 0 이하)
var _placed := false              # 처음 자리(지금 있는 곳을 가운데)를 잡았나
var _press := Vector2.ZERO
var _press_ms := 0
var _press_off := Vector2.ZERO
var _down := false
var _dragging := false
var _sheet: PanelContainer
var _sheet_up := false
var _head: Label
var _sub: Label
var _pills: HBoxContainer
var _go: Button
var _hint: PanelContainer
var _x: Button
var _peek: Button                 # 세계 지도 시트의 흐린 [동네 보기]
var _note: PanelContainer         # 동네 지도 닫힌 곳: 자물쇠 + "아직 문을 안 열었어요"
var _back: Button                 # 동네 지도 왼쪽 위 [‹ 도시 지도]
var _title: Panel                 # 머리 카드(Panel: PanelContainer면 글 둘이 가운데로 겹침)(제목 + 한 줄 + 알약 + ✕)
var _title_l: Label
var _title_sub: Label
var _area: Control                # 지도 카드(둥근 모서리, 안에서 지도를 끈다)
var _town := false
var _dock: MapDock               # 동네 지도 아래: 할 일 칸 / 고른 장소 세부 카드(ui/map_dock.gd)
var _home_off := Vector2.ZERO    # 지도 가운데 자리(누름으로 바뀌지 않는다)
var _cover := 0.0                 # 아래 카드가 지도 카드를 덮는 높이(그만큼만 위로 올릴 수 있음)
var _sheet_tw: Tween              # 시트 오르내림(새로 정하면 앞 것을 끊는다: 오르는 중에 다른 쪽으로 바뀌면 시트가 남는 문제)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_input)
	resized.connect(_layout)
	var bg := ColorRect.new()
	bg.color = UiStyle.color("page")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_area = Control.new()
	_area.clip_contents = true
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_area)
	_area.add_child(UiKit.corner_cover(UiStyle.num("r2"), "page"))
	_sheet = PanelContainer.new()
	_sheet.set_meta("overlay", true)   # 겹쳐 뜨는 시트(위치 시험에서 뺌)
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	var bx := UiStyle.box(UiStyle.color("page"), Color.TRANSPARENT, UiStyle.num("radius_board"), 0, 0)
	bx.corner_radius_bottom_left = 0
	bx.corner_radius_bottom_right = 0
	_sheet.add_theme_stylebox_override("panel", bx)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 20)
	_sheet.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	pad.add_child(col)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 12)
	col.add_child(hr)
	_head = UiStyle.label("", "title", "text", true)
	_head.autowrap_mode = TextServer.AUTOWRAP_OFF
	hr.add_child(_head)
	_sub = UiStyle.label("", "small", "muted")
	_sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub.clip_text = true
	hr.add_child(_sub)
	_peek = UiStyle.button("", "small")
	_peek.custom_minimum_size = Vector2(0, 56)
	_peek.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.color("card"), Color.TRANSPARENT, 999, 0, 16))
	_peek.pressed.connect(func() -> void: cmd.emit(_page.get("peek", {}).get("cmd", {})))
	hr.add_child(_peek)
	_pills = HBoxContainer.new()
	_pills.add_theme_constant_override("separation", 10)
	col.add_child(_pills)
	_go = UiStyle.gold_button("")
	_go.pressed.connect(_on_go)
	col.add_child(_go)
	_note = PanelContainer.new()   # 자물쇠 + 한 줄(닫힌 곳, 안 열린 곳, 못 가는 까닭)
	var nb := UiStyle.box(UiStyle.color("card"), Color.TRANSPARENT, 999, 0, 8)
	nb.content_margin_left = 20
	nb.content_margin_right = 20
	_note.add_theme_stylebox_override("panel", nb)
	_note.custom_minimum_size = Vector2(0, 88)
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 8)
	_note.add_child(nr)
	var lk := TextureRect.new()
	lk.texture = UiStyle.icon("lock")
	lk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lk.custom_minimum_size = Vector2(32, 32)
	lk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lk.modulate = UiStyle.color("lock")
	nr.add_child(lk)
	var nl := UiStyle.label("", "body", "muted", true)
	nl.autowrap_mode = TextServer.AUTOWRAP_OFF
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nr.add_child(nl)
	col.add_child(_note)
	add_child(_sheet)
	_title = Panel.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("card"), Color.TRANSPARENT, UiStyle.num("r2"), 0, 0))
	add_child(_title)
	_title_l = UiKit.put_label(_title, "", "line", "text", true, Vector2(20, 10), 400)   # 제목 줄과 흐린 줄은 위아래로
	_title_sub = UiKit.put_label(_title, "", "tag", "muted", false, Vector2(20, 58), 400)
	_back = UiStyle.button("", "small")
	_back.custom_minimum_size = Vector2(0, 56)
	for k in ["normal", "hover", "pressed", "focus"]:   # 상태마다 같은 여백(눌림·올림 상태의 기본 여백이 커서 "‹ 동"으로 잘렸음, QA 7번)
		_back.add_theme_stylebox_override(k, UiStyle.box(UiStyle.color("card_hi"), Color.TRANSPARENT, 999, 0, 18))
	_back.pressed.connect(func() -> void: cmd.emit(_page.get("town", {}).get("back_cmd", _page.get("town_cmd", {}))))
	Juice.press(_back)
	add_child(_back)
	_hint = UiStyle.chip("", "page", "text")
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	_x = UiKit.close_button("card_hi")   # 모든 뜨는 창과 같은 닫기(동그라미 56, 누름 칸 88)
	_x.pressed.connect(func() -> void: close_pressed.emit())
	add_child(_x)
	_dock = MapDock.new(self)


## 쪽 사전을 보인다. 처음이면 지도를 만들고, 다음부터는 고른 곳과 시트만 바꾼다.
func show_page(pg: Dictionary) -> void:
	_page = pg
	var m: Dictionary = pg.get("map", {})
	var sel := ""
	for n in m.get("nodes", []):
		if bool((n as Dictionary).get("sel", false)) and not bool(n.get("here", false)):
			sel = str(n["id"])
	if map_view != null and str(map_view._data.get("art", "")) != str(m.get("art", "")):   # 세계 지도 <-> 동네 지도, 다른 동네
		map_view.queue_free()
		map_view = null
		_placed = false
		_sheet_up = false
	_town = bool(m.get("town", false))
	if map_view == null:
		map_view = MapView.new()
		map_view.setup(m)
		map_view.locked.connect(show_locked)
		map_view.picked.connect(func(id: String) -> void:
			cmd.emit({"page": [str(_page.get("map", {}).get("pick_page", "map")), str(_page.get("map", {}).get("pick_prefix", "")) + id]}))
		map_view.face_picked.connect(func(who: String) -> void: cmd.emit({"person": who}))
		_area.add_child(map_view)
		_area.move_child(map_view, 0)
		_layout()
	else:
		map_view.set_sel(sel)
	_hint.get_child(0).text = str(pg.get("aside", ""))
	_hint.visible = str(pg.get("aside", "")) != "" and sel == ""
	var tw: Dictionary = pg.get("town", {})
	_title_l.text = str(tw.get("name", "")) if _town else Data.text("h2.city_title")
	_title_sub.text = str(pg.get("map_sub", ""))
	_back.text = Data.text("h2.city_map") if _town else Data.text("h2.town_back")
	_back.visible = _town or not (pg.get("town_cmd", {}) as Dictionary).is_empty()
	_fill_sheet(pg)
	var dsel := ""   # 동네 지도: 지금 여기도 고를 수 있음(세부 카드)
	for n in m.get("nodes", []):
		if bool((n as Dictionary).get("sel", false)):
			dsel = str(n["id"])
	_sheet.visible = not _town   # 동네 지도는 시트 대신 붙은 세부 카드
	_set_sheet(dsel != "" if _town else sel != "", dsel if _town else sel)
	_layout()
	_dock.show(pg, _town, dsel)


func title_text() -> String:
	return _title_l.text


func _layout() -> void:
	if map_view == null or size.y <= 0.0:
		return
	var m := float(UiStyle.num("m2"))
	var hh := float(UiStyle.num("map_head_h")) + 8.0
	_title.position = Vector2(m, 8)
	_title.size = Vector2(size.x - m * 2.0, hh)
	_title_l.size.x = size.x - 300.0
	_title_sub.size.x = size.x - 300.0
	_title_l.size.y = 44
	_title_sub.position.y = 58
	_area.position = Vector2(m, 8 + hh + 8)
	# 지도 카드 크기는 동네·도시 같은 값(아래 할 일 칸 자리 고정): 고르거나 쪽을 바꿔도 카드가 줄었다 늘지 않게(2026-12-16 위치 시험)
	var below := _dock.reserve() if _dock != null else 0.0
	_area.size = Vector2(size.x - m * 2.0, size.y - _area.position.y - m - below)
	var asz := _area.size
	var ts := map_view.tex_size()
	# 동네 지도: 카드를 덮는 배율(끌기 없음). 도시 지도: 통째로 한 화면(사용자 2026-12-16 "마우스로 움직이기 힘드니 한 화면에"), 비율 유지·가운데
	var k := maxf(asz.x / ts.x, asz.y / ts.y) if _town else minf(asz.x / ts.x, asz.y / ts.y)
	var new_size := (ts * k).round()
	if not map_view.size.is_equal_approx(new_size):
		map_view.size = new_size
	_home_off = ((asz - map_view.size) * 0.5).round()
	if not _placed or not _sheet_up:   # 처음과 고른 곳이 없을 때만 가운데로(누름으로 카메라를 옮기지 않는다)
		_off = _home_off
	_placed = true
	map_view.view_left = maxf(0.0, -_home_off.x)   # 이름표는 보이는 폭 안으로
	map_view.view_right = map_view.view_left + minf(asz.x, map_view.size.x)
	map_view._place()
	_apply()
	_x.size = _x.custom_minimum_size   # 컨테이너 밖이라 크기를 직접
	_x.position = Vector2(size.x - m - _x.size.x - 12, 8 + (hh - _x.size.y) * 0.5)
	_back.custom_minimum_size.x = _back.get_theme_font("font").get_string_size(_back.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _back.get_theme_font_size("font_size")).x + 40.0
	_back.reset_size()
	_back.position = Vector2(_x.position.x - _back.size.x - 8, 8 + (hh - _back.size.y) * 0.5)
	_hint.reset_size()
	_hint.position = Vector2((size.x - _hint.size.x) * 0.5, size.y - _hint.size.y - 24)
	_sheet.size = Vector2(size.x, SHEET_H)
	_sheet.position.y = size.y - SHEET_H if _sheet_up else size.y
	if _dock != null:
		_dock.layout()


## 고른 곳(이름표 아래 끝)이 덮개 윗변(cover_top, 이 화면 좌표)보다 아래면 그 차이만큼만 지도를 올린 자리. 아니면 지금 자리.
func _reveal_off(sel: String, cover_top: float) -> Vector2:
	if sel == "" or map_view == null:
		return _off
	var bottom := map_view.zone_pos(sel).y + 60.0   # 이름표·얼굴까지
	var lab := map_view.label_rect(sel)
	if lab.size.y > 0.0:
		bottom = lab.end.y + 12.0
	var screen_y := _area.position.y + _off.y + bottom
	if screen_y <= cover_top:
		return _off
	return _clamp(_off - Vector2(0, screen_y - cover_top))


## 동네 지도: 붙은 세부 카드가 고른 곳을 덮으면 그만큼만 올린다(MapDock이 카드 높이를 안 뒤 부름).
func reveal_for_dock(card_top_global: float) -> void:
	if map_view == null or not _town:
		return
	var sel := ""
	for n in _page.get("map", {}).get("nodes", []):
		if bool((n as Dictionary).get("sel", false)):
			sel = str(n["id"])
	var top := card_top_global - global_position.y
	_cover = maxf(0.0, (_area.position.y + _area.size.y) - top)
	var want := _reveal_off(sel, top)
	if want.is_equal_approx(_off):
		return
	if _sheet_tw != null and _sheet_tw.is_valid():
		_sheet_tw.kill()
	if Juice.reduce_motion:
		_off = want
		_apply()
		return
	_sheet_tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sheet_tw.tween_method(func(v: Vector2) -> void:
		_off = v
		_apply(), _off, want, SEC)


func _sel_id() -> String:
	for n in _page.get("map", {}).get("nodes", []):
		if bool((n as Dictionary).get("sel", false)) and not bool(n.get("here", false)):
			return str(n["id"])
	return ""


## 자리 한계: 가로는 늘 가운데 자리, 세로는 가운데 자리에서 위로 아래 카드가 덮는 만큼(_cover)까지만.
func _clamp(o: Vector2) -> Vector2:
	var lo := minf(_home_off.y, _area.size.y - map_view.size.y) - _cover
	return Vector2(_home_off.x, clampf(o.y, lo, _home_off.y))


func _apply() -> void:
	_off = _clamp(_off)
	map_view.position = _off
	map_view.keep_labels_in(Rect2(-_off, _area.size))


func _fill_sheet(pg: Dictionary) -> void:
	_head.text = str(pg.get("head", ""))
	_sub.text = str(pg.get("head_sub", ""))
	for c in _pills.get_children():
		_pills.remove_child(c)
		c.queue_free()
	for c in pg.get("cards", []):
		_pills.add_child(MapPill.make(c, func(cm: Dictionary) -> void: cmd.emit(cm)))
	var pk: Dictionary = pg.get("peek", {})
	_peek.visible = not pk.is_empty()
	_peek.text = str(pk.get("text", ""))
	_set_note(str(pg.get("note", "")))
	var act: Dictionary = pg.get("action", {})
	_go.visible = not act.is_empty()
	_go.text = str(act.get("text", ""))
	_go.modulate.a = 1.0 if bool(act.get("ok", true)) else 0.5


func _on_go() -> void:
	var act: Dictionary = _page.get("action", {})
	if not bool(act.get("ok", true)):
		Juice.deny(_go)
		say(str(act.get("reason", "")))
		return
	cmd.emit(act.get("cmd", {}))


func _set_note(text: String) -> void:
	_note.visible = text != ""
	(_note.get_child(0).get_child(1) as Label).text = text


## 지도에서는 토스트 대신 시트가 말한다(Toast.sink): 시트가 올라와 있으면 그 아래 한 줄, 아니면 이름 없는 시트에 한 줄.
func say(text: String) -> void:
	if text == "":
		return
	_sheet.visible = true
	if not _sheet_up:
		_head.text = ""
		_sub.text = ""
		for c in _pills.get_children():
			_pills.remove_child(c)
			c.queue_free()
		_peek.visible = false
		_go.visible = false
		_set_sheet(true, _sel_id() if _sel_id() != "" else map_view._here_id())
	_set_note(text)


## 안 열린 곳 누름: 그 이름(없으면 비움)과 자물쇠 + "아직 길이 없어요" 시트.
func show_locked(id: String) -> void:
	var nm := ""
	for n in _page.get("map", {}).get("nodes", []):
		if str((n as Dictionary)["id"]) == id:
			nm = str(n.get("name", ""))
	_head.text = nm
	_sub.text = ""
	for c in _pills.get_children():
		_pills.remove_child(c)
		c.queue_free()
	_peek.visible = false
	_go.visible = false
	_set_note(Data.text("board.map_locked"))
	_set_sheet(true, id)


## 시트를 올리거나 내린다. 올릴 때 고른 구역이 시트 위쪽에 보이게 지도를 민다.
func _set_sheet(up: bool, sel: String) -> void:
	var was := _sheet_up
	_sheet_up = up
	if _sheet_tw != null and _sheet_tw.is_valid():
		_sheet_tw.kill()
	var to_y := size.y - SHEET_H if up else size.y
	var want := _off
	if map_view != null and not up:   # 고름을 풀면 가운데 자리로
		_cover = 0.0
		want = _home_off
	elif map_view != null and not _town:   # 고른 곳이 아래 시트에 가릴 때만 그만큼 올림, 안 가리면 그대로(2026-12-16 사용자 "누를 때마다 화면이 움직임")
		_cover = maxf(0.0, (_area.position.y + _area.size.y) - (size.y - SHEET_H))
		want = _reveal_off(sel, size.y - SHEET_H)
	if Juice.reduce_motion or was == up and want.is_equal_approx(_off):
		_sheet.position.y = to_y
		_off = want
		if map_view != null:
			_apply()
		return
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sheet_tw = t
	t.tween_property(_sheet, "position:y", to_y, SEC)
	t.tween_method(func(v: Vector2) -> void:
		_off = v
		_apply(), _off, want, SEC)


## 구역들이 화면 칸(box) 안에 들어오게 하는 끌림. 다 못 넣으면 마지막 구역을 칸 가운데로.
func _fit(ids: Array, box: Rect2) -> Vector2:
	var r := Rect2(map_view.zone_pos(str(ids[0])), Vector2.ZERO)
	for id in ids:
		r = r.expand(map_view.zone_pos(str(id)))
	var o := _off
	if r.size.x > box.size.x or r.size.y > box.size.y:
		return _clamp(box.get_center() - map_view.zone_pos(str(ids[-1])))
	for ax in [0, 1]:
		var a: float = r.position[ax] + o[ax]
		var b: float = r.end[ax] + o[ax]
		if a < box.position[ax]:
			o[ax] += box.position[ax] - a
		elif b > box.end[ax]:
			o[ax] -= b - box.end[ax]
	return _clamp(o)


## [이동]: 지금 위치와 갈 곳이 함께 보이게 지도를 0.2초 안에 맞춘 뒤 핀이 미끄러진다(디렉터 2026-12-16).
## 둘이 한 화면에 안 들어오면 갈 곳 쪽으로. 움직임 줄이기면 바로 맞추고 미끄러짐 없음.
## [이동](2026-12-16 디렉터): 시트를 내리고, 갈 곳이 화면 밖일 때만 카메라를 한 번(0.35초), 끝난 뒤 핀이 곧게 0.6초.
## 카메라와 핀은 동시에 움직이지 않는다. 걷기·지하철·택시 모두 같다.
func slide_to(to: String) -> void:
	if map_view == null:
		return
	map_view.still = true   # 핀 둥실·누름 튐 멈춤
	if _sheet_up:
		_set_sheet(false, "")
		if not Juice.reduce_motion:
			await get_tree().create_timer(SEC).timeout
	if true:   # 동네·도시 모두 한 화면이라 카메라 없음(2026-12-16 도시 지도 통짜)
		await map_view.slide_to(to)
		return
	var here := map_view._here_id()
	var view := Rect2(Vector2.ZERO, _area.size).grow(-70)
	var seen := view.has_point(map_view.zone_pos(to) + _off) and (here == "" or view.has_point(map_view.zone_pos(here) + _off))
	if not seen:
		var want := _fit([here, to] if here != "" else [to], Rect2(90, 120, _area.size.x - 180, _area.size.y - 240))
		if Juice.reduce_motion:
			_off = want
			_apply()
		else:
			var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.tween_method(func(v: Vector2) -> void:
				_off = v
				_apply(), _off, want, 0.35)
			await t.finished
	await map_view.slide_to(to)


## 상하좌우 끌기, 누르기는 뗄 때 판정(18픽셀·0.5초 안이면 누름, 어디서 시작해도 끌림).
## 누름은 지도에 맡기고(구역·잠긴 곳), 빈 곳이면 시트를 내린다. 시트가 열린 채 다른 구역을 누르면 그 구역으로 바뀐다.
func _on_input(e: InputEvent) -> void:
	if map_view == null:
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			_down = true
			_dragging = false
			_press = mb.position
			_press_ms = Time.get_ticks_msec()
			_press_off = _off
		elif _down:
			_down = false
			var tap := mb.position.distance_to(_press) <= TAP_PX and Time.get_ticks_msec() - _press_ms <= int(TAP_SEC * 1000.0)
			_dragging = false
			if tap:
				_tap(mb.position)
	elif e is InputEventMouseMotion and _down:
		var d := (e as InputEventMouseMotion).position - _press
		if d.length() > TAP_PX:
			_dragging = true
		# 끌기 없음(동네·도시 지도 모두 한 화면, 2026-12-16 사용자): 움직임은 누름/끌기 가르기에만 쓴다


func _tap(at: Vector2) -> void:
	if not _area.get_rect().has_point(at):
		return
	var hit: bool = await map_view.tap(at - _area.position - map_view.position)
	if not hit and _sheet_up:
		cmd.emit(_page.get("blank_cmd", {"page": ["map", ""]}))
