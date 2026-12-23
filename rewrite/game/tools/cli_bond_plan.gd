extends RefCounted
## 6편 자동 시뮬 전략 people: 일 고르기는 career(정규직 지원·승진) 그대로, 인연 결정만 더한다(결정적).
## 안부를 물을 수 있는 사람이 생기면 바로 묻는다. 이틀에 한 번(마지막 휴일과 달력날 2일 이상 차이) 08~20시에 체력 60·포만 35 이상이고
## 비용을 내도 현금이 다음 정산 예상 + 여유 10만 이상 남으면 코스 하나를 간다: 아직 약속이 없는 친구 코스 → 친구 코스 돌아가며 → 혼자 코스 돌아가며.
## 비교: 같은 캐릭터·같은 인생 시드로 career 전략(근무만)을 같은 날수 돌린 결과. 결과는 sim_people.md.

const KEEP := 100000   ## 생활비 여유(전략의 습관, 기획 수치 아님)
const EVERY := 2       ## 휴일 간격(달력날, 전략의 습관)
const HOURS := [8, 20] ## 출발 시각 범위(전략의 습관)


static func pick(s: GameState) -> Dictionary:
	if not Bond.open(s):
		return {}
	for p: Dictionary in Bond.people():
		if Bond.stage(s, str(p["id"])) == "regular":
			return {"t": "bond", "op": "ask", "who": str(p["id"])}
	var day := Fmt.day_of(s.clock)
	if not s.bond_log.is_empty() and day - Fmt.day_of(int((s.bond_log.back() as Dictionary)["t"])) < EVERY:
		return {}
	var hour := posmod(s.clock, 1440) / 60
	if hour < int(HOURS[0]) or hour >= int(HOURS[1]) or s.hp < 60.0 or s.full < 35.0:
		return {}
	var due := int(Bank.next_due(s)["total"])
	for sp: Dictionary in _options(s):
		var p := Actions.preview(s, sp)
		if bool(p["ok"]) and s.cash - int(p["cost"]) - due >= KEEP:
			return sp
	return {}


static func _options(s: GameState) -> Array:
	var fresh: Array = []
	var mates: Array = []
	var solo: Array = []
	for c: Dictionary in Bond.courses():
		var cid := str(c["id"])
		for w: String in Bond.partners(cid):   # 사진 산책은 동행 다섯 중 친구 모두
			if Bond.is_friend(s, w):
				(fresh if not Bond.has_promise(s, w) else mates).append({"t": "bond", "op": "go", "course": cid, "with": w})
		solo.append({"t": "bond", "op": "go", "course": cid, "with": ""})
	var n := s.bond_log.size()
	var out: Array = fresh.duplicate()
	for arr: Array in [mates, solo]:
		for i in arr.size():
			out.append(arr[(n + i) % arr.size()])
	return out


## 끝 상태 요약.
static func snap(s: GameState, r: Dictionary) -> Dictionary:
	var tot := Bond.totals(s)
	var friends := 0
	var promises := 0
	var first := -1
	var names: Array = []
	for p: Dictionary in Bond.people():
		var pid := str(p["id"])
		var st := Bond.stage(s, pid)
		if st != "":
			names.append("%s %s" % [p["short"], {"regular": "만남", "friend": "친구", "promise": "약속"}[st]])
		if Bond.is_friend(s, pid):
			friends += 1
		if Bond.has_promise(s, pid):
			promises += 1
			var pt := int(Bond.entry(s, pid)["promise"])
			first = pt if first < 0 else mini(first, pt)
	var beach := 0
	var beach_cost := 0
	for e: Dictionary in s.bond_log:
		if str(e["course"]) == "beach":
			beach += 1
			beach_cost += int(e["cost"])
	var mins := maxi(1, int(r.get("happy_min_sum", 1)))
	return {"open": r.get("regular_day", "-"), "friends": friends, "promises": promises, "first": first, "n": int(tot["n"]), "with": int(tot["with"]),
		"cost": int(tot["cost"]), "minutes": int(tot["minutes"]), "happy": Fmt.stat(s.happy), "avg": float(r.get("happy_acc", 0.0)) / mins,
		"full": 100.0 * float(r.get("happy_full", 0)) / mins, "bonus": int(r.get("sleep_bonus", 0)), "beach": beach, "beach_cost": beach_cost,
		"low": float(r.get("happy_low", s.happy)), "net_worth": Bank.net_worth(s), "stages": ", ".join(PackedStringArray(names)) if not names.is_empty() else "-", "network": Bond.network(s)}


static func table(days: int, results: Array, base: Array) -> Array[String]:
	var out: Array[String] = ["# 6편 시뮬: people 전략 · %d일 (시험값, 같은 core 규칙, 게임 속 가상 돈)" % days, ""]
	out.append("규칙(6편 QA 후속 + 00cd5ed 조정): 사람 탭 개방 뒤 매일 06시 행복 61~79 −1, 80 이상 −2(60 아래로는 안 내림) · 행복 80 이상으로 숙소·집에서 자면 기상 체력 +3 · 해변 첫 6만 원·+15, 재방문 3만 원·+10 · 국밥 +5 · 아홉 일터 담당자 여덟 명(나머지 다섯은 사진 산책 동행).")
	out.append("전략: career(정규직 지원·승진)로 일하고, 안부를 물을 사람이 생기면 바로 묻는다. %d일에 한 번 %d~%d시에 체력 60·포만 35 이상이고 비용 뒤 현금이 다음 정산 예상 + %s 이상이면 코스 하나(약속 전 친구 코스 → 친구 코스 → 혼자 코스, 돌아가며)." % [EVERY, int(HOURS[0]), int(HOURS[1]), Fmt.won(KEEP)])
	out.append("비교 '근무만': 같은 캐릭터·같은 인생 시드로 career 전략만 %d일. 평균 행복·100 유지는 행동마다 걸린 시간으로 가중한 값." % days)
	out.append("")
	out.append("| 캐릭터 | 사람 탭 | 연락처 | 친구 | 약속 | 첫 약속 | 인맥 | 휴일(함께/혼자) | 해변(돈) | 쓴 돈 | 끝 행복 | 평균 행복 | 100 유지 | 최저 | 수면 +3 | 근무만 평균 | 근무만 100 유지 | 순자산 | 근무만 순자산 | 차이 | 근무(정규직) | 근무만 근무(정규직) | 막힘 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var sums := {"cost": 0, "minutes": 0, "avg": 0.0, "bavg": 0.0, "diff": 0, "promises": 0, "full": 0.0, "beach": 0, "beach_cost": 0, "lonely": 0, "bonus": 0, "friends": 0}
	for i in results.size():
		var r: Dictionary = results[i]
		var b: Dictionary = base[i] if i < base.size() else {}
		var e: Dictionary = r.get("bond_end", {})
		var be: Dictionary = b.get("bond_end", {})
		var nw := int(e.get("net_worth", 0))
		var bnw := int(be.get("net_worth", b.get("net_worth", 0)))
		for k: String in ["cost", "minutes", "promises", "beach", "beach_cost", "bonus", "friends"]:
			sums[k] = int(sums[k]) + int(e[k])
		sums["avg"] = float(sums["avg"]) + float(e["avg"])
		sums["full"] = float(sums["full"]) + float(e["full"])
		sums["bavg"] = float(sums["bavg"]) + float(be.get("avg", 0.0))
		sums["diff"] = int(sums["diff"]) + nw - bnw
		if int(e["friends"]) == 0:
			sums["lonely"] = int(sums["lonely"]) + 1
		out.append("| %s | %s | %s | %d | %d | %s | %d | %d회(%d/%d) | %d회(%s) | %s | %d | %.1f | %.0f%% | %.0f | %d회 | %.1f | %.0f%% | %s | %s | %s | %d회(%d) | %d회(%d) | %d |" % [r["name"], e["open"], e["stages"], int(e["friends"]), int(e["promises"]),
			"%d일" % Fmt.day_of(int(e["first"])) if int(e["first"]) >= 0 else "-", int(e["network"]), int(e["n"]), int(e["with"]), int(e["n"]) - int(e["with"]),
			int(e["beach"]), Fmt.won(int(e["beach_cost"])), Fmt.won(int(e["cost"])), int(e["happy"]), float(e["avg"]), float(e["full"]), float(e["low"]), int(e["bonus"]),
			float(be.get("avg", 0.0)), float(be.get("full", 0.0)), Fmt.won(nw), Fmt.won(bnw), Fmt.signed_won(nw - bnw), int(r["shifts"]), int((r.get("employment", {}) as Dictionary).get("shifts", 0)),
			int(b.get("shifts", 0)), int((b.get("employment", {}) as Dictionary).get("shifts", 0)), int(r["stuck"])])
	var n := maxi(1, results.size())
	out.append("")
	out.append("친구 합계 %d · 친구 없는 인원 %d · 약속 합계 %d · 휴일에 쓴 돈 합계 %s(해변 %d회 %s) · 쓴 시간 합계 %s · 평균 행복 %.1f (근무만 %.1f) · 100 유지 평균 %.0f%% · 수면 +3 %d회 · 순자산 차이 합계 %s" % [int(sums["friends"]), int(sums["lonely"]), int(sums["promises"]),
		Fmt.won(int(sums["cost"])), int(sums["beach"]), Fmt.won(int(sums["beach_cost"])), Fmt.dur(int(sums["minutes"])), float(sums["avg"]) / n, float(sums["bavg"]) / n, float(sums["full"]) / n, int(sums["bonus"]), Fmt.signed_won(int(sums["diff"]))])
	for r: Dictionary in results:
		if str(r.get("halt", "")) != "":
			out.append("- %s: %s" % [r["name"], r["halt"]])
	out.append("")
	out.append("읽는 법: 날짜는 일 차. 연락처는 도장을 받은 사람만(만남 = 일터에서 만난 사이, 친구 = 안부, 약속 = 함께한 약속). 인맥은 기록 기준(친구 10점, 약속 15점 더). 100 유지는 행복 100에 붙어 있던 시간 비율. 순자산 = 현금 + 집 정리 값 + 차 + 주식 + 가게. 순자산 차이는 휴일 비용보다 근무 경로(정규직 출근 횟수 등)가 달라진 영향이 크다.")
	return out
