class_name LifeCalc
## 7편 한 인생의 행동(GAME_DESIGN 2026-12-22 '7 한 인생', SCREEN_PLAN 26 [시험값]).
## spec: {"t":"life","op":"retire"}   은퇴 검토 → [이 인생 끝내기]. 조건 없이 지금 시각에서 끝낸다(0분 은퇴도 된다).
##       {"t":"life","op":"pass"}     마지막 24시간 안에서만: 끝 시각까지 일반 대기처럼 보낸다(포만·행복·청구·시계만, 잠·쉬기 보상 없음).
## 두 행동 모두 한 번 확인한다(은퇴는 은퇴 검토 창, 보내기는 확인창). 게임 속 가상 돈이다.


static func preview(s: GameState, spec: Dictionary) -> Dictionary:
	match str(spec.get("op", "")):
		"retire":
			return _retire(s)
		"pass":
			return _pass(s)
	return PreviewBase.blocked("?", PreviewBase.PLACE, "알 수 없음", "알 수 없는 행동")


## 은퇴 검토: 현재 순자산·미반영 비용·최종 예상액.
static func _retire(s: GameState) -> Dictionary:
	var p := PreviewBase.make(s, Ending.ui("retire_title"), "", 0, 0, 0)
	p["kind"] = "retire"
	p["op"] = "retire"
	p["button"] = Ending.ui("retire_go")
	var w := Ending.worth(s)
	p["worth"] = w
	(p["lines"] as Array).append([Ending.ui("worth_now"), Fmt.won(int(w["net_worth"]))])
	if int(w["extra"]) > 0:   # codex 3e57fcf: 0원이면 줄을 숨기고, 양수면 실제 추가 공제액만(이미 뺀 비용은 말하지 않는다)
		(p["lines"] as Array).append([Ending.ui("worth_extra"), "-" + Fmt.won(int(w["extra"]))])
	(p["lines"] as Array).append([Ending.ui("worth_final"), Fmt.won(int(w["final"]))])
	return PreviewBase.finish(s, p)


## 마지막 날까지 보내기: 남은 시간 동안 청구될 돈(끝 시각에 오는 30일 정산)을 한 줄로.
static func _pass(s: GameState) -> Dictionary:
	var left := Ending.left(s)
	var p := PreviewBase.make(s, Ending.ui("pass"), "", 0, left, 0)
	p["kind"] = "life_pass"
	p["op"] = "pass"
	p["button"] = Ending.ui("pass_go")
	var due := 0
	if s.next_settle > s.clock and s.next_settle <= s.clock + left:
		due = int(Bank.next_due(s)["total"])
	p["charge"] = due
	(p["lines"] as Array).append(["", Ending.ui("pass_line").replace("{남은}", Ending.left_text(left)).replace("{금액}", Fmt.won(due))])
	if not Ending.last_day(s):
		PreviewBase.block(p, PreviewBase.TIME, "마지막 날만", Ending.ui("pass_only"))
	return PreviewBase.finish(s, p)


## 은퇴 실행(보내기는 일반 행동 길을 탄다).
static func execute(s: GameState, p: Dictionary) -> Dictionary:
	var res := {"kind": "retire", "title": str(p["title"]), "lines": [], "rewards": [], "start": s.clock}
	Ending.finish(s, "retire", res)
	return res
