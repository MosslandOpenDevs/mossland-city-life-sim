## 글자 판 `정규직` 명령(2편 첫 직장): 내 직장, 승진 조건, 16개 진로의 지원 상태. 실행은 `지원 <진로>` `이직 <진로>` `승진` `퇴사` `출근`.
## 화면의 일 탭·정규직 공고와 같은 core(Career·CareerCalc)를 쓴다.

const HELP := "`정규직`(내 직장·공고 목록) · `정규직 <진로>`(상세) · `지원 <진로>` · `이직 <진로>` · `승진` · `퇴사` · `출근`(오늘 정규직 근무). `보기`를 앞에 붙이면 확인창 내용만 본다."


static func run(s: GameState, args: PackedStringArray) -> Array[String]:
	if not args.is_empty():
		return detail(s, " ".join(args))
	return view(s)


static func view(s: GameState) -> Array[String]:
	var out: Array[String] = []
	if not Career.open(s):
		out.append("[정규직] 첫 집을 계약하거나 첫 30일 정산을 마치면 열려.")
		return out
	if Career.employed(s):
		var c := Career.current(s)
		out.append("[내 직장] %s · %s" % [Career.current_title(s), Career.summary(c, Career.rank(s))])
		out.append("  최근 30일 정규직 수입: %s · 근무 %d회 (재직 중)" % [Fmt.won(Career.income_recent(s)), int(s.employment.get("shifts", 0))])
		var nk := Career.next_check(s)
		if nk.is_empty():
			out.append("  가장 높은 직책이야.")
		else:
			out.append("  다음 직책 %s: %s%s" % [Career.title(c, Career.rank(s) + 1), " / ".join(PackedStringArray(Career.need_lines(s, c, Career.rank(s) + 1))), " · 지금 `승진`" if bool(nk["ok"]) else ""])
	else:
		out.append("[내 직장] 아직 정규직이 아니야.")
	out.append("[정규직 공고] 대표 3곳 (입문 조건: 능력 30 · 직군 경력 60시간, 회당 20만 원)")
	for c: Dictionary in Career.recruiting():
		var k := Career.check(s, c, 0)
		var here := Career.employed(s) and str(s.employment["career"]) == str(c["id"])
		out.append("  [%s] %s · %s · %s" % [c["id"], c["group"], Career.title(c, 0), "지금 일하는 곳" if here else ("지원 가능" if bool(k["ok"]) else "못 함: " + str(k["short"]))])
	out.append(HELP)
	return out


static func detail(s: GameState, q: String) -> Array[String]:
	var c := find(q)
	if c.is_empty():
		return ["못 함: `%s` 진로를 찾지 못했어. `정규직`으로 목록을 봐." % q]
	var out: Array[String] = []
	out.append("[%s] %s → %s → %s · %s" % [c["id"], Career.title(c, 0), Career.title(c, 1), Career.title(c, 2), Db.place(str(c["place"])).get("name", "")])
	for r in 3:
		var t := Career.tier(r)
		out.append("  %s: 회당 %s · %s %d · %s 경력 %s" % [Career.title(c, r), Fmt.won(int(t["pay"])), JobNeed.ab(str(c["ability"])), int(t["need_ability"]), c["group"], Fmt.dur(int(t["need_hours"]) * 60)])
	for ln: String in Career.need_lines(s, c, 0):
		out.append("  내 입문 조건: " + ln)
	return out


## 진로 id·직책·일터 이름 일부로 진로를 찾는다. 하나로 좁혀질 때만 돌려준다.
static func find(q: String) -> Dictionary:
	var hits: Array = []
	for c: Dictionary in Career.list():
		if q == str(c["id"]) or q == str(c["place"]) or q == str(Db.place(str(c["place"])).get("name", "")):
			return c
		for t: String in c["titles"]:
			if t == q:
				return c
		if str(Db.place(str(c["place"])).get("name", "")).contains(q) or str(c["titles"][0]).contains(q):
			hits.append(c)
	return hits[0] if hits.size() == 1 else {}


## `지원` `이직` `승진` `퇴사` `출근`을 행동 spec으로 바꾼다. 실패하면 {"err"}.
static func resolve(s: GameState, cmd: String, args: PackedStringArray) -> Dictionary:
	match cmd:
		"승진":
			return {"spec": {"t": "career", "op": "promote"}}
		"퇴사":
			return {"spec": {"t": "career", "op": "quit"}}
		"출근":
			if not Career.employed(s):
				return {"err": "정규직이 아니야. `정규직`으로 공고를 봐."}
			return {"spec": Career.work_spec(s)}
	if args.is_empty():
		return {"err": "`%s <진로>`처럼 진로를 알려 줘. `정규직`으로 목록을 봐." % cmd}
	var c := find(" ".join(args))
	if c.is_empty():
		return {"err": "`%s` 진로를 하나로 찾지 못했어. `정규직`으로 id를 봐." % " ".join(args)}
	return {"spec": {"t": "career", "op": "apply", "career": str(c["id"])}}
