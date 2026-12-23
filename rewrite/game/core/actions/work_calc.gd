class_name WorkCalc
## 알바 공고의 다음 근무 찾기와 근무 미리보기.


static func start_min(job: Dictionary) -> int:
	var hm: PackedStringArray = str(job["start"]).split(":")
	return int(hm[0]) * 60 + int(hm[1])


static func tags(job: Dictionary) -> Array:
	var t: Array = (job.get("tags", []) as Array).duplicate()
	if start_min(job) < 12 * 60:
		t.append("morning")
	return t


static func _day_ok(job: Dictionary, start: int) -> bool:
	if job.get("days", "") == "odd":
		return Fmt.day_of(start) % 2 == 1
	return true


## 도착 시각 이후 skip번째로 열리는 근무 시작 시각.
static func next_start(job: Dictionary, arrive: int, skip: int = 0) -> int:
	var base := int(floor(arrive / 1440.0)) * 1440 + start_min(job)
	var found := 0
	for d in range(-1, 8):
		var st := base + d * 1440
		if st < arrive or not _day_ok(job, st):
			continue
		if found == skip:
			return st
		found += 1
	return -1


static func pay(s: GameState, job: Dictionary) -> int:
	return int(job["pay"]) + int(Traits.sum(s, "work_pay_add", tags(job)))


## 이번 근무로 받는 돈 = 기본급(pay) + 단골 수당(그 일터 5회 이후 근무마다, FirstMonth). 합산은 여기서 한 번만 한다.
static func income(s: GameState, job: Dictionary) -> int:
	return pay(s, job) + (0 if bool(job.get("reg", false)) else FirstMonth.job_bonus(s, job))


## 특성 적용 후 근무 체력 소모. 계약 주택 거주 중이면 집 배율을 곱한다(HomeBenefit.work_hp_mult). 미리보기와 실행이 같은 값을 쓴다.
static func hp_cost(s: GameState, job: Dictionary) -> float:
	var t := tags(job)
	var base := float(job["hp"]) * Traits.mult(s, "work_hp_mult", t) + Traits.sum(s, "work_hp_add", t)
	return base * HomeBenefit.work_hp_mult(s)


static func gain(s: GameState, job: Dictionary) -> float:
	var r: Dictionary = Db.rules()["work_gain"]
	var n := int(s.job_counts.get(job["id"], 0))
	var rate := float(r["rate_first"]) if n < int(r["first_shifts"]) else float(r["rate_after"])
	return rate * float(job["hours"]) * Traits.mult(s, "work_gain_mult", tags(job))


static func preview(s: GameState, id: String, skip: int = 0) -> Dictionary:
	var job := Db.job(id)
	if job.is_empty():
		return PreviewBase.blocked(id, PreviewBase.PLACE, "없는 공고", "없는 공고")
	var dest: String = job["place"]
	var travel := Travel.minutes(s.location, dest, s)
	var arrive := s.clock + travel
	var st := next_start(job, arrive, skip)
	if st < 0:
		return PreviewBase.blocked(str(job["title"]), PreviewBase.TIME, "열린 근무 없음", "열린 근무가 없어.")
	var busy := int(job["hours"]) * 60
	var place_name: String = Db.place(dest).get("name", dest)
	# 이동 후 시작까지 자동 대기(단순화 A2). 대기는 0원·회복 0, 포만은 줄어든다.
	var p := PreviewBase.make(s, "%s · %s" % [place_name, job["title"]], dest, travel, st - arrive, busy)
	p["kind"] = "work"
	p["job"] = id
	p["skip"] = skip
	p["work_start"] = st
	p["today"] = Fmt.day_of(st) == Fmt.day_of(s.clock)
	var bonus := 0 if bool(job.get("reg", false)) else FirstMonth.job_bonus(s, job)
	p["base_pay"] = pay(s, job)
	p["bonus"] = bonus
	p["income"] = pay(s, job) + bonus
	p["hp_raw"] = float(p["hp_raw"]) - hp_cost(s, job)
	p["full_raw"] = float(p["full_raw"]) + float(job.get("meal_full", 0))
	p["grow"] = {job["grow"]: gain(s, job)}
	p["career"] = {job["career"]: busy}
	p["lines"].append(["", "%s~%s · 이동 %s · 대기 %s" % [Fmt.rel(st, s.clock), Fmt.hhmm(int(p["end"])), Fmt.dur(travel), Fmt.dur(st - arrive)]])
	p["lines"].append(["받을 돈", Fmt.won(int(p["income"]))])
	p["button"] = "%s~%s" % [Fmt.rel(st, s.clock), Fmt.hhmm(int(p["end"]))]
	if bool(job.get("reg", false)) and not Career.holds(s, id):
		PreviewBase.block(p, PreviewBase.PLACE, "재직 아님", Career.text("mismatch"))
	if st < s.no_work_until:
		var at := Fmt.hhmm(s.no_work_until)
		PreviewBase.block(p, PreviewBase.TIME, str(Db.file("main_ui")["collapse_block"]).replace("{시각}", at), "쓰러진 뒤라 %s부터 일을 시작할 수 있어." % at)
	if not JobNeed.met(s, job):
		p["locked"] = true
		p["need_text"] = JobNeed.long_text(s, job)
		PreviewBase.block(p, PreviewBase.ABILITY, JobNeed.short(job), "지원 조건이 모자라. %s." % JobNeed.short(job))
	# 체력(DECISIONS 1~3편 테스트 2): 시작 체력이 0이거나 끝 잔량이 work_floor(-5) 미만이면 막는다.
	# -5~0이면 '끝나면 쓰러져'를 보이고 할 수 있다. 끝날 때 0으로 고정해 쓰러진다(급여·경력은 지급).
	var floor_hp := float(Db.rules()["collapse"].get("work_floor", 0.0))
	if s.hp <= 0.0:
		PreviewBase.block(p, PreviewBase.HP, "체력 0", "체력이 0이야. 먼저 쉬거나 자야 해.")
	elif float(p["hp_raw"]) < floor_hp:
		PreviewBase.block(p, PreviewBase.HP, "체력 부족", "체력이 모자라. 끝날 때 체력이 %d이 돼." % int(floor(float(p["hp_raw"]))))
	elif float(p["hp_raw"]) <= 0.0:
		p["hp_raw"] = 0.0
		p["collapse_warn"] = true
		p["notes"].append(str(Db.file("main_ui")["collapse_warn"]))
	if float(p["full_raw"]) < 0.0:
		PreviewBase.block(p, PreviewBase.FULL, _hunger_short(s, p), "가는 동안이나 일하는 동안 배가 너무 고파져.")
	return PreviewBase.finish(s, p)


## 포만이 언제 바닥나는지 칸 글(SCREEN_PLAN 1~3편 테스트 18): 지금·이동 중·기다리는 동안·근무 중.
static func _hunger_short(s: GameState, p: Dictionary) -> String:
	var per_min := float(Db.rule("full_decay_per_hour")) * Traits.mult(s, "full_decay_mult") / 60.0
	var t: Dictionary = Db.file("main_ui")["hunger"]
	if s.full <= 0.0:
		return str(t["now"])
	if s.full - per_min * int(p["travel"]) < 0.0:
		return str(t["travel"])
	if s.full - per_min * (int(p["travel"]) + int(p["wait"])) < 0.0:
		return str(t["wait"])
	return str(t["work"])
