class_name PlaceMenu
## 메인 B의 행동칸·띠·탭 판정(SCREEN_PLAN 12, 2026-12-21 단순화). 화면과 글자 판이 같은 결과를 읽는다.
## 칸 하나는 {"label", "sub", "spec"}(행동) 또는 {"label", "sub", "open"}(화면 열기)이고 "ok"·"why"가 붙는다.
## 거처는 [잠][쉬기][식사](2편 공부·운동, 6편 취미까지 두 줄), 밖은 현장 1~3칸과 [집으로 n분] 한 칸.


static func t() -> Dictionary:
	return Db.file("main_ui")


static func _cell_text(key: String) -> String:
	return str(t()["cell"][key])


## 단추에 ok·why·sub를 붙인다. sub는 할 수 있으면 시간·값 한 줄, 못 하면 이유(10자 이내).
static func with_state(s: GameState, e: Dictionary) -> Dictionary:
	var p: Dictionary = {}
	if e.has("spec"):
		p = Actions.preview(s, e["spec"])
	if not p.is_empty():
		e["ok"] = bool(p.get("ok", false))
		e["why"] = "" if e["ok"] else (str(p.get("short", "")) if str(p.get("short", "")) != "" else "지금은 불가")
		if bool(p.get("over_end", false)):   # 7편: 끝 시각을 넘는 칸은 그 이유를 먼저(칸은 짧은 한 줄)
			e["why"] = Ending.ui("over_mark") + Ending.ui("over_short")
		if not e.has("sub"):
			e["sub"] = hint_of(s, p)
	e["ok"] = bool(e.get("ok", true))
	e["why"] = str(e.get("why", ""))
	e["sub"] = str(e.get("sub", ""))
	e["hint"] = e["sub"]
	return e


## 칸 둘째 줄: 걸리는 시간 · 비용(무료면 시간만).
static func hint_of(s: GameState, p: Dictionary) -> String:
	if not p.has("end"):
		return ""
	var tm := Fmt.dur(int(p["end"]) - s.clock)
	var cost := int(p.get("cost", 0))
	return tm if cost <= 0 else "%s · %s" % [Fmt.won(cost), tm]


static func _act_cell(s: GameState, id: String) -> Dictionary:
	var a := Db.activity(id)
	var spec := {"t": "act", "id": id}
	var e := {"label": str(a.get("short", a.get("label", id))), "spec": spec, "act": id}
	match str(a.get("kind", "")):
		"sleep":
			var sl: Dictionary = Db.rules()["sleep"]
			e["label"] = _cell_text("sleep").replace("{h}", str(int(sl["bench_hours" if s.home == "bench" else "hours"])))   # 벤치는 10시간(규칙 값)
			var p := Actions.preview(s, spec)
			e["sub"] = _cell_text("wake").replace("{t}", Fmt.hhmm(int(p["end"])))
			if float(p.get("sleep_bonus", 0.0)) > 0.0:   # 6편: 행복 80 이상이면 기상 체력 +3을 미리 보인다
				e["sub_parts"] = [e["sub"], _cell_text("wake_bonus").replace("{n}", str(int(p["sleep_bonus"])))]
				e["sub"] = " ".join(PackedStringArray(e["sub_parts"]))
		"rest":
			var rr: Dictionary = Db.rules()["rest"]
			var idle := s.hp >= float(rr["cap"])   # 체력이 충분하면 '시간 보내기'(회복 없이 포만만 준다, SCREEN_PLAN 05)
			e["label"] = _cell_text("idle" if idle else "rest").replace("{h}", str(int(rr["minutes"]) / 60))
			e["sub"] = _cell_text("idle_sub").replace("{h}", str(int(rr["minutes"]) / 60)) if idle else "+%d" % int(rr["bench_hp" if s.home == "bench" else "home_hp"])
		_:
			e = with_state(s, e)
			var gt := _grow_short(s, spec)
			if gt != "" and bool(e["ok"]):   # 공부·운동: 칸 이름에 시간, 둘째 줄에 오르는 능력(SCREEN_PLAN 12 '이름과 시간·효과 한 줄')
				var p := Actions.preview(s, spec)
				e["label"] = "%s %s" % [e["label"], Fmt.dur(int(p["end"]) - s.clock)]
				e["sub_parts"] = _grow_parts(s, spec)   # 칸이 좁으면 화면이 묶음마다 줄을 나눈다(6편 테스트 하6)
				e["sub"] = gt
				e["hint"] = gt
			return e
	return with_state(s, e)


## 오르는 능력 짧은 글(예: '지력 +0.35 화술·경제 +1'). 같은 값은 한 묶음. 없으면 빈 글.
static func _grow_short(s: GameState, spec: Dictionary) -> String:
	return " ".join(PackedStringArray(_grow_parts(s, spec)))


## 오르는 능력 묶음: 같은 값끼리 '·'로 잇는다(예: ['지력 +0.35', '화술·경제 +1']).
static func _grow_parts(s: GameState, spec: Dictionary) -> Array:
	var g: Dictionary = Actions.preview(s, spec).get("grow", {})
	var by: Dictionary = {}
	var order: Array = []
	for a: String in g:
		var v := JobNeed.num(float(g[a]))
		if not by.has(v):
			by[v] = []
			order.append(v)
		(by[v] as Array).append(JobNeed.ab(a))
	var out: Array = []
	for v: String in order:
		out.append("%s +%s" % ["·".join(PackedStringArray(by[v])), v])
	return out


## 하단 행동칸.
static func bottom_actions(s: GameState) -> Array:
	var out: Array = []
	if Life.at_home(s):
		var grid: Array = Db.file("activities")["bench_grid" if s.home == "bench" else "home_grid"]
		for id: String in grid:
			if ActivityCalc.visible(s, Db.activity(id)):
				out.append(_act_cell(s, id))
		return out
	var pl := Db.place(s.location)
	for id: String in pl.get("actions", []):
		if id == "career":
			out.append_array(CareerMenu.cells(s))
		elif id == "work":
			out.append(with_state(s, {"label": _cell_text("work"), "sub": _cell_text("work_sub"), "open": "jobs", "place": s.location}))
		elif ActivityCalc.visible(s, Db.activity(id)):
			out.append(_act_cell(s, id))
	out.append(home_cell(s))
	return out


## [집으로 45분](무주택은 [벤치로]).
static func home_cell(s: GameState) -> Dictionary:
	var p := Actions.preview(s, {"t": "home"})
	var e := {"label": _cell_text("bench" if s.home == "bench" else "home"), "spec": {"t": "home"}, "sub": Fmt.dur(int(p.get("travel", 0)))}
	return with_state(s, e)


static func people_here(s: GameState) -> Array:
	var out: Array = []
	for pid: String in Db.place(s.location).get("people", []):
		var need: String = Db.person(pid).get("needs_job_at", "")
		if need != "" and FirstMonth.count(s, need) <= 0:
			continue
		out.append(pid)
	return out


## 하단 탭 개방(SCREEN_PLAN 10): 지금·지도·일은 처음부터, 돈은 첫 계약 때, 사람은 첫 단골 때 열리고 유지된다.
static func tab_open(s: GameState, id: String) -> bool:
	match id:
		"money":
			return Goal.done(s) or not s.contract.is_empty()
		"people":
			return not s.regulars.is_empty()
	return true


## 띠 한 줄 {"text", "kind"}. 우선순위: 거처 변경·만료 → 상태 경고 → 보상 → 대사(SCREEN_PLAN 12).
static func band(s: GameState) -> Dictionary:
	var r := s.last_result
	var fresh := not r.is_empty() and int(r.get("t", -1)) == s.clock
	if fresh and r.has("collapse"):
		return {"text": str(r["collapse"]["text"]), "kind": "expire"}
	if s.home == "bench" and s.clock >= s.lodging_until and s.clock - s.lodging_until < Life.DAY:
		return {"text": str(t()["expired"]), "kind": "expire"}
	if s.home == "lodging" and s.contract.is_empty() and Life.lodging_days_left(s) <= 1:
		return {"text": str(t()["last_day"]), "kind": "expire"}
	if Ending.last_day(s):   # 7편: 마지막 24시간은 남은 시간을 띠에(누르면 기록 → [마지막 날까지 보내기])
		return {"text": Ending.ui("band_last").replace("{남은}", Ending.left_text(Ending.left(s))), "kind": "warn"}
	var low := float(Db.rules()["first_room"]["low"])
	if s.full <= low:
		return {"text": str(t()["warn"]["full"]), "kind": "warn"}
	if s.hp <= low:
		return {"text": str(t()["warn"]["hp"]), "kind": "warn"}
	if fresh:
		for rw: Dictionary in r.get("rewards", []):
			if str(rw.get("text", "")) != "" and not ["hire", "first_reg_pay"].has(str(rw.get("id", ""))):   # 도장만 찍는 보상은 띠에 결과 제목을 그대로 둔다
				return {"text": str(rw["text"]), "kind": "reward"}
		var mem: Dictionary = r.get("memory", {})
		if str(mem.get("line", "")) != "":
			return {"text": str(mem["line"]), "kind": "talk"}
		var ev: Dictionary = r.get("event", {})
		if not ev.is_empty() and not bool(ev.get("record_only", false)):
			return {"text": str(ev["text"]), "kind": "talk"}
		if str(r.get("title", "")) != "":
			return {"text": str(r.get("band", r["title"])), "kind": "info"}
	var amb: Dictionary = t()["ambient"]
	var place := "lodging" if s.location == "lodging" else s.location
	var line := str(amb.get(place, amb["_"]))
	return {"text": line.replace("{장소}", str(Db.place(s.location).get("desc", ""))), "kind": "info"}
