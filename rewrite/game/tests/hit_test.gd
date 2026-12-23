extends SceneTree
## 메인 화면 단추 맞힘 시험: 단추 한가운데 좌표에 실제 마우스(움직임·누름·뗌)를 보내
## (1) 그 자리의 맨 위 칸이 그 단추인지(다른 칸이 덮지 않는지), (2) 꺼져 있지 않은지, (3) pressed가 오는지 본다.
## 화면 크기 두 가지(설계 720×1280, 휴대폰 375×812 → 보이는 영역 720×1559)와
## 여러 상태(첫날 숙소·집밥 뒤·잠 막힘·근무 뒤·시장·벤치·계약 집)에서 나·[?]·인물·띠·행동칸·하단 탭을 모두 누른다(메인 B, 2026-12-21 단순화).
## 행동칸은 누르면 바로 실행되므로 누른 뒤 상태를 되돌린다. 누를 곳은 첫날 10, 많아도 15.
## 꺼진(흐린) 칸은 반대로 본다: 눌러도 pressed가 없고 창이 안 열리며 상태가 안 바뀐다, 터치 크기는 그대로, 이유 글이 칸 안에 들어가고 대비가 4.5:1 이상이다.
## 실행: 고도 --headless --path game -s res://tests/hit_test.gd [-- --motion] [--only-life(7편 묶음만)]

const HitProgress = preload("res://tests/hit_progress.gd")
const HitCareer = preload("res://tests/hit_career.gd")
const HitScroll = preload("res://tests/hit_scroll.gd")
const HitMoney = preload("res://tests/hit_money.gd")
const HitFirstRoom = preload("res://tests/hit_first_room.gd")
const HitInvest = preload("res://tests/hit_invest.gd")
const HitShop = preload("res://tests/hit_shop.gd")
const HitBond = preload("res://tests/hit_bond.gd")
const HitLife = preload("res://tests/hit_life.gd")
const HitLife2 = preload("res://tests/hit_life2.gd")
const SIZES := [Vector2i(720, 1280), Vector2i(375, 812)]
const OPENS := {"NameBtn": "MePage", "BandBtn": "InfoPage",
	"Tab_map": "MovePage", "Tab_work": "JobsPage", "Tab_money": "MoneyPage", "Tab_people": "PeoplePage"}

var passed := 0
var failed := 0
var game: Node
var main: Control
var motion := false
var dimmed := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("실패: " + what)


func _run() -> void:
	game = root.get_node("Game")
	game.save_path = "user://test_hit.json"
	motion = OS.get_cmdline_user_args().has("--motion")
	Motion.set_enabled(motion)
	print("연출: " + ("켬" if motion else "끔"))
	var pressed_total := 0
	for sz: Vector2i in SIZES:
		root.size = sz
		main = load("res://ui/main.tscn").instantiate()
		root.add_child(main)
		await frames(2)
		var tag := "%dx%d" % [sz.x, sz.y]
		if OS.get_cmdline_user_args().has("--only-life"):   # 7편 묶음만 빨리(개발용)
			pressed_total += await HitLife.new().run(self, tag)
			pressed_total += await HitLife2.new().run(self, tag)
			dimmed = 4
			main.queue_free()
			await frames(2)
			continue
		game.start_life("somi")
		main.start_play()
		await settle()
		pressed_total += await _check_all(tag + " 시작", 12)
		game.run({"t": "act", "id": "home_rice"})
		await settle()
		pressed_total += await _check_all(tag + " 집밥 뒤")
		game.state.hp = 20.0
		game.state.last_wake = game.state.clock - 60   # 잠 칸이 '내일 HH:MM부터'로 흐려짐, 쉬기는 열림
		game.touch()
		await settle()
		pressed_total += await _check_all(tag + " 잠 막힘")
		game.state.hp = 100.0
		game.state.last_wake = -1000000
		var r: Dictionary = game.run({"t": "work", "id": "cafe"})
		ok(r.get("kind", "") != "" and game.state.location == "cafe", tag + " 카페 근무 실행")
		await settle()
		pressed_total += await _check_all(tag + " 근무 뒤")
		game.state.cash = 0
		game.run({"t": "move", "to": "market"})
		await settle()
		pressed_total += await _check_all(tag + " 시장 돈 없음")
		game.state.home = "bench"
		game.state.lodging_until = game.state.clock
		game.run({"t": "move", "to": "park"})
		await settle()
		pressed_total += await _check_all(tag + " 벤치")
		var s: GameState = game.state
		s.cash = 2000000
		s.home = "house:h01"
		s.contract = {"house": "h01", "type": "monthly", "start": s.clock, "deposit": 1800000, "rent_period": 300000}
		s.first_room = s.clock
		s.regulars = {"cafe": s.clock}
		s.last_settle = s.clock
		s.location = "house:h01"
		game.touch()
		await settle()
		pressed_total += await _check_all(tag + " 계약 집(탭 5·칸 5)")
		pressed_total += await HitProgress.new().run(self, tag)
		pressed_total += await HitCareer.new().run(self, tag)
		pressed_total += await HitScroll.new().run(self, tag)
		pressed_total += await HitMoney.new().run(self, tag)
		pressed_total += await HitFirstRoom.new().run(self, tag)
		pressed_total += await HitInvest.new().run(self, tag)
		pressed_total += await HitShop.new().run(self, tag)
		pressed_total += await HitBond.new().run(self, tag)
		pressed_total += await HitLife.new().run(self, tag)
		pressed_total += await HitLife2.new().run(self, tag)
		main.queue_free()
		await frames(2)
	ok(dimmed >= 4, "흐린 칸을 충분히 눌러 봄 (%d개)" % dimmed)
	print("단추 맞힘 시험: 누른 단추 %d개(흐린 칸 %d개) · 통과 %d / 실패 %d" % [pressed_total, dimmed, passed, failed])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_hit.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_hit_album.json"))
	quit(1 if failed > 0 else 0)


## 메인 화면의 보이는 단추를 하나씩 눌러 본다. 누를 때마다 열린 장은 닫고 상태를 되돌린 뒤 다음 단추로 간다.
## exact > 0이면 누를 곳 수가 정확히 그 값이어야 한다(첫날 12, 잠긴 탭 2 포함). 언제나 15 이하.
func _check_all(tag: String, exact: int = 0) -> int:
	_check_layout(tag)
	var labels: Array = []
	for b: BaseButton in _buttons(main.base):
		if b.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			labels.append(_key(b))
	if exact > 0:
		ok(labels.size() == exact, "%s: 누를 곳 %d (%d) %s" % [tag, exact, labels.size(), str(labels)])
	ok(labels.size() <= 15, "%s: 누를 곳 15 이하 (%d)" % [tag, labels.size()])
	for want: String in ["Tab_now", "Tab_map", "Tab_work", "NameBtn", "HelpBtn", "BandBtn", "Cell_0"]:
		ok(labels.has(want), "%s: %s 있음" % [tag, want])
	var n := 0
	for key: String in labels:
		var b := _find(key)
		if b == null:
			ok(false, "%s: [%s] 다시 찾지 못함" % [tag, key])
			continue
		var dim := b.disabled
		if dim:
			dimmed += 1
			_check_dim(tag, key, b)
		var pos := b.get_global_rect().get_center()
		ok(root.get_visible_rect().has_point(pos), "%s: [%s] 화면 안 %s" % [tag, key, pos])
		ok(b.get_global_rect().size.y >= 84.0 and b.get_global_rect().size.x >= 84.0, "%s: [%s] 터치 크기 84 이상(375 기준 44) (%s)" % [tag, key, b.get_global_rect().size])
		var snap := JSON.stringify(game.state.to_dict())
		var hits := [0]
		var probe := func() -> void: hits[0] += 1
		b.pressed.connect(probe)
		var top := await _click(pos)
		if is_instance_valid(b) and b.pressed.is_connected(probe):
			b.pressed.disconnect(probe)
		var cover := "" if top == null else str(top.get_path())
		ok(top == b or (top != null and b.is_ancestor_of(top)), "%s: [%s] 맨 위 칸이 단추 (덮은 칸: %s)" % [tag, key, cover])
		if dim:
			ok(hits[0] == 0, "%s: 흐린 [%s]는 눌러도 pressed 없음 (%d번)" % [tag, key, hits[0]])
			if key.begins_with("Tab_"):
				var want: String = str(Db.file("main_ui")["lock"]["hint"][key.substr(4)])
				var hint: Node = main.fx.get_node_or_null("LockHint")
				ok(hint != null and _all_text(hint).contains(want), "%s: 잠긴 [%s]를 누르면 안내 '%s'" % [tag, key, want])
				ok(b.get_node_or_null("LockMark") != null, "%s: 잠긴 [%s]에 자물쇠" % [tag, key])
				if hint != null:
					var hr := (hint as Control).get_global_rect()
					ok(hr.end.y <= b.get_global_rect().position.y + 0.5 and hr.position.x >= 0.0 and hr.end.x <= main.fx.size.x, "%s: 잠긴 [%s] 안내는 탭 띠 위, 화면 안 (%s)" % [tag, key, str(hr)])
				if hint != null:
					hint.free()
			ok(main.stack.is_empty() and JSON.stringify(game.state.to_dict()) == snap, "%s: 흐린 [%s]를 눌러도 창·상태 그대로" % [tag, key])
		else:
			ok(hits[0] == 1, "%s: [%s] 실제 누름으로 pressed %d번" % [tag, key, hits[0]])
			if OPENS.has(key):
				var got: String = "" if main.stack.is_empty() else str(main.stack.back().get_script().get_global_name())
				ok(got == OPENS[key], "%s: [%s] 누르면 %s (%s)" % [tag, key, OPENS[key], got])
			if key == "TalkBtn":
				ok(main.stack.is_empty() and main.base.find_child("HelperBubble", true, false).visible, "%s: 인물을 누르면 새 화면 없이 무대 말풍선" % tag)
			if key == "HelpBtn":
				ok(main.base.find_child("HelperBubble", true, false).visible, "%s: [?] 누르면 해설 말풍선" % tag)
		n += 1
		await settle()
		main.close_all()
		var bub := main.base.find_child("HelperBubble", true, false) as Control
		if bub != null:
			bub.visible = false
		game.state = GameState.from_dict(JSON.parse_string(snap))   # 행동칸은 바로 실행되니 되돌린다
		game.touch()
		await settle()
	return n


func _all_text(n: Node) -> String:
	var out: String = (n as Label).text if n is Label else ""
	for c: Node in n.get_children():
		out += _all_text(c)
	return out


func _scroll_of(n: Node) -> ScrollContainer:
	var p := n.get_parent()
	while p != null:
		if p is ScrollContainer:
			return p
		p = p.get_parent()
	return null


## 메인 B 배치(SCREEN_PLAN 12): 위에서 아래로 상단 · 무대 · 띠 · 목표 · 행동칸 · 탭, 겹치지 않고 탭은 화면 맨 아래.
## 휴대폰(보이는 영역 720×1559)에서는 무대가 거의 정사각, 행동칸은 3열.
func _check_layout(tag: String) -> void:
	var ps: Control = main.base
	var parts: Array = []
	for nm: String in ["Top", "Stage", "BandBtn", "Goal", "Actions", "NavBand"]:
		var c := ps.find_child(nm, true, false) as Control
		ok(c != null, "%s: %s 있음" % [tag, nm])
		if c == null:
			return
		parts.append(c.get_global_rect())
	for i in range(1, parts.size()):
		ok((parts[i] as Rect2).position.y >= (parts[i - 1] as Rect2).end.y - 0.5, "%s: 배치 순서 %d (%.0f ≥ %.0f)" % [tag, i, (parts[i] as Rect2).position.y, (parts[i - 1] as Rect2).end.y])
	var nav: Rect2 = parts[5]
	ok(root.get_visible_rect().size.y - nav.end.y < 1.0, "%s: 탭이 화면 맨 아래" % tag)
	var stage: Rect2 = parts[1]
	if root.get_visible_rect().size.y > 1500.0:   # 그림은 1:1 정사각, 휴대폰에서는 화면 폭 가득(남는 높이는 무대가 장면 색으로 잇는다, 2026-12-21 UI 간격 검토)
		var sq: Rect2 = ps.find_child("Stage", true, false).call("square")   # 형 이름(StageBox)을 쓰면 시험 스크립트가 자동 로드보다 먼저 컴파일된다
		ok(absf(sq.size.y - sq.size.x) < 1.0 and sq.size.x >= stage.size.x - 1.0, "%s: 휴대폰에서 무대 그림이 화면 폭 정사각 (%s)" % [tag, sq.size])
	var c0 := ps.find_child("Cell_0", true, false) as Control
	if c0 != null:
		ok(c0.get_global_rect().size.x < root.get_visible_rect().size.x / 2.0, "%s: 행동칸 3열" % tag)
	print("  [%s] 상단 %.0f · 무대 %s · 띠 %.0f · 목표 %.0f · 행동칸 %.0f · 탭 %.0f" % [tag, (parts[0] as Rect2).size.y, stage.size, (parts[2] as Rect2).size.y, (parts[3] as Rect2).size.y, (parts[4] as Rect2).size.y, nav.size.y])


## 흐린 칸: 높이 88 이상, 이유 글(Sub)이 칸 안에 들어가고 한 줄 10자 이내, 글·이유 대비 4.5:1 이상. 집 단추처럼 이유 글이 따로 없는 칸은 단추 글 자체가 이유다.
func _check_dim(tag: String, key: String, b: BaseButton) -> void:
	var r := b.get_global_rect()
	ok(r.size.y >= 88.0, "%s: 흐린 [%s] 터치 높이 %.0f" % [tag, key, r.size.y])
	var bg := (b.get_theme_stylebox("disabled") as StyleBoxFlat).bg_color
	if bg.a < 0.1:
		bg = UiKit.CARD
	var fg := b.get_theme_color("font_disabled_color")
	ok(_contrast(fg, bg) >= 4.5, "%s: 흐린 [%s] 글 대비 %.1f" % [tag, key, _contrast(fg, bg)])
	var sub := b.get_node_or_null("Sub") as Label
	if sub == null:
		return
	var font: Font = sub.get_theme_font("font")
	var fs: int = sub.get_theme_font_size("font_size")
	var w := font.get_string_size(sub.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ok(sub.text.length() <= 10, "%s: 흐린 [%s] 이유 '%s' 10자 이내" % [tag, key, sub.text])
	ok(w <= r.size.x - 8.0, "%s: 흐린 [%s] 이유 글 폭 %.0f이 칸 폭 %.0f 안" % [tag, key, w, r.size.x])
	ok(r.encloses(sub.get_global_rect()), "%s: 흐린 [%s] 이유 칸이 단추 안" % [tag, key])
	ok(_contrast(sub.get_theme_color("font_color"), bg) >= 4.5, "%s: 흐린 [%s] 이유 대비 %.1f" % [tag, key, _contrast(sub.get_theme_color("font_color"), bg)])
	print("  흐린 [%s] 이유 '%s' 폭 %.0f / 칸 %.0f · 글자 %d" % [key, sub.text, w, r.size.x, fs])


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## 단추를 다시 찾을 열쇠: 이름이 있으면 이름, 없으면 글(단추는 refresh마다 새로 만들어질 수 있다).
func _key(b: BaseButton) -> String:
	return str(b.name) if not str(b.name).begins_with("@") else "글:" + str(b.get_meta("text", b.text))


func _find(key: String) -> BaseButton:
	for b: BaseButton in _buttons(main.base):
		if _key(b) == key:
			return b
	return null


func _buttons(n: Node) -> Array:
	var out: Array = []
	_collect(n, out)
	return out


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and not (c as Control).is_visible_in_tree():
			continue
		if c is BaseButton:
			out.append(c)
		_collect(c, out)


## 좌표로 누른다. 누르기 직전 그 자리의 맨 위 칸(마우스가 올라간 칸)을 돌려준다.
func _click(pos: Vector2) -> Control:
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	root.push_input(mv, true)
	await frames(1)
	var top := root.gui_get_hovered_control()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		e.position = pos
		e.global_position = pos
		root.push_input(e, true)
	await frames(2)
	return top


## 연출이 끝날 때까지 기다린다. 무대가 재생 중이면 눌러 건너뛴다(사람처럼).
func settle() -> void:
	for i in 180:
		if main.playing:
			await _click(root.get_visible_rect().get_center())
			continue
		if not Motion.busy():
			break
		await process_frame
	await frames(2)


## 무대 재생은 건드리지 않고 다른 연출만 기다린다(재생 시험용).
func settle_raw() -> void:
	for i in 180:
		if not Motion.busy() or main.playing:
			break
		await process_frame
	await frames(2)


## 그 자리의 맨 위 칸(누르지 않고 올려만 봄).
func _hover(pos: Vector2) -> Control:
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	root.push_input(mv, true)
	await frames(1)
	return root.gui_get_hovered_control()


func frames(n: int) -> void:
	for i in n:
		await process_frame
