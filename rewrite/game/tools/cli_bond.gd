extends RefCounted
## 글자 판 6편(인연과 휴일) 명령. 웹의 사람 탭(연락처)과 같은 core(Bond·BondCalc)를 쓴다. 돈은 게임 속 가상 돈이다.
##   연락처                         현금·체력·행복·인맥, 연락처 여덟 명(단계·마지막 함께한 일), 휴일 코스 넷과 갈 수 있는 사람
##   안부 <이름>                    단골 도장을 받은 일터 사람에게 안부(윤서·도현·봄·사장님·이안·두식·만복·라희, 시간·돈 0)
##   휴일 <코스> [혼자|이름]        코스 출발(국밥·독서·해변·산책). 이름이 있으면 그 친구와

const CMDS := ["연락처", "안부", "휴일"]


static func view(s: GameState) -> Array[String]:
	var out: Array[String] = ["[연락처] 사람 탭"]
	if not Bond.open(s):
		out.append("아직 잠김: " + str(Db.file("main_ui")["lock"]["hint"]["people"]))
		return out
	out.append("현금 %s · 체력 %d/%d" % [Fmt.won(s.cash), Fmt.stat(s.hp), int(s.hp_max)])
	out.append("%s %d/%d · 인맥 %d점" % [Bond.ui("happy"), Fmt.stat(s.happy), int(s.happy_max), Bond.network(s)])
	for p: Dictionary in Bond.people():
		var pid := str(p["id"])
		var st := Bond.stage(s, pid)
		if st == "":
			var pls: Array[String] = []
			for pl: String in Bond.places_of(str(p["id"])):
				pls.append(FirstMonth.place_name(pl))
			out.append("  %s · (%s 도장 전)" % [p["name"], " 또는 ".join(pls)])
			continue
		var e := Bond.entry(s, pid)
		var last := Bond.fill(Bond.ui("last"), "", str(e.get("last_course", "")), int(e["last"])) if e.has("last") else Bond.ui("never")
		out.append("  %s · %s · %s%s" % [p["name"], Bond.stage_name(st), last, " · `안부 %s`" % p["short"] if st == "regular" else ""])
	out.append(Bond.ui("courses"))
	for c: Dictionary in Bond.courses():
		var cid := str(c["id"])
		var mates: Array[String] = []
		for pid: String in Bond.partners(cid):
			if Bond.is_friend(s, pid):
				mates.append(str(Bond.person(pid)["short"]))
		var tm := Bond.terms(s, cid)
		var pv := Actions.preview(s, {"t": "bond", "op": "go", "course": cid, "with": ""})
		out.append("  %s [%s] %s · %s · 체력 %+d · 행복 +%d%s%s" % [c["name"], cid, Fmt.dur(int(c["minutes"])), (Fmt.won(int(tm["cost"])) if int(tm["cost"]) > 0 else "무료") + (" 다회권" if bool(tm["again"]) else ""),
			int(c["hp"]), int(tm["happy"]), " · 함께: %s" % ", ".join(mates) if not mates.is_empty() else "", "" if bool(pv["ok"]) else " · 못 함: " + str(pv["short"])])
	for ln: String in _recent(s):
		out.append("  " + ln)
	return out


static func _recent(s: GameState) -> Array:
	var out: Array = []
	for i in range(s.bond_log.size() - 1, maxi(-1, s.bond_log.size() - 4), -1):
		var e: Dictionary = s.bond_log[i]
		out.append("%s · %s · %s · 행복 %+d" % [Fmt.when(int(e["t"])), Bond.course(str(e["course"])).get("name", ""), "혼자" if str(e["with"]) == "" else Bond.person(str(e["with"]))["short"], int(e["happy"])])
	return out


static func who(word: String) -> String:
	for p: Dictionary in Bond.people():
		if [str(p["id"]), str(p["name"]), str(p["short"])].has(word):
			return str(p["id"])
	return ""


static func course_of(word: String) -> String:
	for c: Dictionary in Bond.courses():
		if str(c["id"]) == word or str(c["name"]) == word or str(c["name"]).contains(word):
			return str(c["id"])
	return ""


## 명령 → spec. 실패하면 {"err"}. 보기면 {"view": true}.
static func resolve(cmd: String, args: PackedStringArray) -> Dictionary:
	match cmd:
		"연락처":
			return {"view": true}
		"안부":
			if args.is_empty() or who(args[0]) == "":
				return {"err": "`안부 <윤서|도현|봄|사장님|이안|두식|만복|라희>`."}
			return {"spec": {"t": "bond", "op": "ask", "who": who(args[0])}}
		"휴일":
			if args.is_empty() or course_of(args[0]) == "":
				return {"err": "`휴일 <국밥|독서|해변|산책> [혼자|이름]`."}
			var with := ""
			if args.size() >= 2 and args[1] != "혼자":
				with = who(args[1])
				if with == "":
					return {"err": "`%s`는 연락처에 없어." % args[1]}
			return {"spec": {"t": "bond", "op": "go", "course": course_of(args[0]), "with": with}}
	return {"err": "`연락처`, `안부 <이름>`, `휴일 <코스> [혼자|이름]`."}
