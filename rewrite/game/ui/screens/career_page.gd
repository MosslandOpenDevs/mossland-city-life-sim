class_name CareerPage
extends Page
## 정규직 공고(SCREEN_PLAN 15). 8직군 16진로를 같은 목록에서 본다. 지원 가능한 곳이 위에, 나머지는 조건이 가까운 순서.
## 행을 누르면 CareerDetailSheet(조건 비교·지원·이직). 읽기만 하고 시간·돈을 쓰지 않는다.


func _init() -> void:
	super(Career.text("find_title"))


func refresh() -> void:
	rebuild_keep_scroll(_fill)


func _fill() -> void:
	var s := Game.state
	var rows: Array = []
	for c: Dictionary in Career.recruiting():
		var k := Career.check(s, c, 0)
		var gap := (0.0 if bool(k["ab_ok"]) else float(k["ab_need"]) - float(k["ab_have"])) / 10.0 + (0.0 if bool(k["h_ok"]) else float(int(k["h_need"]) - int(k["h_have"])) / 600.0)
		rows.append({"c": c, "k": k, "gap": gap, "here": Career.employed(s) and str(s.employment["career"]) == str(c["id"])})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["here"]) != bool(b["here"]):
			return bool(a["here"])
		if bool(a["k"]["ok"]) != bool(b["k"]["ok"]):
			return bool(a["k"]["ok"])
		return float(a["gap"]) < float(b["gap"]))
	if Career.employed(s):
		body.add_child(UiKit.label("이직하면 새 직장의 첫 직책부터 시작해. 능력과 경력은 남아.", UiKit.FS_SMALL, UiKit.SUB))
	for r: Dictionary in rows:
		body.add_child(_row(r["c"], r["k"], bool(r["here"])))


func _row(c: Dictionary, k: Dictionary, here: bool) -> Button:
	var state := "지금 일하는 곳" if here else ("지원 가능" if bool(k["ok"]) else str(k["short"]))
	var t := "%s · %s → %s\n%s · %s\n%s" % [c["group"], Career.title(c, 0), Career.title(c, Career.top_rank()), Db.place(str(c["place"])).get("name", ""),
		Career.fmt("pay_each", {"금액": Fmt.won(int(Career.tier(0)["pay"]))}), state]
	var b := UiKit.wrap(UiKit.button(t, "plain", 150))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.name = "Career_" + str(c["id"])
	UiKit.with_icon(b, IconView.place(str(c["place"]), 56))
	var id := str(c["id"])
	b.pressed.connect(func() -> void: App.me.push(CareerDetailSheet.new(id)))
	return b
