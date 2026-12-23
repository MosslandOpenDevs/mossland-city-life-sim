class_name Bond
## 6편 인연과 휴일(GAME_DESIGN 2026-12-22 첫 절 '6 인연과 휴일', DECISIONS 2026-12-22 '6 인연과 휴일').
## 새 규칙 하나(ROADMAP 6편): 함께 보낸 시간과 지출이 관계와 행복을 바꾼다.
##   한 일터 5회(단골)로 사람 탭이 열린다. 열리면 혼자 코스 넷을 모두 쓸 수 있고, 취미와 행복이 보인다(GAME_DESIGN 성장과 노출).
##   아홉 일터의 담당자 여덟 명(백두식은 두 곳 중 한 곳)은 각자 일터 단골 도장 → [안부 묻기](시간·돈 0, 한 번만) → 친구.
##   친구와 그 사람 코스(윤서 국밥·도현 독서·봄 해변·나머지 다섯은 사진 산책)를 처음 다녀오면 '함께한 약속' 날짜와 인맥 실적.
##   해변은 이번 인생 첫 완료 뒤 다회권 요금(코스의 again). 휴일 기록의 행복은 출발 전부터 복귀(또는 쓰러져 깬 직후)까지의 실제 순변화.
##   혼자는 같은 생활 효과, 관계는 그대로. 다시 가면 생활 효과만. 같은 지출을 반복해 관계를 올릴 수 없다. 연락 공백으로 관계가 떨어지지 않는다.
## 화면과 떨어진 계산만 한다. 수치·대사는 data/bonds.json(시험값). 돈은 게임 속 가상 돈이다.
##   s.bonds = {사람 id: {"friend": 분, "promise": 분, "promise_course": id, "times": n, "last": 분, "last_course": id}}
##   s.bond_log = [{"t", "course", "with", "cost", "minutes", "happy"}]  (휴일 기록, 혼자 포함)
##   s.course_done = {코스 id: 완료 횟수}  (혼자·동행 공통)


static func data() -> Dictionary:
	return Db.file("bonds")


static func ui(key: String) -> String:
	return str(data()["ui"][key])


static func people() -> Array:
	return data()["people"]


static func courses() -> Array:
	return data()["courses"]


static func person(id: String) -> Dictionary:
	for p: Dictionary in people():
		if str(p["id"]) == id:
			return p
	return {}


static func course(id: String) -> Dictionary:
	for c: Dictionary in courses():
		if str(c["id"]) == id:
			return c
	return {}


## 사람 탭·취미·행복이 열렸나(첫 단골 때 열리고 유지된다).
static func open(s: GameState) -> bool:
	return not s.regulars.is_empty()


## 그 사람의 일터(여러 곳이면 그중 한 곳)에서 단골 도장을 받았나.
static func stamped(s: GameState, pid: String) -> bool:
	for pl: String in places_of(pid):
		if s.regulars.has(pl):
			return true
	return false


static func places_of(pid: String) -> Array:
	var p := person(pid)
	return p.get("places", [p.get("place", "")]) as Array


## 그 코스를 같이 갈 수 있는 사람들(목록 순서).
static func partners(cid: String) -> Array:
	var out: Array = []
	for p: Dictionary in people():
		if str(p.get("course", "")) == cid:
			out.append(str(p["id"]))
	return out


## 이번 인생에서 그 코스를 마친 횟수(혼자·동행 공통). 옛 저장은 휴일 기록에서 센다.
static func done_count(s: GameState, cid: String) -> int:
	var n := int(s.course_done.get(cid, 0))
	if n == 0:
		for e: Dictionary in s.bond_log:
			if str(e.get("course", "")) == cid:
				n += 1
	return n


## 이번에 적용할 코스 값 {cost, happy, again}: 재방문 요금이 있는 코스(해변)는 첫 완료 뒤 again 값.
static func terms(s: GameState, cid: String) -> Dictionary:
	var c := course(cid)
	var ag: Dictionary = c.get("again", {})
	if not ag.is_empty() and done_count(s, cid) > 0:
		return {"cost": int(ag["cost"]), "happy": float(ag["happy"]), "again": true}
	return {"cost": int(c.get("cost", 0)), "happy": float(c.get("happy", 0)), "again": false}


static func entry(s: GameState, pid: String) -> Dictionary:
	return s.bonds.get(pid, {})


static func is_friend(s: GameState, pid: String) -> bool:
	return entry(s, pid).has("friend")


static func has_promise(s: GameState, pid: String) -> bool:
	return entry(s, pid).has("promise")


## 관계 단계 id: "" (연락처에 없음) · regular · friend · promise.
static func stage(s: GameState, pid: String) -> String:
	if has_promise(s, pid):
		return "promise"
	if is_friend(s, pid):
		return "friend"
	if stamped(s, pid):
		return "regular"
	return ""


static func stage_name(st: String) -> String:
	return str(data()["stages"].get(st, ""))


## 연락처에 보일 사람 중 도장을 받은 사람(목록 순서).
static func contacts(s: GameState) -> Array:
	var out: Array = []
	for p: Dictionary in people():
		if stage(s, str(p["id"])) != "":
			out.append(p)
	return out


## 문구의 {이름}·{이름과}·{코스}·{일터}·{때}를 바꾼다.
static func fill(t: String, pid: String = "", cid: String = "", at: int = -1) -> String:
	var out := t
	if pid != "":
		var nm := str(person(pid).get("short", pid))
		out = out.replace("{이름과}", Fmt.josa(nm, "과/와")).replace("{이름}", nm)
		out = out.replace("{일터}", FirstMonth.place_name(str(person(pid).get("place", ""))))
	if cid != "":
		out = out.replace("{코스}", str(course(cid).get("name", cid)))
	if at >= 0:
		out = out.replace("{때}", Fmt.when(at))
	return out


## 그 코스를 같이 갈 수 있는 친구 중 첫 사람(글자 판·시뮬용). 없으면 빈 글.
static func partner(s: GameState, cid: String) -> String:
	for pid: String in partners(cid):
		if is_friend(s, pid):
			return pid
	return ""


## 연락처 아래 안내: 아무도 없으면 도장 안내, 일부만 열렸으면 남은 연락처 한 줄, 다 열리면 빈 글(GAME_DESIGN 6편 휴일 선택과 기록).
static func contacts_hint(s: GameState) -> String:
	var n := contacts(s).size()
	if n == 0:
		return ui("locked_hint")
	return ui("more_hint") if n < people().size() else ""


## 인맥 실적(GAME_DESIGN 기록 기준): 첫 후속 대화(친구) 10점, 그 뒤 약속까지 15점 더, 100점 상한.
static func network(s: GameState) -> int:
	var r: Dictionary = data()["rules"]
	var n := 0
	for pid: String in s.bonds:
		if is_friend(s, pid):
			n += int(r["network_friend"])
		if has_promise(s, pid):
			n += int(r["network_promise"])
	return mini(n, int(r["network_max"]))


## 처음 맺은 약속의 코스(H30 문장 고르기). 없으면 빈 글.
static func first_promise_course(s: GameState) -> String:
	var best := ""
	var bt := 0
	for pid: String in s.bonds:
		var e: Dictionary = s.bonds[pid]
		if e.has("promise") and (best == "" or int(e["promise"]) < bt):
			best = str(e.get("promise_course", ""))
			bt = int(e["promise"])
	return best


## 해설 문장 손질: H30은 국밥이 아니면 첫 문장만(GAME_DESIGN 6).
static func helper_text(s: GameState, id: String, text: String) -> String:
	if id == "H30" and first_promise_course(s) != "gukbap" and text.contains(". "):
		return text.substr(0, text.find(". ") + 1)
	return text


## 안부를 물을 수 있는 사람이 처음 생기면 해설 H29(첫 친구 길잡이). 단골 등록 뒤·연락처를 열 때 부른다(옛 저장의 기존 단골도).
static func notice(s: GameState) -> void:
	for p: Dictionary in people():
		if stage(s, str(p["id"])) != "":
			Helper.note(s, "H29")
			return


# ---------- 바꾸기(BondCalc·Actions가 부른다) ----------

## 안부 묻기: 친구로 기록하고 첫 답장을 돌려준다.
static func ask(s: GameState, pid: String) -> String:
	var bs := s.bonds.duplicate()
	var e: Dictionary = (bs.get(pid, {}) as Dictionary).duplicate()
	e["friend"] = s.clock
	bs[pid] = e
	s.bonds = bs
	Life.record(s, fill(ui("ask_log"), pid))
	return str(person(pid)["reply"])


## 코스 하나를 마친 뒤(상태 변화는 이미 적용됨): 관계·기록·대사를 정한다. 결과 사전 res에 써 넣는다.
static func after_go(s: GameState, p: Dictionary, res: Dictionary) -> void:
	var cid := str(p["course"])
	var pid := str(p.get("with", ""))
	var c := course(cid)
	var first := false
	var line := str(c.get("done_solo", ""))
	var log_t := fill(ui("solo_log"), "", cid)
	if pid != "":
		var bs := s.bonds.duplicate()
		var e: Dictionary = (bs.get(pid, {}) as Dictionary).duplicate()
		first = not e.has("promise")
		if first:
			e["promise"] = s.clock
			e["promise_course"] = cid
		e["times"] = int(e.get("times", 0)) + 1
		e["last"] = s.clock
		e["last_course"] = cid
		bs[pid] = e
		s.bonds = bs
		var pr := person(pid)
		line = str(pr["done_with"] if first else pr.get("again_with", pr["done_with"]))
		log_t = fill(ui("promise_log" if first else "again_log"), pid, cid)
		if first:
			Helper.note(s, "H30")
	var cd := s.course_done.duplicate()
	cd[cid] = done_count(s, cid) + 1
	s.course_done = cd
	var lg := s.bond_log.duplicate()
	lg.append({"t": s.clock, "course": cid, "with": pid, "cost": int(p["cost"]), "minutes": int(p["end"]) - int(p["start"]), "happy": Fmt.stat(s.happy) - Fmt.stat(float(p["happy0"]))})
	var keep := int(data()["rules"]["log_keep"])
	if lg.size() > keep:
		lg = lg.slice(lg.size() - keep)
	s.bond_log = lg
	Life.record(s, log_t)
	res["course"] = cid
	res["with"] = pid
	res["first_promise"] = first
	res["line"] = line
	res["paid_meal"] = bool(c.get("meal", false))
	res["title"] = str(p["title"])
	(res["lines"] as Array).append(line)
	(res["lines"] as Array).append("행복 %d → %d · 체력 %d → %d" % [Fmt.stat(float(p["happy0"])), Fmt.stat(s.happy), Fmt.stat(float(p["hp0"])), Fmt.stat(s.hp)])
	(res["rewards"] as Array).append({"id": "bond", "text": line, "pop": "행복 %+d" % int(p.get("course_gain", 0)), "first": first, "with": pid, "course": cid})


## 다녀와 쓰러졌으면(Actions가 Life.collapse 뒤 부른다) 휴일 기록의 행복을 깬 직후까지의 실제 순변화로 고친다.
static func after_collapse(s: GameState, p: Dictionary) -> void:
	if s.bond_log.is_empty():
		return
	var lg := s.bond_log.duplicate()
	var e: Dictionary = (lg.back() as Dictionary).duplicate()
	e["happy"] = Fmt.stat(s.happy) - Fmt.stat(float(p["happy0"]))
	lg[lg.size() - 1] = e
	s.bond_log = lg


## 지난 휴일 합계 {"n", "with", "cost", "minutes"} (시뮬·정산 보고용).
static func totals(s: GameState) -> Dictionary:
	var out := {"n": 0, "with": 0, "cost": 0, "minutes": 0}
	for e: Dictionary in s.bond_log:
		out["n"] = int(out["n"]) + 1
		out["cost"] = int(out["cost"]) + int(e["cost"])
		out["minutes"] = int(out["minutes"]) + int(e["minutes"])
		if str(e["with"]) != "":
			out["with"] = int(out["with"]) + 1
	return out
