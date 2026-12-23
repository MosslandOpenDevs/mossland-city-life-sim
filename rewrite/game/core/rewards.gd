class_name Rewards
## 보상 장면 네 개(GAME_DESIGN 단순화 B3): 첫 일자리·첫 급여·다시 찾는 직원(한 일터 3회)·단골(5회).
## 각 장면은 인생당 처음 한 번. 결과 res["rewards"]에 담고 화면(무대)이 반응한다. 일터별 대사는 FirstMonth가 계속 맡는다.


static func data() -> Dictionary:
	return FirstMonth.data()["rewards"]


static func _once(s: GameState, id: String) -> bool:
	if s.scenes_seen.has(id):
		return false
	s.scenes_seen = s.scenes_seen + [id]
	return true


static func badge(place: String) -> String:
	var b: Dictionary = FirstMonth.data()["badge"]
	return str(b.get(place, b["_"]))


## 근무 미리보기 직전(첫 근무 시작) 표시는 결과와 함께 낸다. 여기서는 할 일이 없다.
static func before_work(_s: GameState, _p: Dictionary) -> void:
	pass


## 알바 근무 한 건 뒤(FirstMonth.after_work 다음).
static func after_work(s: GameState, job: Dictionary, res: Dictionary) -> void:
	var place := str(job["place"])
	var nm := FirstMonth.place_name(place)
	var out: Array = res["rewards"]
	if _once(s, "first_job"):
		out.append({"id": "first_job", "place": place, "text": FirstMonth.fmt(str(data()["first_job"]["line"]), {"장소": nm, "물건": badge(place)})})
	if bool(res.get("first_pay", false)) and _once(s, "first_pay"):
		out.append({"id": "first_pay", "amount": int(res["income"]), "text": FirstMonth.fmt(str(data()["first_pay"]["line"]), {"급여": Fmt.won(int(res["income"]))})})
	var n := int(res.get("place_count", 0))
	if n == 1:
		Helper.note(s, "H7")
	if n == 4:
		Helper.note(s, "H18")
	var mem: Dictionary = res.get("memory", {})
	if n == 3 and _once(s, "revisit"):
		out.append({"id": "revisit", "place": place, "text": str(mem.get("line", ""))})
	if n == FirstMonth.need() and _once(s, "regular"):
		out.append({"id": "regular", "place": place, "text": FirstMonth.fmt(str(data()["regular"]["line"]), {"장소": nm})})
	if n == FirstMonth.need():
		Bond.notice(s)   # 6편: 세 사람 일터의 도장이면 안부 길잡이 H29
