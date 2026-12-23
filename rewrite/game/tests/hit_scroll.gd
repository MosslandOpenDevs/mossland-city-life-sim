extends RefCounted
## 단추 맞힘 시험의 끌기 스크롤 묶음(hit_test.gd가 부른다). 휴대폰처럼 단추 위에 손가락을 대고 위아래로 끈다.
## (1) 단추 위에서 끌면 목록이 스크롤되고 그 단추는 눌리지 않으며 눌린 모양도 풀린다.
## (2) 기준 거리(drag.slop_px)보다 덜 움직이고 떼면 그 단추가 한 번 눌린다.
## 지도 탭, 일 탭, 전체 공고(일자리 목록)에서 본다.
## 화면 클래스(Page 등)를 이름으로 쓰지 않는다: SceneTree 시험이 먼저 컴파일될 때 오토로드 Game을 못 찾아 깨진다.

var t   ## hit_test 인스턴스


func run(test: Variant, tag: String) -> int:
	t = test
	var n := 0
	t.game.start_life("somi")
	t.main.start_play()
	await t.settle()
	Career.mark_tip(t.game.state)   # 일 탭 첫 안내 창은 2편 묶음이 따로 본다
	for what: Array in [["move", {}, "지도 탭"], ["jobs", {}, "일 탭"], ["jobs", {"all": true}, "전체 공고"]]:
		t.main.close_all()
		await t.settle()
		t.main.open(what[0], what[1])
		await t.settle()
		var page: Control = t.main.stack.back()
		if what[0] == "move":   # 사람이 하듯 장소가 가장 많은 지구를 펼쳐 목록을 길게 한다
			page.set("open_zone", _biggest_zone())
			page.call("refresh")
			await t.settle()
		n += await _check(page, "%s %s" % [tag, what[2]])
	t.main.close_all()
	await t.settle()
	return n


func _check(page: Control, tag: String) -> int:
	var sc: ScrollContainer = page.get("scroll")
	sc.scroll_vertical = 0
	await t.frames(2)
	var bar := sc.get_v_scroll_bar()
	t.ok(bar.max_value - bar.page > 200, "%s: 스크롤할 만큼 김 (%.0f)" % [tag, bar.max_value - bar.page])
	var b := _middle_button(sc)
	t.ok(b != null, tag + ": 목록 가운데 단추 있음")
	if b == null:
		return 0
	var hits := [0]
	var probe := func() -> void: hits[0] += 1
	b.pressed.connect(probe)
	# (1) 단추 위에서 위로 240px 끈다
	var p: Vector2 = b.get_global_rect().get_center()
	var top: Control = await t._hover(p)
	t.ok(top == b or b.is_ancestor_of(top), "%s: 끌기 시작 자리의 맨 위 칸이 단추 [%s]" % [tag, t._key(b)])
	_button(p, true)
	await t.frames(1)
	var y := p.y
	for i in 12:
		y -= 20.0
		_motion(Vector2(p.x, y), true)
		await t.frames(1)
	var moved := sc.scroll_vertical
	t.ok(moved >= 150, "%s: 단추 위에서 끌면 스크롤 (%d)" % [tag, moved])
	t.ok(not b.button_pressed and b.get_draw_mode() != BaseButton.DRAW_PRESSED, tag + ": 끄는 동안 눌린 모양이 풀림")
	_button(Vector2(p.x, y), false)
	await t.frames(3)
	t.ok(hits[0] == 0, "%s: 끌고 떼도 단추가 안 눌림 (%d번)" % [tag, hits[0]])
	t.ok(page == t.main.stack.back(), tag + ": 끌고 떼도 창이 안 열림")
	await t.frames(30)
	t.ok(sc.scroll_vertical >= moved, "%s: 관성으로 거꾸로 가지 않음 (%d → %d)" % [tag, moved, sc.scroll_vertical])
	# 같은 단추를 끌어서 짧게(기준 거리 안) 움직였다 떼면 눌린다
	sc.scroll_vertical = 0
	await t.frames(30)   # 남은 관성이 멈출 때까지
	sc.scroll_vertical = 0
	await t.frames(2)
	p = b.get_global_rect().get_center()
	var before := sc.scroll_vertical
	await t._hover(p)
	_button(p, true)
	await t.frames(1)
	var small := Motion.val("drag", "slop_px") * 0.5
	_motion(p + Vector2(0, -small), true)
	await t.frames(1)
	_button(p + Vector2(0, -small), false)
	await t.frames(3)
	t.ok(hits[0] == 1, "%s: 제자리(%.0fpx)에서 떼면 눌림 (%d번)" % [tag, small, hits[0]])
	t.ok(sc.scroll_vertical == before, "%s: 제자리 누름은 스크롤 안 함 (%d → %d)" % [tag, before, sc.scroll_vertical])
	if is_instance_valid(b) and b.pressed.is_connected(probe):
		b.pressed.disconnect(probe)
	await t.settle()
	while not t.main.stack.is_empty() and t.main.stack.back() != page:
		t.main.pop()
		await t.settle()
	return 2


func _biggest_zone() -> String:
	var count: Dictionary = {}
	for p: Dictionary in Db.places():
		count[str(p["zone"])] = int(count.get(str(p["zone"]), 0)) + 1
	var best := ""
	for z: String in count:
		if best == "" or int(count[z]) > int(count[best]):
			best = z
	return best


## 화면 가운데쯤(위아래 끌 여유가 있는) 보이는 단추 하나.
func _middle_button(sc: ScrollContainer) -> Button:
	var r := sc.get_global_rect()
	var best: Button = null
	var best_d := INF
	for b: Button in t._buttons(sc):
		if b.disabled or not b.is_visible_in_tree():
			continue
		var c := b.get_global_rect().get_center()
		if not r.has_point(c) or c.y > r.end.y - 60:
			continue
		var d := absf(c.y - (r.position.y + r.size.y * 0.55))
		if d < best_d:
			best_d = d
			best = b
	return best


func _button(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = p
	e.global_position = p
	t.root.push_input(e, true)


func _motion(p: Vector2, held: bool) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	t.root.push_input(e, true)
