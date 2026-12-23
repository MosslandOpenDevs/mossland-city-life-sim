class_name PeopleCards
## 6편 연락처 화면의 카드 두 가지(PeoplePage가 쓴다). Bond·BondCalc 결과만 그린다.
##   연락처 카드: 이름 · 관계 단계, 소개, 마지막으로 함께한 일, [안부 묻기](도장만 받은 사람일 때만).
##   코스 카드: 이름 · 갈래(식사·취미·여행), 시간 · 본인 부담 · 체력 · 행복, [혼자] [○○와](친구일 때). 못 가면 단추에 짧은 이유.


static func contact(s: GameState, p: Dictionary) -> Control:
	var pid := str(p["id"])
	var st := Bond.stage(s, pid)
	var c := UiKit.card(20)
	c.name = "Contact_" + pid
	var v := UiKit.vbox(8)
	var head := UiKit.hbox(12)
	var face := IconView.person(str(p["short"]), str(p.get("place", "")), 64)
	head.add_child(face)
	var nv := UiKit.vbox(2)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := UiKit.label("%s · %s" % [p["name"], Bond.stage_name(st)], UiKit.FS_NUM, UiKit.TEXT)
	nm.add_theme_font_override("font", UiKit.bold())
	nm.name = "Stage_" + pid
	nv.add_child(nm)
	nv.add_child(UiKit.label(str(p["about"]), UiKit.FS_SMALL, UiKit.SUB))
	head.add_child(nv)
	v.add_child(head)
	var e := Bond.entry(s, pid)
	if e.has("promise"):
		v.add_child(UiKit.row(Bond.stage_name("promise"), Fmt.when(int(e["promise"]))))
	if e.has("last"):
		v.add_child(UiKit.label(Bond.fill(Bond.ui("last"), "", str(e.get("last_course", "")), int(e["last"])), UiKit.FS_SMALL, UiKit.SUB))
	elif st != "regular":
		v.add_child(UiKit.label(Bond.ui("never"), UiKit.FS_SMALL, UiKit.SUB))
	if st == "regular":
		var b := UiKit.button(Bond.ui("ask"), "soft", UiKit.BTN_H)
		b.name = "BondAsk_" + pid
		b.pressed.connect(func() -> void: App.me.act({"t": "bond", "op": "ask", "who": pid}))
		v.add_child(b)
	c.add_child(v)
	return c


static func course(s: GameState, cd: Dictionary) -> Control:
	var cid := str(cd["id"])
	var c := UiKit.card(20)
	c.name = "Course_" + cid
	var v := UiKit.vbox(8)
	var t := UiKit.label("%s · %s" % [cd["name"], cd["kind"]], UiKit.FS_NUM, UiKit.TEXT)
	t.add_theme_font_override("font", UiKit.bold())
	v.add_child(t)
	var tm := Bond.terms(s, cid)   # 해변은 첫 완료 뒤 다회권 요금·행복
	var cost := int(tm["cost"])
	v.add_child(UiKit.label("%s · %s%s · 체력 %s · 행복 +%d" % [Fmt.dur(int(cd["minutes"])), Fmt.won(cost) if cost > 0 else "무료", " (다회권)" if bool(tm["again"]) else "",
		"0" if int(cd["hp"]) == 0 else "%+d" % int(cd["hp"]), int(tm["happy"])], UiKit.FS_SMALL, UiKit.SUB))
	if bool(cd.get("meal", false)):
		v.add_child(UiKit.label("한 끼 포함 · 포만 +%d" % int(cd.get("full", 0)), UiKit.FS_SMALL, UiKit.SUB))
	var btns: Array = [_go_btn(s, cid, "")]
	var hints: Array = []
	var mates := Bond.partners(cid)
	for pid: String in mates:
		if Bond.is_friend(s, pid):
			btns.append(_go_btn(s, cid, pid))
		elif Bond.stamped(s, pid):
			hints.append(Bond.fill(Bond.ui("with_ask"), pid))
		elif mates.size() == 1:   # 한 사람 코스만 어디서 도장을 받는지 알린다(사진 산책은 연락처 아래 안내로 충분)
			hints.append(Bond.fill(Bond.ui("with_need"), pid))
	var row: HBoxContainer = null
	for i in btns.size():   # 한 줄에 둘씩(사진 산책은 동행 다섯까지)
		if i % 2 == 0:
			row = UiKit.hbox(12)
			v.add_child(row)
		row.add_child(UiKit.expand(btns[i]))
	for h: String in hints:
		v.add_child(UiKit.label(h, UiKit.FS_SMALL, UiKit.SUB))
	c.add_child(v)
	return c


static func _go_btn(s: GameState, cid: String, with: String) -> Button:
	var spec := {"t": "bond", "op": "go", "course": cid, "with": with}
	var p := Actions.preview(s, spec)
	var txt := Bond.ui("solo") if with == "" else Bond.fill(Bond.ui("with"), with)
	var b := UiKit.button(txt, "soft" if with != "" else "plain", UiKit.BTN_H)
	b.name = ("BondWith_%s_%s" % [cid, with]) if with != "" else "BondSolo_" + cid
	b.disabled = not bool(p.get("ok", false))
	if b.disabled:
		b.text = "%s · %s" % [txt, p.get("short", "")]
	b.set_meta("text", b.text)
	b.pressed.connect(func() -> void: App.me.act(spec))
	return b


## 최근 휴일 몇 줄: '12일 09:00 · 시장 국밥 · 윤서와 · 행복 +4'.
static func recent(s: GameState, n: int) -> Array:
	var out: Array = []
	for i in range(s.bond_log.size() - 1, maxi(-1, s.bond_log.size() - 1 - n), -1):
		var e: Dictionary = s.bond_log[i]
		var who := Bond.ui("solo") if str(e["with"]) == "" else Bond.fill(Bond.ui("with"), str(e["with"]))
		out.append("%s · %s · %s · 행복 %+d" % [Fmt.when(int(e["t"])), Bond.course(str(e["course"])).get("name", ""), who, int(e["happy"])])
	return out
