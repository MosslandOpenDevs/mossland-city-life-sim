class_name Actions
## 모든 행동의 입구. spec(사전)으로 미리보기와 실행을 나눈다.
## spec 예: {"t":"act","id":"home_rice"}, {"t":"work","id":"cafe","skip":0}, {"t":"move","to":"park"},
##          {"t":"home"}, {"t":"contract","house":"h01","type":"monthly"}
## 미리보기는 상태를 절대 바꾸지 않는다. 실행은 미리보기를 다시 계산한 뒤 그대로 적용한다.
## 확인창은 자산 거래·퇴사·이직·숙소 만료를 넘기는 행동에만 쓴다(needs_confirm). 일상은 즉시 실행(단순화 6).


static func preview(s: GameState, spec: Dictionary) -> Dictionary:
	if Ending.over(s):   # 7편: 끝난 인생은 읽기 전용
		var pe := PreviewBase.make(s, "끝난 인생", "", 0, 0, 0)   # 칸이 읽는 값(끝 시각·이름)을 모두 갖춘 막힌 미리 보기
		pe["label"] = "끝난 인생"
		PreviewBase.block(pe, PreviewBase.PLACE, "끝난 인생", "이 인생은 끝났어. 기록만 볼 수 있어.")
		return pe
	match str(spec.get("t", "")):
		"act":
			return ActivityCalc.preview(s, str(spec["id"]))
		"work":
			return WorkCalc.preview(s, str(spec["id"]), int(spec.get("skip", 0)))
		"move":
			return ActivityCalc.move_preview(s, str(spec["to"]))
		"home":
			var p := ActivityCalc.move_preview(s, Life.home_place(s))
			p["title"] = "%s 귀가" % Fmt.josa(Life.home_name(s), "으로/로")
			return p
		"contract":
			return ContractCalc.preview(s, str(spec["house"]), str(spec["type"]), int(spec.get("loan", 0)))
		"bank", "car":
			return MoneyCalc.preview(s, spec)
		"career":
			return CareerCalc.preview(s, spec)
		"stock":
			return StockCalc.preview(s, spec)
		"shop":
			return ShopCalc.preview(s, spec)
		"bond":
			return BondCalc.preview(s, spec)
		"life":
			return LifeCalc.preview(s, spec)
	return PreviewBase.blocked("?", PreviewBase.PLACE, "알 수 없음", "알 수 없는 행동")


## 실행 전에 한 번 확인해야 하나: 계약, 이직·퇴사, 무료 숙소 만료를 넘기는 행동.
static func needs_confirm(s: GameState, spec: Dictionary) -> bool:
	var t := str(spec.get("t", ""))
	if t == "contract" or t == "bank" or t == "car" or t == "stock":
		return true   # 집·대출·차·주식은 자산 거래라 한 번 묻는다(단순화 6)
	if t == "shop":
		return ["open", "shut"].has(str(spec.get("op", "")))   # 5편: 개업·폐업만 묻고 이체는 바로(GAME_DESIGN 5)
	if t == "bond":
		return str(spec.get("op", "")) == "go"
	if t == "life":
		return true   # 7편: 은퇴 검토와 마지막 날까지 보내기는 한 번 확인한다(SCREEN_PLAN 26)   # 6편: 코스 출발만 복귀 시각·비용·상태·중간 청구를 한 번 보이고, 안부는 바로(GAME_DESIGN 6)
	if t == "career":
		var op := str(spec.get("op", ""))
		return op == "quit" or (op == "apply" and Career.employed(s))
	return bool(preview(s, spec).get("confirm", false))


## 실행. 성공하면 결과(사전), 실패하면 빈 사전.
## 7편: 끝 시각에 닿으면 자연사로 끝내고(행동·사진 조건·경계 처리 뒤), 이번에 찍힌 사진을 보상 줄로 붙인다.
static func execute(s: GameState, spec: Dictionary) -> Dictionary:
	var ph0 := s.photos.size()
	var r := _execute(s, spec)
	if r.is_empty():
		return r
	if Ending.due(s):
		Ending.finish(s, "natural", r)
	Album.reward(s, ph0, r)
	return r


static func _execute(s: GameState, spec: Dictionary) -> Dictionary:
	var p := preview(s, spec)
	if not p.get("ok", false):
		return {}
	var kind: String = p.get("kind", "")
	if kind == "contract":
		var r := ContractCalc.execute(s, p)
		Album.on_contract(s)   # 7편 '내 이름 석 자'
		_finish(s, r)
		return r
	if kind == "retire":
		var r7 := LifeCalc.execute(s, p)
		_finish(s, r7)
		return r7
	if kind == "money":
		var r3 := MoneyCalc.execute(s, p)
		_finish(s, r3)
		return r3
	if kind == "stock":
		var r4 := StockCalc.execute(s, p)
		_finish(s, r4)
		return r4
	if kind == "shop":
		var r5 := ShopCalc.execute(s, p)
		_finish(s, r5)
		return r5
	if kind == "bond":
		var r6 := BondCalc.execute(s, p)
		_finish(s, r6)
		return r6
	if kind == "career":
		var r2 := CareerCalc.execute(s, p)
		_finish(s, r2)
		return r2
	var t0 := s.clock
	var log0 := s.shop_log.size()
	var zone0: String = Db.place(s.location).get("zone", "")
	Life.spend(s, int(p["cost"]), str(p["title"]))
	if kind == "work":
		Rewards.before_work(s, p)
	PreviewBase.apply(s, p)
	var res := {"kind": kind, "title": p["title"], "lines": [], "t": s.clock, "place": s.location, "start": t0,
		"wait": int(p.get("wait", 0)), "travel": int(p.get("travel", 0)), "rewards": []}
	match kind:
		"work":
			_after_work(s, p, res)
		"rest":
			s.worked_since_rest = false
			res["lines"].append("체력 %d → %d" % [Fmt.stat(p["hp0"]), Fmt.stat(s.hp)])
			res["quiet"] = Fmt.stat(p["hp0"]) == Fmt.stat(s.hp)   # 변화 없는 쉬기는 사람 탭 '마지막으로 한 일'을 덮지 않는다
		"sleep":
			SleepGap.record(s, s.clock)
			s.worked_since_rest = false
			res["lines"].append("%s에 일어났다. 체력 %d → %d" % [Fmt.hhmm(s.clock), Fmt.stat(p["hp0"]), Fmt.stat(s.hp)])
			if float(p.get("sleep_bonus", 0.0)) > 0.0:
				res["sleep_bonus"] = int(p["sleep_bonus"])
				res["lines"].append(Bond.ui("sleep_line").replace("{n}", str(int(p["sleep_bonus"]))))
			Helper.note(s, "H4")
			if bool(p.get("bench", false)):
				_first_record(s, "bench", "중앙공원 벤치에서 처음 잤다.")
		"meal":
			res["lines"].append("포만 %d → %d" % [Fmt.stat(p["full0"]), Fmt.stat(s.full)])
			if str(p.get("act", "")) == "eat_out":
				Helper.note(s, "H9")
		"outing":
			Bond.after_go(s, p, res)   # 6편: 관계·대사·휴일 기록(상태 변화는 위에서 적용됨)
		"move":
			res["title"] = "%s 도착" % Db.place(s.location).get("name", "")
			res["lines"].append("%s 도착 · %s" % [Fmt.hhmm(s.clock), Fmt.dur(int(p["travel"]))])
			var zone1: String = Db.place(s.location).get("zone", "")
			if zone0 != zone1 and zone0 != "park" and zone1 != "park":
				Helper.note(s, "H17")
		_:
			if not (p["grow"] as Dictionary).is_empty():
				res["lines"].append(PreviewBase.grow_text(p["grow"]))
				var gp: Array[String] = []
				for a: String in p["grow"]:
					gp.append("%s +%s" % [JobNeed.ab(a), JobNeed.num(float(p["grow"][a]))])
				res["band"] = "%s · %s" % [res.get("title", ""), " ".join(gp)]   # 띠에 오른 능력까지(SCREEN_PLAN 12)
	if float(p["hp0"]) > 0.0 and s.hp <= 0.0:
		Life.collapse(s, res)
		if kind == "outing":
			Bond.after_collapse(s, p)   # 휴일 기록은 깬 직후까지의 실제 순변화(GAME_DESIGN 6편 휴일 선택과 기록)
	Album.on_done(s, p)   # 7편 '내 돈으로 산 저녁'(첫 급여 뒤 직접 낸 끼니)
	Shop.result(s, log0, res)   # 5편: 이 행동 동안 지난 가게 마감(띠 한 줄·무대 반응)
	_finish(s, res)
	return res


static func _after_work(s: GameState, p: Dictionary, res: Dictionary) -> void:
	var job := Db.job(str(p["job"]))
	var income := int(p["income"])
	var first := s.shifts_total == 0
	Life.receive(s, income, str(p["title"]))
	s.job_counts[job["id"]] = int(s.job_counts.get(job["id"], 0)) + 1
	s.shifts_total += 1
	s.last_job = job["id"]
	s.worked_since_rest = true
	res["job"] = job["id"]
	res["first_pay"] = first
	res["income"] = income
	res["title"] = ("첫 급여 " if first else "급여 ") + Fmt.signed_won(income)
	if int(p.get("wait", 0)) > 0:
		Helper.note(s, "H5")
	if bool(job.get("reg", false)):
		_regular_shift(s, job)
		if Rewards._once(s, "first_reg_pay"):   # 첫 정규 급여는 무대 도장 한 번(1~3편 테스트 30)
			if not res.has("rewards"):
				res["rewards"] = []
			(res["rewards"] as Array).append({"id": "first_reg_pay", "text": str(Db.file("main_ui")["stamps"]["first_reg_pay"])})
	else:
		FirstMonth.after_work(s, job, int(p.get("bonus", 0)), res)
		Rewards.after_work(s, job, res)
	if first:
		Helper.note(s, "H8")
		Life.record(s, "첫 급여를 받았다: %s %s." % [p["title"], Fmt.signed_won(income)])
	else:
		Life.record(s, "급여 %s (%s)." % [Fmt.signed_won(income), p["title"]])
	WorkEvent.apply(s, res, first)


## 정규직 근무 한 번: 재직 근무 횟수만 센다(단골·일터 기억은 알바 전용).
static func _regular_shift(s: GameState, job: Dictionary) -> void:
	if Career.holds(s, str(job["id"])):
		var e := s.employment.duplicate()
		e["shifts"] = int(e.get("shifts", 0)) + 1
		s.employment = e


static func _first_record(s: GameState, key: String, text: String) -> void:
	if not s.met.has("first:" + key):
		s.met.append("first:" + key)
		Life.record(s, text)


static func _finish(s: GameState, res: Dictionary) -> void:
	res["t"] = s.clock
	res["place"] = s.location
	s.last_result = res
	if not bool(res.get("quiet", false)):
		s.last_done = res
	Happy.sync(s)   # 6편: 사람 탭이 막 열렸으면 다음 06시부터 행복 감소를 센다
	Ending.track(s)   # 7편: 행복 시간 평균(직전 값 × 지난 분)


## 장소에 있는 사람과 인사(시간·돈 없음, 바로 처리).
static func talk(s: GameState, person: String) -> String:
	if not s.met.has(person):
		s.met.append(person)
		Life.record(s, "%s 알게 됐다." % Fmt.josa(str(Db.person(person).get("name", person)), "과/와"))
	return str(Db.text("talk").get(person, "인사를 나눴다."))
