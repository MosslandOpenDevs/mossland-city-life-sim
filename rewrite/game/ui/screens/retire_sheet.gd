class_name RetireSheet
extends Sheet
## 7편 은퇴 검토(SCREEN_PLAN 26): 현재 순자산·미반영 비용·최종 예상액 → 여기서 끝나는 것 / 남는 것 → 해설 H31
## → [계속 살기] [이 인생 끝내기]. 뒤로 가기·바깥 누름은 [계속 살기]와 같다(아무것도 안 바뀜). 퇴사·폐업과 따로다.

const SPEC := {"t": "life", "op": "retire"}


func _init() -> void:
	super(false, 28)
	var s := Game.state
	Helper.note(s, "H31")
	var p := Actions.preview(s, SPEC)
	var v := UiKit.vbox(12)
	v.add_child(UiKit.label(Ending.ui("retire_title"), UiKit.FS_TITLE))
	for ln: Array in p.get("lines", []):
		var r := UiKit.row(str(ln[0]), str(ln[1]))
		v.add_child(r)
	for n: String in p.get("notes", []):
		v.add_child(UiKit.label(n, UiKit.FS_SMALL, UiKit.SUB))
	v.add_child(UiKit.label(Ending.ui("retire_text"), UiKit.FS_BODY))
	v.add_child(UiKit.row(Ending.ui("lose_title"), _lose(s), UiKit.SUB))
	var past := s.shop_past.size() + (1 if Shop.has(s) else 0)
	v.add_child(UiKit.row(Ending.ui("keep_title"), Ending.ui("keep_line").replace("{사진}", str(Album.scored_count(s) + 1)).replace("{가게}", str(past))))
	var h := UiKit.label("%s\n%s" % [Helper.who(), Helper.line("H31")], UiKit.FS_SMALL, UiKit.SUB)
	h.name = "RetireHelper"
	v.add_child(h)
	var row := UiKit.hbox(12)
	var stay := UiKit.expand(UiKit.button(Ending.ui("retire_stay"), "plain", UiKit.BTN_H)) as Button
	stay.name = "RetireStay"
	stay.pressed.connect(func() -> void: App.me.pop(self))
	row.add_child(stay)
	if bool(p.get("ok", false)):
		var go := UiKit.expand(UiKit.button(Ending.ui("retire_go"), "primary", UiKit.BTN_H)) as Button
		go.name = "RetireGo"
		go.pressed.connect(func() -> void:
			go.disabled = true
			App.me.run_action(SPEC, self))
		row.add_child(go)
	v.add_child(row)
	card.add_child(v)


## 사라질 자산·성장·관계 한 줄씩(있는 것만).
static func _lose(s: GameState) -> String:
	var out: Array[String] = ["현금 " + Fmt.won(s.cash)]
	if s.home.begins_with("house:"):
		out.append("집 " + Life.home_name(s))
	if Career.employed(s):
		out.append("직장 " + Career.current_title(s))
	if Shop.has(s):
		out.append("가게 " + str(Shop.mine(s)["name"]))
	var friends := Bond.contacts(s).filter(func(p: Dictionary) -> bool: return Bond.is_friend(s, str(p["id"]))).size()
	if friends > 0:
		out.append("친구 %d명" % friends)
	out.append("능력과 경력")
	return "\n".join(PackedStringArray(out))
