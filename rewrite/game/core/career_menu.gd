class_name CareerMenu
## 정규직 일터의 현장 행동칸(1~2칸). 단추 모양은 PlaceMenu와 같다({"label","spec"} 또는 {"label","open"}).
## 정규직이 열리기 전(첫 집·첫 정산 전)에는 칸이 없다. 못 하는 칸은 PlaceMenu.with_state가 이유와 함께 흐리게 만든다.


## 정규직 일터에서: 재직 중이면 [근무하기][승진 신청], 아니면 [지원하기]/[이직하기]. 
static func cells(s: GameState) -> Array:
	var out: Array = []
	if not Career.open(s):
		return out
	var c := Career.by_place(s.location)
	if c.is_empty():
		return out
	if Career.employed(s) and str(s.employment["career"]) == str(c["id"]):
		out.append(PlaceMenu.with_state(s, {"label": "근무하기", "spec": Career.work_spec(s)}))
		if Career.rank(s) < Career.top_rank():
			out.append(PlaceMenu.with_state(s, {"label": Career.text("promote_btn"), "spec": {"t": "career", "op": "promote"}}))
	else:
		var label := Career.text("switch_btn") if Career.employed(s) else Career.text("apply_btn")
		out.append(PlaceMenu.with_state(s, {"label": label, "spec": {"t": "career", "op": "apply", "career": str(c["id"])}}))
	return out
