class_name ProgressPlan
## 진행 화면에 보일 내용을 만든다. 계산은 하지 않고, 실행 전 미리보기(p)·실행 전 값(before)·실행 결과(r)·실행 뒤 상태(s)를
## 그대로 옮겨 담는다. 화면은 시작 값과 끝 값 사이를 시간 비율로 나눠(보간) 보여 주기만 한다. 규칙은 바꾸지 않는다.

const NONE := ["contract", "career", "money", "shop", "retire", ""]   # 시간이 안 드는 즉시 행동(계약·지원·은행·차)은 재생 없이 바로 반응


static func data() -> Dictionary:
	return Db.file("progress_talk")


## 실행 전 값(시각·돈·상태).
static func snapshot(s: GameState) -> Dictionary:
	return {"clock": s.clock, "cash": s.cash, "hp": s.hp, "full": s.full, "happy": s.happy, "location": s.location}


## 진행 화면을 보일 행동인가(계약은 바로 끝난다).
static func shows(r: Dictionary) -> bool:
	return not r.is_empty() and not NONE.has(str(r.get("kind", "")))


## 계획 사전. 화면은 이것만 읽는다.
##   kind, title, place(머리 그림 장소), start, end, segs[{a, b, label}], stats{hp/full/happy: [시작, 끝, 최대]},
##   cash[시작, 끝], earn(근무로 들어온 돈, 근무 구간에서만 쌓임), talk[{who, call, place, text}], moments[글], hours
static func make(p: Dictionary, before: Dictionary, r: Dictionary, s: GameState) -> Dictionary:
	var kind := str(r.get("kind", p.get("kind", "")))
	var start := int(before["clock"])
	var end := s.clock
	var fell: Dictionary = r.get("collapse", {})
	if not fell.is_empty():
		end = int(fell["from"])   # 쓰러짐: 재생은 근무가 끝난 시각에서 멈춘다(다음 날 기상까지 돌지 않음)
	var travel := int(p.get("travel", 0))
	var wait := int(p.get("wait", 0))
	var busy := maxi(0, end - start - travel - wait)
	var ph: Dictionary = data()["phase"]
	var main_label := str(ph.get("work" if kind == "work" else ("wait_act" if kind == "wait" else kind), ph.get("rest", "")))
	var segs: Array = []
	var t := start
	if travel > 0 and kind != "move":
		segs.append({"a": t, "b": t + travel, "label": str(ph["travel"])})
		t += travel
	if wait > 0:
		segs.append({"a": t, "b": t + wait, "label": str(ph["wait"])})
		t += wait
	segs.append({"a": t, "b": end, "label": main_label})
	var place := str(Db.job(str(r["job"])).get("place", s.location)) if r.has("job") else s.location
	var plan := {
		"kind": kind, "title": str(p.get("title", r.get("title", ""))), "place": place, "act": str(p.get("act", "")), "travel": travel, "from": str(before.get("location", "")),
		"start": start, "end": end, "hours": float(end - start) / 60.0, "busy_hours": float(busy) / 60.0, "segs": segs,
		"stats": {
			"hp": [float(before["hp"]), s.hp, s.hp_max],
			"full": [float(before["full"]), s.full, s.full_max],
			"happy": [float(before["happy"]), s.happy, s.happy_max],
		},
		"cash": [int(before["cash"]), s.cash],
		"earn": int(r.get("income", 0)),
		"talk": talk(s, r) if kind == "work" else [],
		"moments": moments(r),
		"collapse": not fell.is_empty(),
	}
	return plan


## 근무 중 한마디 두 줄. 그 일터 근무 횟수(n)에 따라 차례로 돌아간다(같은 근무는 늘 같은 줄).
static func talk(s: GameState, r: Dictionary) -> Array:
	var place := str(Db.job(str(r.get("job", ""))).get("place", ""))
	var lines: Array = data()["work"].get(place, [])
	var c := FirstMonth.cfg(place)
	if lines.is_empty() or c.is_empty():
		return []
	var n := maxi(1, int(r.get("place_count", 1)))
	var out: Array = []
	for k in 2:
		var i := ((n - 1) * 2 + k) % lines.size()
		out.append({"who": str(c["npc"]), "call": str(c.get("call", c["npc"])), "place": place,
			"text": FirstMonth.fmt(str(lines[i]), {"이름": FirstMonth.short_name(s)})})
	return out


## 끝날 때 크게 보일 순간(첫 급여, 단골 달성).
static func moments(r: Dictionary) -> Array:
	var m: Dictionary = data()["moment"]
	var out: Array = []
	if str(r.get("kind", "")) == "work":
		out.append(str(m["first_pay"]) if r.get("first_pay", false) else str(m["pay"]))
		if int(r.get("place_count", 0)) == FirstMonth.need() and FirstMonth.place_of_job_place(str(Db.job(str(r.get("job", ""))).get("place", ""))):
			out.append(str(m["regular"]))
	return out


## 시각 t(분)에 하고 있는 일 이름.
static func label_at(plan: Dictionary, t: float) -> String:
	for sg: Dictionary in plan["segs"]:
		if t < float(sg["b"]):
			return str(sg["label"])
	return str((plan["segs"] as Array).back()["label"])


## 시각 t(분)까지 쌓인 번 돈(근무 구간에서만 고르게 쌓인다).
static func earned_at(plan: Dictionary, t: float) -> int:
	var e := int(plan["earn"])
	if e <= 0:
		return 0
	var sg: Dictionary = (plan["segs"] as Array).back()
	var a := float(sg["a"])
	var b := float(sg["b"])
	if b <= a:
		return e
	return int(round(e * clampf((t - a) / (b - a), 0.0, 1.0)))
