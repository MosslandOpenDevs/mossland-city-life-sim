extends Node
## 위치 시험(2026-12-16, 사용자 "버튼을 누를 때마다 화면이 움직임"): 누르기 전후 모든 화면 요소의 전역 자리·크기를 재서,
## 누르지 않은 것이 움직이거나 크기가 바뀌면 실패. 누른 결과로 새로 뜨는 것(세부 카드·토스트·돈 튀기·판)은 겹쳐 뜨므로 비교에서 뺀다.
## 실행: "$G" --headless --path game res://tests/still_test.tscn  — 마지막 줄 "위치 시험: 통과 N / 실패 0"
## 사진(창을 띄웠을 때만): test-output/game/first-version-screens/160_도시지도_통짜.png

const TOL := 1.0
var main: Node
var passed := 0
var failed := 0
var checks := 0
var _talk_base := {}


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  실패: " + what)


func _ready() -> void:
	SaveStore.path = "user://still_test_save.json"
	SaveStore.remove()
	Sfx.muted = true
	Game.state = {}
	if DisplayServer.get_name() != "headless":
		get_window().size = Vector2i(720, 1280)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	await _to_home()
	await _photo("162_홈_예시스타일")
	print("== 누를 수 있어 보임")
	affordance()
	print("== 홈 칸")
	await home_cells()
	print("== 세부 카드 바꾸기·가운데")
	await card_swap()
	print("== 동네 지도")
	await town_map()
	print("== 도시 지도")
	await city_map()
	print("== 판(가방·나)")
	await boards()
	print("== 대화 선택지")
	await talk_steps()
	print("위치 시험: 통과 %d / 실패 %d (비교 %d번)" % [passed, failed, checks])
	SaveStore.remove()
	main.queue_free()
	Toast.host = null
	Toast._current = null
	await get_tree().process_frame
	get_tree().quit()


# ---------- 재기 ----------

## 비교할 것: 무대 안 보이는 Control 전부. 겹쳐 뜨는 층(over), 세부 카드, 토스트, 구름, 떠오르는 글은 뺀다.
func snap() -> Dictionary:
	var out := {}
	_walk(main.frame.stage, out)
	return out


func _walk(n: Node, out: Dictionary) -> void:
	for c in n.get_children():
		if c == main.over or c is DetailCard or c is Toast or c.has_meta("cloud_part") or c is EventCard or c.has_meta("overlay"):
			continue
		if c is Control:
			var cc := c as Control
			if not cc.is_visible_in_tree() or not cc.get_global_rect().intersects(main.frame.stage.get_global_rect()):
				continue   # 안 보이거나 화면 밖(내려가 있는 시트)
			out[cc.get_instance_id()] = [cc.get_global_rect(), str(main.frame.stage.get_path_to(cc)), cc is Label]
		_walk(c, out)


## before/after를 비교. skip은 누른 칸(눌림 크기 변화)과 그 자식.
func same(a: Dictionary, b: Dictionary, what: String, skip_v: Variant = null) -> void:
	var skip: Control = skip_v if is_instance_valid(skip_v) else null
	checks += 1
	var moved: Array = []
	for id in a:
		if not b.has(id):
			continue
		var o := instance_from_id(id)
		if skip != null and o is Node and (o == skip or skip.is_ancestor_of(o)):
			continue
		var ra: Rect2 = a[id][0]
		var rb: Rect2 = b[id][0]
		var dp := ra.position.distance_to(rb.position)
		var ds := (ra.size - rb.size).abs()
		var bad := dp > TOL or (not bool(a[id][2]) and (ds.x > TOL or ds.y > TOL))
		if bad:
			moved.append("%s %s->%s" % [a[id][1], ra, rb])
	if not moved.is_empty():
		print("  [%s] 움직인 것 %d개:" % [what, moved.size()])
		for s in moved.slice(0, 8):
			print("    " + str(s))
	ok(moved.is_empty(), what + ": 누르지 않은 것이 움직이지 않음")


func tap_at(pos: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		get_viewport().push_input(e, true)
		await get_tree().process_frame


func tap(c: Control) -> void:
	await tap_at(c.get_global_rect().get_center())


func settle(sec: float = 0.7) -> void:
	await get_tree().create_timer(sec).timeout


## 누르고 기다린 뒤 비교.
func press_check(c: Control, what: String, sec: float = 0.7) -> void:
	var a := snap()
	await tap(c)
	await settle(sec)
	same(a, snap(), what, c)


# ---------- 장면 ----------

func home_cells() -> void:
	var cells: Array = []
	for k in ["today", "bank", "energy", "hunger", "stress", "timer", "debt"]:
		var c: Button = main.top.cell(k)
		if c != null and c.is_visible_in_tree():
			cells.append([k, c])
	cells.append(["수첩", main.frame.rail.button("diary")])
	cells.append(["묻기", main.frame.rail.button("ask")])
	if main.place._bubble_hit.visible:
		cells.append(["말풍선", main.place._bubble_hit])
	for pair in cells:
		var b: Control = pair[1]
		if b == null:
			continue
		await press_check(b, "홈 %s 열기" % pair[0])
		ok(main.cards.is_open(), "홈 %s: 세부 카드 열림" % pair[0])
		if not main.cards.is_open():
			print("    (열린 카드 없음: 열쇠 %s, 칸 %s)" % [main.cards._key, b.get_global_rect()])
			continue
		_card_centered("홈 %s" % pair[0])
		var a := snap()
		if pair[0] == "energy" or pair[0] == "묻기":
			await close_check(main.cards.card, "세부 카드 " + str(pair[0]), func() -> bool: return not main.cards.is_open())
		else:
			main.cards.card._on_outside(_release(Vector2(4, 4)))   # 카드 밖 누름으로 닫기
			await settle(0.4)
		same(a, snap(), "홈 %s 닫기" % pair[0])


func _release(at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = false
	e.global_position = at
	return e


## 세부 카드: 가로 가운데(좌우 여백 차이 2 이하), 화면 안.
func _card_centered(what: String) -> void:
	if not main.cards.is_open():
		return
	var r: Rect2 = main.cards.card._card.get_global_rect()
	var st: Rect2 = main.frame.stage.get_global_rect()
	var lm := r.position.x - st.position.x
	var rm := st.end.x - r.end.x
	ok(absf(lm - rm) <= 2.0, "%s 카드 좌우 여백 같음(왼 %.0f 오 %.0f)" % [what, lm, rm])
	ok(r.position.y >= st.position.y - 0.5 and r.end.y <= st.end.y + 0.5, "%s 카드가 화면 안" % what)


## 홈의 누름 칸(위 상태·도구 줄·아래 바)은 모두 바탕(테두리 알약·칸)이 보여 단추로 읽힌다. 화살표(› 도형·▶ 글자)는 없다
## (2026-12-16 밤 사용자 "버튼에 화살표 지워").
func affordance() -> void:
	var bad: Array = []
	var arrows: Array = []
	var n := 0
	for root in [main.top, main.frame.rail, main.frame.bottom]:
		for b in (root as Node).find_children("*", "Button", true, false):
			var bb := b as Button
			if not bb.is_visible_in_tree():
				continue
			n += 1
			var sb := bb.get_theme_stylebox("normal")
			var shaped: bool = bb.has_node("Pill") or (sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.0) or root == main.frame.bottom or (root == main.frame.rail)   # 2026-12-17 도구 줄은 상자 없이 아이콘만(사용자)
			if not shaped:
				bad.append(str(bb.get_meta("aname", bb.name)))
	for c in main.frame.hud.find_children("*", "", true, false):
		if c.name == "Chevron" and (c as CanvasItem).is_visible_in_tree():
			arrows.append("Chevron")
		if (c is Label or c is Button) and (c as Control).is_visible_in_tree():
			var t: String = (c as Label).text if c is Label else (c as Button).text
			if t.contains("›") or t.contains("▶"):
				arrows.append(t)
	ok(bad.is_empty() and n >= 14, "홈 누름 칸 %d개 모두 바탕이 보임 %s" % [n, bad])
	ok(arrows.is_empty(), "홈에 화살표 없음 %s" % [arrows])


## 뜨는 창의 닫기 단추: 보이고, 크기가 있고, 화면 안, 누르면 닫힘(is_gone이 참).
func close_check(root: Node, what: String, is_gone: Callable) -> void:
	var x: Control = null
	for c in root.find_children("Close", "Button", true, false):
		if (c as Control).is_visible_in_tree():
			x = c
	var st: Rect2 = main.frame.stage.get_global_rect()
	ok(x != null and x.size.x >= 56.0 and st.encloses(x.get_global_rect()), what + ": 닫기 단추 보임")
	if x == null:
		return
	var mm := InputEventMouseMotion.new()
	mm.position = x.get_global_rect().get_center()
	get_viewport().push_input(mm, true)
	await get_tree().process_frame
	var hov := get_viewport().gui_get_hovered_control()
	await tap(x)
	await settle(0.5)
	var gone := bool(is_gone.call())
	ok(gone, what + ": 닫기 단추로 닫힘")
	if not gone:
		print("    누른 자리 %s 에 있는 것: %s" % [x.get_global_rect().get_center(), hov.get_path() if hov != null else "없음"])


func card_swap() -> void:
	await tap(main.top.cell("energy"))
	await settle()
	var a := snap()
	await tap(main.top.cell("stress"))   # 열린 채 다른 칸: 그 칸 카드로 바뀜
	await settle()
	same(a, snap(), "카드 열린 채 다른 칸", main.top.cell("stress"))
	ok(main.cards.is_open() and main.cards._key == "bar:stress", "다른 칸 카드로 바뀜")
	await _photo("163_카드_가운데_닫기")
	_card_centered("바꾼 카드")
	main.cards.close()
	await settle(0.4)


func _ms() -> MapScreen:
	return main.board._map_screen


func _label(id: String) -> Control:
	var mv: MapView = _ms().map_view
	for c in mv.get_children():
		if c.has_meta("node") and (c.has_meta("label") or c.has_meta("closed")) and str((c.get_meta("node") as Dictionary)["id"]) == id:
			return c
	return null


func town_map() -> void:
	await press_check(main.frame.rail.button("map"), "홈 [지도] 열기(홈은 그대로)", 0.9)
	ok(_ms() != null and _ms()._town, "동네 지도 열림")
	var opened := []
	for n in _ms()._page.get("map", {}).get("nodes", []):
		if bool((n as Dictionary).get("open", false)) and not bool(n.get("here", false)):
			opened.append(str(n["id"]))
	for id in opened.slice(0, 3):
		var l := _label(id)
		if l == null:
			continue
		await press_check(l, "동네 지도 %s 누름" % id, 0.9)
		ok(_ms()._dock.card != null, "동네 지도 %s: 아래 세부 카드" % id)
		if id == opened[0]:
			await _photo("164_동네지도_고름")
	var here_id := ""
	for n in _ms()._page.get("map", {}).get("nodes", []):
		if bool((n as Dictionary).get("here", false)):
			here_id = str(n["id"])
	if here_id != "" and _label(here_id) != null:   # QA 1번: 지금 여기도 눌림
		await press_check(_label(here_id), "동네 지도 지금 여기 %s 누름" % here_id, 0.9)
		ok(_ms()._dock.card != null, "동네 지도 지금 여기: 아래 세부 카드")
	var closed := ""
	for n in _ms()._page.get("map", {}).get("nodes", []):
		if not bool((n as Dictionary).get("open", false)):
			closed = str(n["id"])
	if closed != "" and _label(closed) != null:
		await press_check(_label(closed), "동네 지도 닫힌 곳 %s 누름" % closed, 0.9)
	var a := snap()
	if _ms()._dock.card != null:
		var x := _ms()._dock.card.find_child("Close", true, false)   # 닫기는 머리띠(_band) 안 as Control
		ok(x != null and x.is_visible_in_tree() and x.size.x > 0.0, "동네 지도 세부 카드: 닫기 단추 보임")
		await tap(x)
		await settle(0.9)
		same(a, snap(), "동네 지도 세부 카드 ✕", x)
		ok(_ms()._dock.card == null, "동네 지도 세부 카드: ✕로 닫힘")


func city_map() -> void:
	await press_check(_ms()._back, "동네 -> 도시 지도", 0.9)
	ok(_ms() != null and not _ms()._town, "도시 지도 열림")
	var mv: MapView = _ms().map_view
	var area: Rect2 = _ms()._area.get_global_rect()
	var mr := mv.get_global_rect()
	ok(area.grow(1).encloses(mr), "도시 지도 그림이 카드 안에 통째로(%s 안 %s)" % [area, mr])
	ok(absf((mr.position.x - area.position.x) - (area.end.x - mr.end.x)) <= 2.0 and absf((mr.position.y - area.position.y) - (area.end.y - mr.end.y)) <= 2.0, "도시 지도 가운데 맞춤")
	await _photo("160_도시지도_통짜")
	var ids := []
	for n in _ms()._page.get("map", {}).get("nodes", []):
		if bool((n as Dictionary).get("open", false)) and not bool(n.get("here", false)):
			ids.append(str(n["id"]))
	for id in ids.slice(0, 3):
		var l := _label(id)
		if l == null:
			continue
		var before := mv.get_global_rect()
		await press_check(l, "도시 지도 %s 누름" % id, 0.9)
		ok(mv.get_global_rect().is_equal_approx(before), "도시 지도 %s: 지도 그림 그대로" % id)
	await _photo("161_도시지도_고름")
	var lock := ""
	for n in _ms()._page.get("map", {}).get("nodes", []):
		if not bool((n as Dictionary).get("open", false)) and not str(n["id"]).begins_with("area_"):
			lock = str(n["id"])
	if lock != "" and _label(lock) != null:   # QA 6번: 도시 지도 자물쇠 누르면 시트에 한 줄
		await press_check(_label(lock), "도시 지도 자물쇠 %s 누름" % lock, 0.9)
		ok(_ms()._sheet_up and _ms()._note.visible, "도시 지도 자물쇠: 시트에 '아직 길이 없어요'")
	# 끌기 없음
	var b0 := mv.get_global_rect()
	var c := area.get_center()
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = c
	get_viewport().push_input(e, true)
	var mm := InputEventMouseMotion.new()
	mm.position = c + Vector2(0, -200)
	mm.relative = Vector2(0, -200)
	get_viewport().push_input(mm, true)
	var e2 := e.duplicate() as InputEventMouseButton
	e2.pressed = false
	e2.position = c + Vector2(0, -200)
	get_viewport().push_input(e2, true)
	await settle(0.4)
	ok(mv.get_global_rect().is_equal_approx(b0), "도시 지도 끌어도 그대로")
	# 이름표 겹침 없음
	var labels: Array = mv.get_children().filter(func(x: Node) -> bool: return x.has_meta("label") and (x as Control).visible)
	var lap := 0
	for i in labels.size():
		for j in range(i + 1, labels.size()):
			if (labels[i] as Control).get_global_rect().grow(-1).intersects((labels[j] as Control).get_global_rect().grow(-1)):
				lap += 1
	ok(lap == 0, "도시 지도 이름표 겹침 없음(%d쌍)" % lap)
	await close_check(_ms(), "도시 지도", func() -> bool: return not main.board.is_open)
	if main.board.is_open:
		main.board.close()
	await settle(0.5)


func boards() -> void:
	for k in ["bag", "me", "phone", "work", "here"]:
		var btn: Button = main.top.cell("me") if k == "me" else (main.frame.bottom.button(k) if k in BottomBar.IDS else main.frame.rail.button(k))
		await press_check(btn, "홈 [%s] 판 열기(홈은 그대로)" % k, 0.8)
		for guard in 20:   # 휴대폰 첫 안내 대화가 뜨면 넘긴다(대화가 판을 덮음)
			var tv: TalkView = main.talk
			if not tv.visible:
				break
			if tv._box.has_choices:
				tv._box.picked.emit(tv._box._choices.get_child_count() - 1)
			else:
				tv._advance()
			await settle(0.3)
		var root: Node = main.board._phone if k == "phone" and main.board._phone != null else main.board._panel
		await close_check(root, "판 " + k, func() -> bool: return not main.board.is_open)
		if main.board.is_open:
			main.board.close()
		await settle(0.5)


func talk_steps() -> void:
	var tv: TalkView = main.talk
	var who: String = main.place.resident()
	if who == "":
		print("  (주민 없음, 대화 건너뜀)")
		return
	main.place.resident_pressed.emit(who)
	await settle(0.8)
	if not tv.visible:   # 주민 누름이 카드로 갔으면 선택지 있는 장면을 바로 튼다
		main.cards.close()
		for sid in ["boss_rent", "day2_remember", "settle_boss", "meal", "boss_meet"]:
			if main.talk.play(sid):
				break
		await settle(0.8)
	if not tv.visible:
		print("  (대화 안 뜸, 건너뜀)")
		return
	print("  대화 장면: %s" % tv.runner.scene_id)
	var c0 := checks
	var art := [main.place._art, main.place._who, tv._box._panel]
	var base := art.map(func(c: Control) -> Rect2: return c.get_global_rect())
	for step in 12:
		if not tv.visible:
			break
		if tv._box.has_choices and tv._box._choices.get_child_count() > 1:
			var now := art.map(func(c: Control) -> Rect2: return c.get_global_rect())
			var moved := 0
			for i in art.size():
				if not (now[i] as Rect2).is_equal_approx(base[i]):
					moved += 1
					print("    대화 %s %s -> %s" % [(art[i] as Control).name, base[i], now[i]])
			checks += 1
			ok(moved == 0, "대화 선택지 %d개: 장면 그림·서 있는 사람·대화창 그대로" % tv._box._choices.get_child_count())
			tv._box.picked.emit(0)
		elif tv._box.has_choices:
			tv._box.picked.emit(tv._box.single_index())
		else:
			tv._advance()
		await settle(0.5)
		if tv.visible:
			var now2 := art.map(func(c: Control) -> Rect2: return c.get_global_rect())
			checks += 1
			var bad := false
			for i in art.size():
				if not (now2[i] as Rect2).is_equal_approx(base[i]):
					bad = true
					print("    대화 %d번째 %s %s -> %s" % [step, (art[i] as Control).name, base[i], now2[i]])
			ok(not bad, "대화 %d번째 넘김: 장면 그림·서 있는 사람·대화창 그대로" % step)
	print("  대화 비교 %d번" % (checks - c0))


# ---------- 준비 ----------

func _to_home() -> void:
	_find(main.over, "TitleView").started.emit()
	for guard in 600:
		await get_tree().create_timer(0.05).timeout
		if int(Game.state.get("money", 0)) > 0:
			break
		var form: Node = _find(main.over, "FormView")
		if form != null:
			form._submit()
			continue
		var tv: TalkView = main.talk
		if tv.visible and tv._intro_choices.get_child_count() > 0:
			tv._pick(0)
			continue
		if tv.visible and tv._mode == "place" and not tv._box_top and tv.runner != null:   # 첫 대화들: 선택지 수가 바뀌어도 그림 카드·대사 칸 그대로
			var now: Array = [tv._frame.get_global_rect(), tv._box._panel.get_global_rect()]
			var sid := tv.runner.scene_id
			if not _talk_base.has(sid):
				_talk_base[sid] = now
			else:
				checks += 1
				var same_r: bool = (now[0] as Rect2).is_equal_approx(_talk_base[sid][0]) and (now[1] as Rect2).is_equal_approx(_talk_base[sid][1])
				if not same_r:
					print("    대화 %s 선택지 %d: %s -> %s" % [sid, tv._box._choices.get_child_count(), _talk_base[sid], now])
				ok(same_r, "첫 대화 %s: 넘기고 고르는 동안 그림 카드·대사 칸 그대로" % sid)
		var ms: MapScreen = main.board._map_screen if main.board.is_open else null
		if ms != null and ms._sheet_up and ms._go.visible and not main._sliding:
			ms._go.pressed.emit()
			await get_tree().create_timer(2.0).timeout
			continue
		if tv.visible and tv._box.has_choices and tv._box._choices.get_child_count() > 1:
			tv._box.picked.emit(0)
		elif tv.visible and tv._box.has_choices:
			tv._box.picked.emit(tv._box.single_index())
		elif tv.visible:
			tv._advance()
	for guard in 120:
		_close_cards()
		var tv: TalkView = main.talk
		if not tv.visible and _find(main, "EventCard") == null and guard > 10:
			break
		if tv.visible and tv._box.has_choices:
			tv._box.picked.emit(tv._box._choices.get_child_count() - 1)
		elif tv.visible:
			tv._advance()
		await get_tree().create_timer(0.08).timeout
	main.board.close()
	main.cards.close()
	Toast.clear()
	await settle(1.0)
	print("  홈 준비: 돈 %d, 대화 %s" % [int(Game.state.get("money", 0)), main.talk.visible])


func _photo(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var out := ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	DirAccess.make_dir_recursive_absolute(out)
	get_viewport().get_texture().get_image().save_png(out + name + ".png")


func _close_cards() -> void:
	var card: Node = _find(main, "EventCard")
	while card != null:
		card.done.emit()
		card.get_parent().remove_child(card)
		card.queue_free()
		card = _find(main, "EventCard")


func _find(root: Node, cls: String) -> Node:
	for c in root.get_children():
		if (c.get_script() != null and (c.get_script() as Script).get_global_name() == cls):
			return c
		var f := _find(c, cls)
		if f != null:
			return f
	return null
