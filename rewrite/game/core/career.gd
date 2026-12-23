class_name Career
## 2편 첫 직장(정규직): 취업·승진·이직·퇴사 규칙. 화면과 떨어진 계산만 한다. 수치·문구는 data/careers.json(시험값).
## 8직군 16진로 x 3직책. 직책마다 근무 공고(reg_<진로>_<직책 번호>)를 만들어 알바와 같은 근무 계산(WorkCalc)을 쓴다.
## 지원 조건 = 대표 능력 + 직군 경력 시간. 충족하면 시험·무작위 없이 입사한다. 직책은 이직하면 새 직장의 첫 직책부터다.
## 재직 상태는 s.employment(비면 무직), 지난 일은 s.career_log, 처음 본 안내는 s.tips_seen에 둔다.

const PREFIX := "reg_"
static var _jobs: Dictionary = {}


static func data() -> Dictionary:
	return Db.file("careers")


static func text(key: String) -> String:
	return str(data()["text"][key])


static func fmt(key: String, vals: Dictionary) -> String:
	return FirstMonth.fmt(text(key), vals)


static func list() -> Array:
	return data()["list"]


## 신규 모집 중인 진로(대표 3곳, open). 지원·이직은 여기서만 한다. 다른 곳 재직자는 그대로 출근·승진·퇴사한다.
static func recruiting() -> Array:
	return list().filter(func(c: Dictionary) -> bool: return bool(c.get("open", false)))


static func find(id: String) -> Dictionary:
	for c: Dictionary in list():
		if str(c["id"]) == id:
			return c
	return {}


static func by_place(place: String) -> Dictionary:
	for c: Dictionary in list():
		if str(c["place"]) == place:
			return c
	return {}


static func tier(rank: int) -> Dictionary:
	return data()["tiers"][clampi(rank, 0, top_rank())]


static func top_rank() -> int:
	return (data()["tiers"] as Array).size() - 1


static func title(c: Dictionary, rank: int) -> String:
	return str(c["titles"][clampi(rank, 0, top_rank())])


static func job_id(cid: String, rank: int) -> String:
	return "%s%s_%d" % [PREFIX, cid, rank]


## "reg_hotel_1" -> 근무 공고 사전(알바 공고와 같은 모양). 정규직이 아니면 빈 사전.
static func job(id: String) -> Dictionary:
	if not id.begins_with(PREFIX):
		return {}
	if _jobs.has(id):
		return _jobs[id]
	var parts := id.substr(PREFIX.length()).rsplit("_", true, 1)
	if parts.size() != 2:
		return {}
	var c := find(parts[0])
	if c.is_empty():
		return {}
	var rank := int(parts[1])
	var t := tier(rank)
	var sh: Dictionary = data()["shift"]
	var j := {"id": id, "place": str(c["place"]), "title": title(c, rank), "start": str(sh["start"]), "hours": int(sh["hours"]),
		"pay": int(t["pay"]), "hp": int(t["hp"]), "tags": (c["tags"] as Array).duplicate(), "grow": str(c["ability"]), "career": str(c["group"]),
		"reg": true, "cid": str(c["id"]), "rank": rank, "src": "data/careers.json", "trial": true}
	_jobs[id] = j
	return j


# ---------- 재직 ----------

static func employed(s: GameState) -> bool:
	return not s.employment.is_empty()


static func current(s: GameState) -> Dictionary:
	return find(str(s.employment.get("career", ""))) if employed(s) else {}


static func rank(s: GameState) -> int:
	return int(s.employment.get("rank", 0))


static func current_title(s: GameState) -> String:
	return title(current(s), rank(s)) if employed(s) else ""


static func current_job_id(s: GameState) -> String:
	return job_id(str(s.employment["career"]), rank(s)) if employed(s) else ""


static func holds(s: GameState, id: String) -> bool:
	return employed(s) and id == current_job_id(s)


## 정규직 기능이 열렸나: 첫 집 계약이나 첫 정산 뒤(또는 이미 직장 기록이 있을 때).
static func open(s: GameState) -> bool:
	return not s.contract.is_empty() or s.last_settle > int(Db.rules()["start"]["clock_min"]) or employed(s) or not s.career_log.is_empty()


# ---------- 조건 ----------

static func hours_have(s: GameState, c: Dictionary) -> int:
	return int(s.careers.get(str(c["group"]), 0))


## 한 직책의 지원·승진 조건 판정. need_* 는 필요값, *_have는 지금값(분 단위 경력은 시간으로 바꿔 둔다).
static func check(s: GameState, c: Dictionary, rank_: int) -> Dictionary:
	var t := tier(rank_)
	var ab := str(c["ability"])
	var have_ab := float(s.abilities.get(ab, 0.0))
	var have_h := hours_have(s, c)
	var need_h := int(t["need_hours"]) * 60
	var ab_ok := have_ab + JobNeed.EPS >= float(t["need_ability"])
	var h_ok := have_h >= need_h
	var why: Array[String] = []
	if not ab_ok:
		why.append("%s %d 필요" % [JobNeed.ab(ab), int(t["need_ability"])])
	if not h_ok:
		why.append("%s 경력 %d시간" % [str(c["group"]), int(t["need_hours"])])
	return {"ok": ab_ok and h_ok, "ability": ab, "ab_need": float(t["need_ability"]), "ab_have": have_ab, "ab_ok": ab_ok,
		"group": str(c["group"]), "h_need": need_h, "h_have": have_h, "h_ok": h_ok, "short": " · ".join(PackedStringArray(why))}


## 조건 줄 두 개: "화술 30 이상 / 현재 22.5", "서비스 경력 60시간 이상 / 현재 6시간".
static func need_lines(s: GameState, c: Dictionary, rank_: int) -> Array[String]:
	var k := check(s, c, rank_)
	return ["%s %d 이상 / 현재 %s" % [JobNeed.ab(str(k["ability"])), int(k["ab_need"]), JobNeed.num(float(k["ab_have"]))],
		"%s 경력 %s 이상 / 현재 %s" % [k["group"], Fmt.dur(int(k["h_need"])), Fmt.dur(int(k["h_have"]))]]


## 부족한 것을 채우는 길 한 줄과 바로 할 행동. {"text", "act"(훈련 행동 id 또는 ""), "job"(알바 공고 id 또는 "")}
static func advice(s: GameState, c: Dictionary, rank_: int) -> Dictionary:
	var k := check(s, c, rank_)
	var out := {"text": "", "act": "", "job": ""}
	var parts: Array[String] = []
	if not bool(k["ab_ok"]):
		var act := str(JobNeed.TRAIN.get(str(k["ability"]), ""))
		var g := JobNeed.gain_of(s, str(k["ability"]))
		if act != "" and g > 0.0:
			var times := int(ceil((float(k["ab_need"]) - float(k["ab_have"])) / g - JobNeed.EPS))
			parts.append("%s %d회" % [str(Db.activity(act).get("label", act)), times])
			out["act"] = act
		else:
			parts.append("%s는 일하며 올려(공부·운동·취미로는 안 올라)" % str(k["ability"]))
	if not bool(k["h_ok"]):
		var gap := int(k["h_need"]) - int(k["h_have"])
		var per := _group_shift_minutes(c)
		parts.append("%s 알바·근무 %d회 더" % [str(c["group"]), int(ceil(float(gap) / float(per)))])
		out["job"] = _group_job(s, c)
	out["text"] = " · ".join(PackedStringArray(parts))
	return out


static func _group_shift_minutes(c: Dictionary) -> int:
	var best := 0
	for j: Dictionary in Db.jobs():
		if str(j["career"]) == str(c["group"]):
			best = maxi(best, int(j["hours"]) * 60)
	return maxi(best, int(data()["shift"]["hours"]) * 60)


## 이 직군에서 지금 할 수 있는 알바 공고(첫 번째). 없으면 빈 글.
static func _group_job(s: GameState, c: Dictionary) -> String:
	for j: Dictionary in Db.jobs():
		if str(j["career"]) == str(c["group"]) and JobNeed.met(s, j):
			return str(j["id"])
	return ""


# ---------- 상태 이력·표시 ----------

## 지금 직장에서 올릴 수 있는 다음 직책 판정. 재직 중이 아니거나 최고 직책이면 빈 사전.
static func next_check(s: GameState) -> Dictionary:
	if not employed(s) or rank(s) >= top_rank():
		return {}
	return check(s, current(s), rank(s) + 1)


static func can_promote(s: GameState) -> bool:
	return bool(next_check(s).get("ok", false))


## 지금 지원할 수 있는 진로 수(재직 중이 아니거나, 이직 후보).
static func apply_count(s: GameState) -> int:
	var n := 0
	for c: Dictionary in recruiting():
		if employed(s) and str(c["id"]) == str(s.employment["career"]):
			continue
		if bool(check(s, c, 0)["ok"]):
			n += 1
	return n


## 지금 일을 시작해도 되는 정규직 근무가 가능한가(표시용).
static func work_spec(s: GameState) -> Dictionary:
	return {"t": "work", "id": current_job_id(s)} if employed(s) else {}


## 최근 30일 정규직 실수령액(원). days를 주면 그 기간(0 이하면 전체).
static func income_recent(s: GameState, days: int = 30) -> int:
	var from := s.clock - days * Life.DAY if days > 0 else -1
	var places: Array = []
	for c: Dictionary in list():
		places.append(str(Db.place(str(c["place"])).get("name", "")) + " · ")
	var sum := 0
	for e: Dictionary in s.ledger:
		if str(e["kind"]) != "income" or int(e["t"]) < from:
			continue
		for p: String in places:
			if str(e["text"]).begins_with(p):
				sum += int(e["amount"])
				break
	return sum


## 한 줄 요약: "모스 호텔 · 호텔 프런트 직원 · 회당 20만 원".
static func summary(c: Dictionary, rank_: int) -> String:
	return "%s · %s · %s" % [str(Db.place(str(c["place"])).get("name", "")), title(c, rank_), fmt("pay_each", {"금액": Fmt.won(int(tier(rank_)["pay"]))})]


## 이직 비교 줄들: 새 직장과 지금 직장의 직책·보수·근무·통근.
static func compare_lines(s: GameState, c: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var sh: Dictionary = data()["shift"]
	var t0 := tier(0)
	var walk := Travel.minutes(s.location, str(c["place"]), s)
	out.append("새 직장: %s · 회당 %s · %s시 %s 근무 · 도보 %s" % [title(c, 0), Fmt.won(int(t0["pay"])), str(sh["start"]), Fmt.dur(int(sh["hours"]) * 60), Fmt.dur(walk)])
	if employed(s):
		var cur := current(s)
		var t1 := tier(rank(s))
		var w2 := Travel.minutes(s.location, str(cur["place"]), s)
		out.append("지금 직장: %s · 회당 %s · %s시 %s 근무 · 도보 %s" % [current_title(s), Fmt.won(int(t1["pay"])), str(sh["start"]), Fmt.dur(int(sh["hours"]) * 60), Fmt.dur(w2)])
		if int(t0["pay"]) < int(t1["pay"]):
			out.append("보수가 줄어. 직책은 새 직장의 첫 직책부터야. 능력과 경력은 그대로 남아.")
	return out


# ---------- 읽음·점 ----------

static func tip_pending(s: GameState) -> bool:
	return open(s) and not s.tips_seen.has("career")


static func mark_tip(s: GameState) -> void:
	if not s.tips_seen.has("career"):
		s.tips_seen.append("career")
