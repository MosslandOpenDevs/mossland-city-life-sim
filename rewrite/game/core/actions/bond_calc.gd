class_name BondCalc
## 6편 인연과 휴일의 행동(GAME_DESIGN 2026-12-22 '6 인연과 휴일').
## spec: {"t":"bond","op":"ask","who":"yunseo"}            안부 묻기(시간·돈 0, 확인 없이 바로)
##       {"t":"bond","op":"go","course":"gukbap","with":""}  코스 출발(혼자면 with 빈 글). 복귀 시각·총비용·상태 변화·중간 청구를 한 번 확인한다.
## 코스는 왕복 포함 총시간 뒤 지금 있는 곳으로 돌아온다. 출발 때 결제(각자 부담), 완료 때 효과를 한 번. 포만은 지난 시간만큼 줄고(국밥은 +50),
## 체력이 음수가 되면 막고 정확히 0이면 다녀와서 쓰러진다(A2). 취소하면 그대로. 게임 속 가상 돈이다.


static func preview(s: GameState, spec: Dictionary) -> Dictionary:
	match str(spec.get("op", "")):
		"ask":
			return _ask(s, str(spec.get("who", "")))
		"go":
			return _go(s, str(spec.get("course", "")), str(spec.get("with", "")))
	return PreviewBase.blocked("?", PreviewBase.PLACE, "알 수 없음", "알 수 없는 약속")


static func _ask(s: GameState, pid: String) -> Dictionary:
	var pr := Bond.person(pid)
	var p := PreviewBase.make(s, "%s %s" % [Bond.fill("{이름}에게", pid), Bond.ui("ask")], "", 0, 0, 0)
	p["kind"] = "bond"
	p["op"] = "ask"
	p["who"] = pid
	p["button"] = Bond.ui("ask")
	if pr.is_empty():
		PreviewBase.block(p, PreviewBase.PLACE, "없는 사람", "없는 사람이야.")
	elif Bond.is_friend(s, pid):
		PreviewBase.block(p, PreviewBase.PLACE, "이미 친구", "이미 안부를 물었어.")
	elif not Bond.stamped(s, pid):
		PreviewBase.block(p, PreviewBase.PLACE, "도장 필요", Bond.fill(Bond.ui("with_need"), pid))
	return PreviewBase.finish(s, p)


static func _go(s: GameState, cid: String, pid: String) -> Dictionary:
	var c := Bond.course(cid)
	if c.is_empty():
		return PreviewBase.blocked(cid, PreviewBase.PLACE, "없는 코스", "없는 코스야.")
	var who := Bond.ui("solo") if pid == "" else Bond.fill(Bond.ui("with"), pid)
	var mins := int(c["minutes"])
	var tm := Bond.terms(s, cid)   # 해변은 첫 완료 뒤 다회권 요금(GAME_DESIGN 6 [시험값])
	var p := PreviewBase.make(s, "%s · %s" % [c["name"], who], "", 0, 0, mins)
	p["kind"] = "outing"
	p["op"] = "go"
	p["course"] = cid
	p["with"] = pid
	p["cost"] = int(tm["cost"])
	p["again_fare"] = bool(tm["again"])
	var base_h := float(p["happy_raw"])   # 지나는 06시 감소를 뺀 값(완료 효과는 그 뒤)
	p["hp_raw"] = float(p["hp_raw"]) + float(c["hp"])
	p["full_raw"] = float(p["full_raw"]) + float(c.get("full", 0))
	p["happy_raw"] = base_h + float(tm["happy"])
	p["button"] = Bond.ui("go")
	if not Bond.open(s):
		PreviewBase.block(p, PreviewBase.PLACE, "아직 없음", Bond.ui("locked_hint"))
	if pid != "":
		if str(Bond.person(pid).get("course", "")) != cid:
			PreviewBase.block(p, PreviewBase.PLACE, "같이 못 감", "이 코스는 그 사람과 가는 코스가 아니야.")
		elif not Bond.is_friend(s, pid):
			PreviewBase.block(p, PreviewBase.PLACE, "안부 먼저", Bond.fill(Bond.ui("with_ask"), pid))
	PreviewBase.finish(s, p)
	var gain := Fmt.stat(float(p["happy1"])) - Fmt.stat(base_h)   # 상한 100을 반영한 실제 증가량
	p["course_gain"] = gain
	var end := int(p["end"])
	var fall := _fall(s, p)
	p["fall"] = fall
	var h_end := float(fall.get("happy", p["happy1"]))
	p["lines"].append(["돌아오는 시각", Fmt.when(end)])
	p["lines"].append(["총비용", (Fmt.won(int(p["cost"])) if int(p["cost"]) > 0 else "무료") + (" (다회권)" if bool(tm["again"]) else "")])
	if fall.is_empty():
		p["lines"].append(["체력", "%d → %d" % [Fmt.stat(float(p["hp0"])), Fmt.stat(float(p["hp1"]))]])
		p["lines"].append(["포만", "%d → %d" % [Fmt.stat(float(p["full0"])), Fmt.stat(float(p["full1"]))]])
	else:
		p["lines"].append(["깨는 때", "%s · %s" % [Fmt.when(int(fall["wake"])), Life.home_name(s)]])
		p["lines"].append(["체력", "%d → 0 → 깨면 %d" % [Fmt.stat(float(p["hp0"])), Fmt.stat(float(fall["hp"]))]])
		p["lines"].append(["포만", "%d → %d → 깨면 %d" % [Fmt.stat(float(p["full0"])), Fmt.stat(float(p["full1"])), Fmt.stat(float(fall["full"]))]])
	p["lines"].append(["코스 행복", "%+d%s" % [gain, " " + Bond.ui("max_note") if gain == 0 and float(p["happy1"]) >= s.happy_max else ""]])
	var drop := Fmt.stat(float(p["happy0"])) - Fmt.stat(base_h) + int(fall.get("drop", 0))
	if drop != 0:
		var ticks := int(p.get("happy_ticks", 0)) + int(fall.get("ticks", 0))
		p["lines"].append(["자연 감소", "%+d (06:00%s)" % [-drop, "" if ticks <= 1 else " %d번" % ticks]])
	if not fall.is_empty():
		p["lines"].append(["쓰러짐", "%+d" % int(fall["hit"])])
	p["lines"].append(["행복 순변화", "%d → %d (%+d)" % [Fmt.stat(float(p["happy0"])), Fmt.stat(h_end), Fmt.stat(h_end) - Fmt.stat(float(p["happy0"]))]])
	var upto := int(fall.get("wake", end))
	if s.next_settle > s.clock and s.next_settle <= upto:
		p["notes"].append(Bond.ui("settle_note").replace("{때}", Fmt.when(s.next_settle)).replace("{돈}", Fmt.won(int(Bank.next_due(s)["total"]))))
	if not fall.is_empty():
		p["notes"].append(Bond.ui("collapse_note").replace("{때}", Fmt.when(int(fall["wake"]))).replace("{거처}", Life.home_name(s)).replace("{체력}", str(Fmt.stat(float(fall["hp"])))).replace("{행복}", "%+d" % int(fall["hit"])).replace("{근무}", Fmt.hhmm(int(fall["work"]))))
	p["notes"].append(Bond.ui("back_note"))
	if pid != "":
		p["notes"].append(Bond.ui("split_note"))
		p["notes"].append(Bond.ui("again_note") if Bond.has_promise(s, pid) else Bond.ui("first_note"))
	elif not Bond.partners(cid).is_empty():
		p["notes"].append(Bond.ui("solo_note"))
	return p


## 다녀오면 체력이 정확히 0이 되는 경우의 예상(Life.collapse와 같은 식): 다음 날 06시 기상·체력·포만·06시 감소·쓰러짐 행복. 아니면 빈 사전.
static func _fall(s: GameState, p: Dictionary) -> Dictionary:
	if not (float(p["hp_raw"]) == 0.0 and float(p["hp0"]) > 0.0) or not bool(p["ok"]):
		return {}
	var c: Dictionary = Db.rules()["collapse"]
	var end := int(p["end"])
	var wake := (int(floor(end / float(Life.DAY))) + 1) * Life.DAY + int(c["wake_hour"]) * 60
	var decay := float(Db.rule("full_decay_per_hour")) * Traits.mult(s, "full_decay_mult") * (wake - end) / 60.0
	var hd := Happy.over(int(p.get("happy_next", -1)), wake, float(p["happy1"]))
	var hit := float(c.get("happy", 0.0))
	var h := clampf(float(hd["h"]) + hit, 0.0, s.happy_max)
	return {"wake": wake, "hp": float(c["hp"]), "full": maxf(0.0, float(p["full1"]) - decay), "drop": Fmt.stat(float(p["happy1"])) - Fmt.stat(float(hd["h"])),
		"hit": Fmt.stat(h) - Fmt.stat(float(hd["h"])), "ticks": int(hd["n"]), "happy": h, "work": wake + int(c.get("no_work_hours", 0)) * 60}


## 안부 묻기 실행(시간이 들지 않는다).
static func execute(s: GameState, p: Dictionary) -> Dictionary:
	var pid := str(p["who"])
	var reply := Bond.ask(s, pid)
	return {"kind": "bond", "op": "ask", "who": pid, "reply": reply, "title": str(p["title"]), "lines": [reply], "rewards": []}
