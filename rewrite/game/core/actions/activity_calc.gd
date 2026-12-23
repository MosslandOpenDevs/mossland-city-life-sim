class_name ActivityCalc
## 생활 행동(잠·쉬기·식사 3종·공부·운동·취미·둘러보기)과 이동의 미리보기(2026-12-21 단순화 A1·A2·식사 3종).


## 행동을 하는 장소. home은 지금 거처, here는 지금 있는 곳.
static func place_of(s: GameState, a: Dictionary) -> String:
	var p: String = a.get("place", "here")
	if p == "home":
		return Life.home_place(s)
	if p == "here":
		return s.location
	return p


## 이 편에서 보이는 행동인가(공부·운동은 2편 직장 개방, 취미는 6편).
static func visible(s: GameState, a: Dictionary) -> bool:
	match str(a.get("opens", "")):
		"career":
			return Career.open(s)
		"p6":
			return Bond.open(s)   # 6편: 첫 단골로 사람 탭이 열릴 때 취미도 열린다(GAME_DESIGN 성장과 노출)
	return true


static func preview(s: GameState, id: String) -> Dictionary:
	var a := Db.activity(id)
	if a.is_empty():
		return PreviewBase.blocked(id, PreviewBase.PLACE, "없는 행동", "없는 행동")
	var dest := place_of(s, a)
	var travel := Travel.minutes(s.location, dest, s)
	var kind: String = a.get("kind", "")
	var at_home: bool = a.get("place", "") == "home"
	var bench := at_home and s.home == "bench"
	var arrive := s.clock + travel
	var busy := int(a.get("minutes", 0))
	var r: Dictionary = Db.rules()["sleep"]
	if kind == "sleep":
		busy = int(r["bench_hours" if bench else "hours"]) * 60
	elif kind == "rest":
		busy = int(Db.rules()["rest"]["minutes"])
	var p := PreviewBase.make(s, str(a["label"]), dest, travel, 0, busy)
	p["kind"] = kind
	p["act"] = id
	p["bench"] = bench
	var hp := float(a.get("hp", 0))
	var full := float(a.get("full", 0))
	var happy := float(a.get("happy", 0))
	var mult := Life.home_mult(s, kind) if at_home and not bench else 1.0
	match kind:
		"sleep":
			if bench:
				# 벤치: 현재 체력과 max(바닥, 기준 x 수면 특성) 중 큰 값으로 깬다. 행복 -5.
				var target := maxf(float(r["bench_floor"]), float(r["bench_hp"]) * Traits.mult(s, "sleep_hp_mult"))
				hp = maxf(0.0, target - float(p["hp_raw"]))
				happy += float(r["bench_happy"])
			else:
				hp = float(r["hp"]) * mult * Traits.mult(s, "sleep_hp_mult")
				if s.home.begins_with("house:"):
					hp += float(r.get("house_bonus", 0.0))   # 계약 집에서 자면 보정 뒤 +15(상한 100)
				var hb := Happy.sleep_bonus(s, false)   # 6편: 행복 80 이상으로 잠들면 기상 체력 +3(상한 적용)
				if hb > 0.0:
					hp += hb
					p["sleep_bonus"] = hb
			SleepGap.check(s, p, arrive)
		"rest":
			var rr: Dictionary = Db.rules()["rest"]
			var gain := float(rr["bench_hp" if bench else "home_hp"])
			if s.worked_since_rest:
				gain *= Traits.mult(s, "first_rest_after_work_mult")   # 나래: 근무 뒤 첫 쉬기만 절반
			hp = minf(gain, maxf(0.0, float(rr["cap"]) - float(p["hp_raw"])))
			# 체력이 상한 이상이면 잠 간격 중에만 회복 0으로 쉰다(균형 a0c3310). 잘 수 있을 때는 막는다.
			var in_gap := s.last_wake >= 0 and SleepGap.next_ok(s) > arrive
			if float(p["hp_raw"]) >= float(rr["cap"]) and not (in_gap and bool(rr.get("zero_in_gap", false))):
				PreviewBase.block(p, PreviewBase.HP, "체력이 충분해", "체력이 %d 이상이면 쉬어도 더 안 올라. 잘 수 있어." % int(rr["cap"]))
		"meal":
			if a.get("not_bench", false) and s.home == "bench":
				PreviewBase.block(p, PreviewBase.PLACE, "집 없음", "집이 있어야 집밥을 해 먹어.")
			var where: Array = a.get("places", [])
			if not where.is_empty() and not where.has(dest):
				PreviewBase.block(p, PreviewBase.PLACE, "여기선 불가", "여기서는 사 먹을 수 없어.")
		"study":
			var g: Dictionary = a.get("grow", {})
			for k: String in g:
				(p["grow"] as Dictionary)[k] = float(g[k]) * mult * Traits.mult(s, "study_gain_mult")
			var gf: Dictionary = a.get("grow_flat", {})
			for k: String in gf:   # 공부의 화술·경제 +1(특성·집 배율 없음)
				(p["grow"] as Dictionary)[k] = float((p["grow"] as Dictionary).get(k, 0.0)) + float(gf[k])
		"exercise":
			var g2: Dictionary = a.get("grow", {})
			for k: String in g2:
				(p["grow"] as Dictionary)[k] = float(g2[k]) * mult
		"hobby":
			for k: String in a.get("grow", {}):
				(p["grow"] as Dictionary)[k] = float(a["grow"][k])
			happy *= mult
			if at_home:
				happy += Traits.sum(s, "home_hobby_happy_add")
	if not visible(s, a):
		PreviewBase.block(p, PreviewBase.PLACE, "아직 없음", "아직 열리지 않은 행동이야.")
	p["hp_raw"] = float(p["hp_raw"]) + hp
	p["full_raw"] = float(p["full_raw"]) + full
	p["happy_raw"] = float(p["happy_raw"]) + happy
	var cost := int(a.get("per_unit", 0))
	if at_home and kind == "meal":
		cost = int(round(cost * Traits.mult(s, "home_meal_cost_mult")))
	p["cost"] = cost
	p["button"] = str(a["label"])
	return PreviewBase.finish(s, p)


static func move_preview(s: GameState, to: String) -> Dictionary:
	var travel := Travel.minutes(s.location, to, s)
	var pl := Db.place(to)
	var p := PreviewBase.make(s, "%s 이동" % Fmt.josa(str(pl.get("name", to)), "으로/로"), to, travel, 0, 0)
	p["kind"] = "move"
	p["button"] = "%s · %s" % [pl.get("name", to), Fmt.dur(travel)]
	if travel == 0:
		PreviewBase.block(p, PreviewBase.PLACE, "이미 여기", "이미 여기 있어.")
	return PreviewBase.finish(s, p)
