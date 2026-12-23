class_name CareerDetailSheet
extends Sheet
## 정규직 한 곳의 상세(SCREEN_PLAN 15): 직책 길, 조건 현재/필요, 이직 비교, [지원·이직]. 채우는 길·[부족한 경력 쌓기]는 뺐다(SCREEN_PLAN 1~3편 테스트 25).
## 지원은 확인창(ConfirmSheet)을 거쳐 실행한다. 이 창은 읽기만 한다.

var cid: String


func _init(p_cid: String) -> void:
	super(false, 28)
	cid = p_cid
	name = "CareerDetail"
	var s := Game.state
	var c := Career.find(cid)
	var v := UiKit.vbox(12)
	card.add_child(v)
	v.add_child(UiKit.label("%s → %s → %s" % [Career.title(c, 0), Career.title(c, 1), Career.title(c, 2)], UiKit.FS_TITLE, UiKit.TEXT))
	v.add_child(UiKit.row("일터", "%s · %s" % [Db.place(str(c["place"])).get("name", ""), Fmt.dur(Travel.minutes(s.location, str(c["place"]), s))]))
	var pays: Array[String] = []
	for r in 3:
		pays.append(Fmt.won(int(Career.tier(r)["pay"])))
	v.add_child(UiKit.row("보수", "회당 " + " → ".join(PackedStringArray(pays))))
	v.add_child(UiKit.label("입문 조건", UiKit.FS_SMALL, UiKit.SUB))
	for ln: String in Career.need_lines(s, c, 0):
		v.add_child(UiKit.label(ln, UiKit.FS_BODY))
	var nxt: Array[String] = []
	for r in range(1, 3):
		var t := Career.tier(r)
		nxt.append("%s %s %d · 경력 %s" % [Career.title(c, r), JobNeed.ab(str(c["ability"])), int(t["need_ability"]), Fmt.dur(int(t["need_hours"]) * 60)])
	v.add_child(UiKit.label("승진 조건 · " + " / ".join(PackedStringArray(nxt)), UiKit.FS_SMALL, UiKit.SUB))
	var switching := Career.employed(s)
	if switching:
		for ln: String in Career.compare_lines(s, c):
			v.add_child(UiKit.label(ln, UiKit.FS_SMALL, UiKit.SUB))
	var p := Actions.preview(s, {"t": "career", "op": "apply", "career": cid})
	var go := UiKit.wrap(UiKit.button(Career.text("switch_btn") if switching else Career.text("apply_btn"), "primary", UiKit.BTN_H))
	go.name = "CareerApply"
	go.disabled = not bool(p["ok"])
	if go.disabled:
		go.text += "\n" + str(p.get("short", ""))
	go.pressed.connect(func() -> void:
		App.me.pop(self)
		App.me.act({"t": "career", "op": "apply", "career": cid}))
	v.add_child(go)
	var close := UiKit.button("닫기", "plain", UiKit.BTN_H)
	close.name = "CareerClose"
	close.pressed.connect(func() -> void: App.me.pop(self))
	v.add_child(close)
