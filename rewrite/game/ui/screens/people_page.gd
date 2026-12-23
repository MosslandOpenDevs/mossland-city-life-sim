class_name PeoplePage
extends Page
## [사람] 탭 = 연락처(6편 새 화면 하나, ROADMAP 6편 '연락처에 식사·취미·여행 통합', GAME_DESIGN 2026-12-22 '6 인연과 휴일').
## 머리줄 아래 고정: 지금 현금·체력(코스 비용과 쓰러짐 위험을 고르기 전에 비교, GAME_DESIGN 6편 휴일 선택과 기록).
## 위에서부터: 행복 · 장면(BondScene) · 연락처(단골 도장을 받은 일터 사람: 단계·마지막 함께한 일·[안부 묻기]) ·
## 휴일 코스 넷(식사·취미·여행: [혼자] [○○와] → 확인 → 출발 → 이 화면에서 장면 반응) · 최근 휴일 ·
## 오늘 기록 · 지난 대사 · 소식(SCREEN_PLAN 14 기존 칸). 열면 새 소식을 읽은 것으로 한다.
## 계산은 Bond·BondCalc 결과만 그린다. 돈은 게임 속 가상 돈이다.

var scene: BondScene = null
var happy_label: Label = null
var replay: Dictionary = {}   ## 정산 창이 덮은 코스 결과: 정산을 닫고 돌아오면 한 번 더 보인다(6편 테스트 하4)


func _init() -> void:
	super("사람")
	use_tab("people")
	set_meta("covers_hud", true)   # 현금·체력을 이 화면이 보이므로 메인 상단의 튐 글을 띄우지 않는다(6편 테스트 하2)


func refresh() -> void:
	_mine(Game.state)
	rebuild_keep_scroll(_fill)
	if not replay.is_empty() and App.me != null and not App.me.stack.is_empty() and App.me.stack.back() == self:
		var r := replay
		replay = {}
		react(r)


## 머리줄 아래 고정 칸: 현금 · 체력(30 이하는 '!'와 경고색).
func _mine(s: GameState) -> void:
	UiKit.clear(top_bar)
	if s == null:
		return
	var low := int(Motion.val("stat_bar", "low"))
	var hp := Fmt.stat(s.hp)
	var h := UiKit.hbox(16)
	h.name = "BondMine"
	var cash := UiKit.label("현금 %s" % Fmt.won(s.cash), UiKit.FS_NUM, UiKit.MONEY, false)
	cash.name = "BondCash"
	cash.add_theme_font_override("font", UiKit.bold())
	cash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(cash)
	var hl := UiKit.label("체력 %d / %d%s" % [hp, int(s.hp_max), " !" if hp <= low else ""], UiKit.FS_NUM, UiKit.WARN if hp <= low else UiKit.TEXT, false)
	hl.name = "BondHp"
	hl.add_theme_font_override("font", UiKit.bold())
	h.add_child(hl)
	top_bar.add_child(h)


func _fill() -> void:
	var s := Game.state
	var seen0 := s.helper_seen.size()
	Bond.notice(s)   # 옛 저장의 기존 단골도 안부 길잡이(H29)
	var hr := UiKit.row(Bond.ui("happy"), "%d / %d" % [Fmt.stat(s.happy), int(s.happy_max)])
	hr.name = "BondHappy"
	happy_label = hr.get_child(1) as Label
	happy_label.add_theme_font_override("font", UiKit.bold())
	body.add_child(hr)
	var bar := StatBar.new()
	bar.custom_minimum_size.y = UiKit.BAR_H
	bar.ratio = s.happy / maxf(1.0, s.happy_max)
	body.add_child(bar)
	scene = BondScene.new()
	scene.name = "BondScene"
	scene.setup(s)
	body.add_child(scene)
	_contacts(s)
	body.add_child(UiKit.rule())
	body.add_child(UiKit.label(Bond.ui("courses"), UiKit.FS_SMALL, UiKit.SUB))
	body.add_child(UiKit.label(Bond.ui("courses_note"), UiKit.FS_SMALL, UiKit.SUB))
	for cd: Dictionary in Bond.courses():
		body.add_child(PeopleCards.course(s, cd))
	var rec := PeopleCards.recent(s, 5)
	if not rec.is_empty():
		body.add_child(UiKit.label(Bond.ui("recent"), UiKit.FS_SMALL, UiKit.SUB))
		for ln: String in rec:
			body.add_child(UiKit.label(ln, UiKit.FS_SMALL))
	body.add_child(UiKit.rule())
	_old_sections(s)
	if s.news_seen != s.records.size() or s.helper_seen.size() != seen0:
		s.news_seen = s.records.size()
		Game.touch()
		paint_tab()


func _contacts(s: GameState) -> void:
	body.add_child(UiKit.label(Bond.ui("contacts"), UiKit.FS_SMALL, UiKit.SUB))
	var shown := Bond.contacts(s)
	for p: Dictionary in shown:
		body.add_child(PeopleCards.contact(s, p))
	var hint := Bond.contacts_hint(s)   # 없으면 도장 안내, 일부면 남은 연락처 한 줄, 다 열리면 없음
	if hint != "":
		var hl := UiKit.label(hint, UiKit.FS_SMALL, UiKit.SUB)
		hl.name = "ContactsHint"
		body.add_child(hl)
	for pid: String in s.met:   # 무대에서 인사한 사람(사장님 등)은 한 줄로(연락처 카드에 있는 사람은 빼고)
		if pid.begins_with("first:") or Bond.stage(s, pid) != "":
			continue
		var p := Db.person(pid)
		body.add_child(UiKit.row(str(p.get("full_name", p.get("name", pid))), str(p.get("about", ""))))


## 기존 칸(SCREEN_PLAN 14): 오늘 기록 → 지난 대사 → 소식.
func _old_sections(s: GameState) -> void:
	body.add_child(UiKit.label("오늘 기록 · 마지막으로 한 일", UiKit.FS_SMALL, UiKit.SUB))
	for ln: String in last_lines(s):
		body.add_child(UiKit.label(ln, UiKit.FS_BODY))
	var talks := past_talks(s)
	if not talks.is_empty():
		body.add_child(UiKit.rule())
		body.add_child(UiKit.label("지난 대사", UiKit.FS_SMALL, UiKit.SUB))
		for t: String in talks:
			body.add_child(UiKit.label(t, UiKit.FS_BODY))
	body.add_child(UiKit.rule())
	body.add_child(UiKit.label("소식 (최근 것부터)", UiKit.FS_SMALL, UiKit.SUB))
	var n := 0
	for i in range(s.records.size() - 1, -1, -1):
		var r: Dictionary = s.records[i]
		var new_mark := "새 소식 · " if i >= s.news_seen else ""
		body.add_child(UiKit.label("%s%s\n%s" % [new_mark, Fmt.when(int(r["t"])), r["text"]], UiKit.FS_BODY))
		n += 1
		if n >= 40:
			break
	if s.records.is_empty():
		body.add_child(UiKit.label("아직 없어.", UiKit.FS_BODY, UiKit.SUB))


## 안부·코스 뒤(App.run_action이 부른다): 이 화면에 머문 채 장면이 반응한다.
func react(r: Dictionary) -> void:
	if r.is_empty():
		return
	if str(r.get("op", "")) == "ask":
		refresh()   # 안부는 확인창 없이 바로라 닫히며 다시 그려지는 일이 없다
	await get_tree().process_frame
	await get_tree().process_frame
	if scene == null or not is_instance_valid(scene):
		return
	scroll.scroll_vertical = 0   # 장면이 보이게 맨 위로
	if str(r.get("op", "")) == "ask":
		scene.juice_meet(str(r["who"]), str(r.get("reply", "")))
	elif str(r.get("kind", "")) == "outing":
		scene.play_go(Game.state, r, int(r.get("start", 0)), int(r.get("t", 0)))
		if happy_label != null and is_instance_valid(happy_label):
			Motion.pop(happy_label, 1.15)


## 마지막으로 한 일 전체(방금 한 일이면 카드의 '자세히'와 같은 줄).
static func last_lines(s: GameState) -> Array:
	var r := s.last_done if not s.last_done.is_empty() else s.last_result   # 변화 없는 쉬기는 덮지 않는다(6편 테스트 하7)
	if r.is_empty():
		return ["아직 없어."]
	var out: Array = ["%s · %s" % [Fmt.when(int(r.get("t", 0))), r.get("title", "")]]
	out.append_array(r.get("lines", []))
	return out


## 일터 사람의 단계 대사(읽은 것만, 장소·횟수 순).
static func past_talks(s: GameState) -> Array:
	var out: Array = []
	for k: String in s.memory_seen:
		var parts := k.split(":")
		if parts.size() != 2:
			continue
		var ln := FirstMonth.dialogue(s, parts[0], int(parts[1]))
		if ln != "":
			out.append("%s %s회 · %s" % [FirstMonth.place_name(parts[0]), parts[1], ln])
	return out
