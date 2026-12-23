class_name CareerCard
## 일 탭 맨 위 '내 직장' 칸(2편 정규직). core(Career)의 결과만 그린다. 읽기와 확인창 열기만 하고 시간·돈을 쓰지 않는다.
## 재직 중: 직책·일터·보수·최근 30일 수입 + [출근][승진 신청][정규직 찾기(이직 비교)][퇴사]. 무직: 안내 + [정규직 찾기].


static func fill(to: VBoxContainer, s: GameState) -> void:
	if not Career.open(s):
		return
	to.add_child(UiKit.label("정규직", UiKit.FS_SMALL, UiKit.SUB))
	var card := UiKit.card()
	var v := UiKit.vbox(10)
	card.add_child(v)
	to.add_child(card)
	if Career.employed(s):
		_employed(v, s)
	else:
		v.add_child(UiKit.label(Career.text("none"), UiKit.FS_BODY))
		v.add_child(_find_button(s))
	to.add_child(UiKit.rule())


static func _employed(v: VBoxContainer, s: GameState) -> void:
	var c := Career.current(s)
	var rk := Career.rank(s)
	var t := Career.tier(rk)
	v.add_child(UiKit.label(Career.current_title(s), UiKit.FS_TITLE, UiKit.TEXT))
	v.add_child(UiKit.row("일터", str(Db.place(str(c["place"])).get("name", ""))))
	v.add_child(UiKit.row("보수", Career.fmt("pay_each", {"금액": Fmt.won(int(t["pay"]))})))
	v.add_child(UiKit.row("최근 30일", Fmt.won(Career.income_recent(s))))
	var sh: Dictionary = Career.data()["shift"]
	v.add_child(UiKit.row("근무", "매일 %s부터 %s" % [str(sh["start"]), Fmt.dur(int(sh["hours"]) * 60)]))
	var work := UiKit.wrap(UiKit.button(Career.fmt("work_btn", {"직책": Career.current_title(s)}), "soft", UiKit.BTN_H))   # 출근은 일반색(금색은 보상에만, SCREEN_PLAN 12)
	work.name = "CareerWork"
	var wp := Actions.preview(s, Career.work_spec(s))
	work.disabled = not bool(wp.get("ok", false))
	if work.disabled:
		work.text += "\n" + str(wp.get("short", ""))
	work.pressed.connect(func() -> void: App.me.act(Career.work_spec(s)))
	v.add_child(work)
	if rk < Career.top_rank():
		v.add_child(UiKit.rule())
		v.add_child(UiKit.label("다음 직책 · %s" % Career.title(c, rk + 1), UiKit.FS_SMALL, UiKit.SUB))
		for ln: String in Career.need_lines(s, c, rk + 1):
			v.add_child(UiKit.label(ln, UiKit.FS_BODY))
		var pr := Actions.preview(s, {"t": "career", "op": "promote"})
		var pb := UiKit.wrap(UiKit.button(Career.text("promote_btn") if bool(pr["ok"]) else "%s\n%s" % [Career.text("promote_btn"), str(pr.get("short", ""))], "primary" if bool(pr["ok"]) else "plain", UiKit.BTN_H))
		pb.name = "CareerPromote"
		pb.disabled = not bool(pr["ok"])
		pb.pressed.connect(func() -> void: App.me.act({"t": "career", "op": "promote"}))
		v.add_child(pb)
	else:
		v.add_child(UiKit.label("가장 높은 직책이야.", UiKit.FS_SMALL, UiKit.SUB))
	v.add_child(_find_button(s))
	var q := UiKit.button(Career.text("quit_btn"), "plain", UiKit.BTN_H)
	q.name = "CareerQuit"
	q.pressed.connect(func() -> void: App.me.confirm({"t": "career", "op": "quit"}))
	v.add_child(q)


static func _find_button(s: GameState) -> Button:
	var n := Career.apply_count(s)
	var t := Career.text("find") if not Career.employed(s) else "이직 비교 · " + Career.text("find")
	if n > 0:
		t += " · 지원 가능 %d곳" % n
	var b := UiKit.wrap(UiKit.button(t, "soft", UiKit.BTN_H))
	b.name = "CareerFind"
	b.pressed.connect(func() -> void: App.me.open("careers"))
	return b


## 일 탭 맨 아래: 직장 기록(입사·승진·이직·퇴사). 없으면 아무것도 보이지 않는다.
static func log_rows(to: VBoxContainer, s: GameState) -> void:
	if s.career_log.is_empty():
		return
	to.add_child(UiKit.rule())
	to.add_child(UiKit.label(Career.text("log_title"), UiKit.FS_SMALL, UiKit.SUB))
	for i in range(s.career_log.size() - 1, -1, -1):
		var e: Dictionary = s.career_log[i]
		to.add_child(UiKit.label("%s · %s" % [Fmt.when(int(e["t"])), str(e["text"])], UiKit.FS_BODY))
