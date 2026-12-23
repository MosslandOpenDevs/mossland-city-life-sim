class_name MePage
extends Page
## '나'(왼쪽 위 얼굴 글자 단추, SCREEN_PLAN 14): 이름·나이·남은 인생·장단점·거처, 목표 상세(이번 달 목표·장면 진행), 능력 8개·경력, 설정.
## 읽기만 하고 시간과 돈을 쓰지 않는다.


func _init() -> void:
	super("나")


func refresh() -> void:
	UiKit.clear(body)
	var s := Game.state
	var c := Db.character(s.char_id)
	var head := UiKit.hbox(18)
	var face := IconView.person(FirstMonth.short_name(s), "", 88)
	head.add_child(face)
	var nv := UiKit.vbox(2)
	nv.add_child(UiKit.label(s.name, UiKit.FS_TITLE, UiKit.TEXT, false))
	nv.add_child(UiKit.label("%d세 · %s" % [Life.age(s), Fmt.when(s.clock)], UiKit.FS_SMALL, UiKit.SUB, false))
	head.add_child(nv)
	body.add_child(head)
	body.add_child(UiKit.row("현금", Fmt.won(s.cash), UiKit.TEXT))   # 상단은 줄인 금액, 원 단위 원액은 여기(1~3편 테스트 2)
	var age := UiKit.row(Ending.ui("me_end_name"), Ending.end_line(s))   # 7편: 나이는 이름 밑 줄에 있어 여기선 끝 시각과 남은 시간만
	age.name = "MeAge"
	body.add_child(age)
	body.add_child(UiKit.row("장점", "%s — %s" % [c["pro"]["name"], c["pro"]["text"]]))
	body.add_child(UiKit.row("단점", "%s — %s" % [c["con"]["name"], c["con"]["text"]]))
	body.add_child(UiKit.row("거처", Life.home_name(s)))
	if Bond.open(s):   # 6편: 인연이 열리면 행복을 나·사람·관련 결과에 보인다(GAME_DESIGN 성장과 노출)
		body.add_child(UiKit.row(Bond.ui("happy"), "%d / %d" % [Fmt.stat(s.happy), int(s.happy_max)]))
		body.add_child(UiKit.row("인맥", "%d점 · 친구 %d명" % [Bond.network(s), Bond.contacts(s).filter(func(p: Dictionary) -> bool: return Bond.is_friend(s, str(p["id"]))).size()]))
	_goal(s)
	body.add_child(UiKit.rule())
	body.add_child(UiKit.label("설정", UiKit.FS_SMALL, UiKit.SUB))
	var mo := UiKit.wrap(UiKit.button(_motion_text(), "plain", UiKit.BTN_H))
	mo.name = "MeMotion"
	mo.pressed.connect(func() -> void:
		Motion.set_reduced(not Motion.user_reduced())
		mo.text = _motion_text())
	body.add_child(mo)
	var how := UiKit.button("플레이 방법", "plain", UiKit.BTN_H)
	how.name = "MeHowto"
	how.pressed.connect(func() -> void: App.me.open("howto"))
	body.add_child(how)
	var title := UiKit.button("처음 화면으로", "plain", UiKit.BTN_H)
	title.name = "MeTitle"
	title.pressed.connect(func() -> void: App.me.show_base(TitleScreen.new()))
	body.add_child(title)


static func _motion_text() -> String:
	return "연출 · " + ("꺼짐 (움직임 없이 결과만)" if Motion.user_reduced() else "켜짐")


## 목표 상세: 첫 방 한 줄과 진행, 오른 능력(1편은 오른 것만), 기록 수.
func _goal(s: GameState) -> void:
	body.add_child(UiKit.rule())
	body.add_child(UiKit.label("목표", UiKit.FS_SMALL, UiKit.SUB))
	body.add_child(UiKit.row(Goal.text(s), Goal.side(s)))
	body.add_child(UiKit.row("다음 정산", Fmt.when(s.next_settle)))
	var up: Array = []
	var base := float(Db.file("characters")["ability_note"]["base"])
	var c := Db.character(s.char_id)
	for ab: String in Db.file("characters")["abilities"]:
		var start := base + float(c.get("bonus", {}).get(ab, 0))
		if float(s.abilities.get(ab, 0.0)) > start + 1e-6:
			up.append("%s %s" % [JobNeed.ab(ab), JobNeed.num(float(s.abilities[ab]))])
	if not up.is_empty():
		body.add_child(UiKit.row("오른 능력", ", ".join(PackedStringArray(up))))


## 능력 8개와 경력(일 탭도 같은 줄을 쓴다).
static func ability_rows(to: VBoxContainer, s: GameState) -> void:
	for a: String in Db.file("characters")["abilities"]:
		to.add_child(UiKit.row(JobNeed.ab(a), JobNeed.num(float(s.abilities.get(a, 0.0)))))
	to.add_child(UiKit.label("경력", UiKit.FS_SMALL, UiKit.SUB))
	if s.careers.is_empty():
		to.add_child(UiKit.label("아직 없어.", UiKit.FS_BODY, UiKit.SUB))
	for k: String in s.careers:
		to.add_child(UiKit.row(k, Fmt.dur(int(s.careers[k]))))
