class_name JobNeed
## 공고의 능력 지원 조건(jobs.json의 need). 안쪽 사전 하나가 한 가지 조건이고 목록은 '또는'이다. 비어 있으면 조건 없음.
## 판정은 표시 반올림 전 값으로 한다. 글(짧은 이유, 긴 안내)은 여기서 한 번만 만든다.

const EPS := 0.000001
## 능력을 올리는 행동(2026-12-21 사용자 확정, 성장 값은 activities.json).
const TRAIN := {"지력": "study", "체력": "exercise", "감성": "hobby", "화술": "hobby"}


static func alts(job: Dictionary) -> Array:
	return job.get("need", [])


static func has(job: Dictionary) -> bool:
	return not alts(job).is_empty()


static func _alt_met(ab: Dictionary, alt: Dictionary) -> bool:
	for a: String in alt:
		if float(ab.get(a, 0.0)) + EPS < float(alt[a]):
			return false
	return true


## 능력 값 사전(ab)으로 조건을 채웠는지.
static func met_with(ab: Dictionary, job: Dictionary) -> bool:
	if not has(job):
		return true
	for alt: Dictionary in alts(job):
		if _alt_met(ab, alt):
			return true
	return false


static func met(s: GameState, job: Dictionary) -> bool:
	return met_with(s.abilities, job)


## 한 가지 조건 글: "지력 15", 여러 능력이면 "지력 15 · 감성 13".
static func alt_text(alt: Dictionary) -> String:
	var parts: Array[String] = []
	for a: String in alt:
		parts.append("%s %d" % [ab(a), int(alt[a])])
	return " · ".join(parts)


## 조건 전체 글: "리더십 15 또는 화술 18".
static func need_text(job: Dictionary) -> String:
	var parts: Array[String] = []
	for alt: Dictionary in alts(job):
		parts.append(alt_text(alt))
	return " 또는 ".join(parts)


## 행동 한 번이 올리는 값(그 인생의 특성·집 배율까지 반영한 미리보기 값).
static func gain_of(s: GameState, ability: String) -> float:
	var id: String = TRAIN.get(ability, "")
	if id == "":
		return 0.0
	var p := ActivityCalc.preview(s, id)
	return float((p["grow"] as Dictionary).get(ability, 0.0))


## 아직 못 채운 조건 중 행동 횟수가 가장 적은 것. {"ability","need","have","times","act"}. 이미 채웠으면 빈 사전.
static func nearest(s: GameState, job: Dictionary) -> Dictionary:
	if met(s, job):
		return {}
	var best: Dictionary = {}
	for alt: Dictionary in alts(job):
		var worst: Dictionary = {}
		for a: String in alt:
			var have := float(s.abilities.get(a, 0.0))
			var gap := float(alt[a]) - have
			if gap <= EPS:
				continue
			var g := gain_of(s, a)
			var times := 9999 if g <= 0.0 else int(ceil(gap / g - EPS))
			var e := {"ability": a, "need": float(alt[a]), "have": have, "times": times, "act": TRAIN.get(a, "")}
			if worst.is_empty() or int(e["times"]) > int(worst["times"]):
				worst = e   # 한 조건 안에서는 가장 오래 걸리는 능력이 그 조건의 값
		if not worst.is_empty() and (best.is_empty() or int(worst["times"]) < int(best["times"])):
			best = worst
	return best


## 칸 안에 쓰는 10자 이내 이유. 조건이 하나면 "지력 15 필요", 또는이면 "리더십15·화술18".
static func short(job: Dictionary) -> String:
	var a := alts(job)
	if a.size() == 1 and (a[0] as Dictionary).size() == 1:
		return "%s 필요" % alt_text(a[0])
	var parts: Array[String] = []
	for alt: Dictionary in a:
		parts.append(alt_text(alt).replace(" ", ""))
	return "·".join(parts)


static func _act_word(id: String) -> String:
	return str(Db.activity(id).get("label", id)) if id != "" else ""


## 공고 목록 줄: "자료 입력 · 지력 15 이상 / 현재 14.5 · 공부 1회".
static func long_text(s: GameState, job: Dictionary) -> String:
	var n := nearest(s, job)
	if n.is_empty():
		return ""
	var head := "%s 이상" % need_text(job)
	var a := alts(job)
	var single := a.size() == 1 and (a[0] as Dictionary).size() == 1
	var tail := "현재 %s%s" % ["" if single else ab(str(n["ability"])) + " ", num(float(n["have"]))]   # 채우는 횟수는 계산해 주지 않는다(SCREEN_PLAN 1~3편 테스트 25)
	return "%s / %s" % [head, tail]


## 행동 전후 안내: "지력 14.5 → 15 · 자료 입력 가능". 이 행동이 올리는 능력으로 새로 열리는 공고를 모은다.
static func unlock_lines(s: GameState, grow: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var after: Dictionary = s.abilities.duplicate()
	for a: String in grow:
		after[a] = float(after.get(a, 0.0)) + float(grow[a])
	for j: Dictionary in Db.jobs():
		if met(s, j) or not met_with(after, j):
			continue
		var a: String = (grow.keys() as Array)[0]
		for k: String in grow:
			if _uses(j, k):
				a = k
		var line := "%s %s → %s · %s 가능" % [ab(a), num(float(s.abilities.get(a, 0.0))), num(float(after.get(a, 0.0))), str(j["title"]).split(" (")[0]]
		if not out.has(line):
			out.append(line)
	return out


static func _uses(job: Dictionary, ability: String) -> bool:
	for alt: Dictionary in alts(job):
		if alt.has(ability):
			return true
	return false


## 능력 이름 표시: 저장 키는 그대로 두고 화면 글만 바꾼다(능력 '체력' → '근력', DECISIONS 1~3편 테스트 8).
static func ab(a: String) -> String:
	return str(Db.file("characters").get("ability_names", {}).get(a, a))


static func num(v: float) -> String:
	var r := snappedf(v, 0.01)
	return str(int(r)) if is_equal_approx(r, round(r)) else ("%.2f" % r).rstrip("0")
