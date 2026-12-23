extends RefCounted
## 재미 검증용 전략 비교(1,800일 한 인생). 규칙·데이터는 건드리지 않고, 기존 전략 조각(cli_strategies·shop·bond·invest plan)을 새 순서로 묶는다.
## 전략: life(기준선) / work(근무만) / bakery(빵집) / stock3(주식 세 종목) / stock1(주식 한 종목) / bond(인연 전념) / min(최소) / greedy(욕심) / bench(참고: 벤치 알바)
## 모두 결정적(무작위 없음). 결과 표는 cli_compare_table.gd, 실행은 cli_compare_run.gd.

const CliStrategies = preload("res://tools/cli_strategies.gd")
const CliShopPlan = preload("res://tools/cli_shop_plan.gd")
const CliBondPlan = preload("res://tools/cli_bond_plan.gd")
const CliInvestPlan = preload("res://tools/cli_invest_plan.gd")

const NAMES := ["life", "work", "bakery", "stock3", "stock1", "bond", "min", "greedy", "bench"]
const SHOP_KEEP := 300000
const SHOP_SPARE := 300000
const CHECKPOINTS := [100, 200, 400, 800, 1800]
const MAX_STEPS := 150000
const SPREAD_N := 5      ## 욕심: 단골 도장이 이만큼 모일 때까지 여러 일터를 돈다(사람 = 친구 후보)
const SPREAD_DAYS := 500 ## 욕심: 일터 돌기를 이 날(일 차)까지만


## ---------- 전략 ----------

static func pick(name: String, s: GameState) -> Dictionary:
	match name:
		"life":
			return CliStrategies.next("life", s)
		"bench":
			return _last_or(s, CliStrategies.next("bench", s))
		"work":
			return _last_or(s, CliStrategies.next("career", s))
		"bakery":
			return _chain(s, [_shop(s, "bakery"), _bond(s, 2, 100000, 8, 20, 60.0)])
		"stock3":
			return _chain(s, [_stock(s, false)])
		"stock1":
			return _chain(s, [_stock(s, true)])
		"bond":
			return _bond_only(s)
		"min":
			return _minimal(s)
		"greedy":
			return _chain(s, [_shop(s, "bakery"), _bond(s, 1, 100000, 6, 22, 50.0)], "spread" if s.regulars.size() < SPREAD_N and Fmt.day_of(s.clock) < SPREAD_DAYS else "career")
	return {}


static func _last_or(s: GameState, spec: Dictionary) -> Dictionary:
	return {"t": "life", "op": "pass"} if Ending.last_day(s) else spec


## 앞 결정이 있으면 그것, 없으면 근무(career 전략: 월세·식사·잠·정규직).
static func _chain(s: GameState, firsts: Array, base: String = "career") -> Dictionary:
	if Ending.last_day(s):
		return {"t": "life", "op": "pass"}
	for sp: Variant in firsts:
		if not (sp as Dictionary).is_empty():
			return sp
	return CliStrategies.next(base, s)


## 가게(id) 개업·통장 관리. cli_shop_plan.pick과 같은데 가게를 고를 수 있다. 폐업하지 않는다.
static func _shop(s: GameState, id: String) -> Dictionary:
	if s.contract.is_empty():
		return {}
	var due := int(Bank.next_due(s)["total"])
	if not Shop.has(s):
		if s.met.has("first:shop"):
			return {}
		var d := Shop.shop(id)
		if s.cash - due - SHOP_KEEP >= int(d["fee"]) + int(d["deposit"]):
			return {"t": "shop", "op": "open", "id": id}
		return {}
	var extra := Shop.balance(s) - int(Shop.mine(s)["deposit"]) - SHOP_SPARE
	if extra >= 10000:
		return {"t": "shop", "op": "out", "amount": extra}
	var short := due - s.cash
	if short > 0 and s.next_settle - s.clock <= 1440 and Shop.balance(s) > 0:
		return {"t": "shop", "op": "out", "amount": mini(short, Shop.balance(s))}
	return {}


## 안부·휴일 코스. cli_bond_plan.pick과 같은데 간격(every)·여유돈·출발 시각·체력을 고를 수 있다.
static func _bond(s: GameState, every: int, keep: int, h0: int, h1: int, hp_min: float) -> Dictionary:
	if not Bond.open(s):
		return {}
	for p: Dictionary in Bond.people():
		if Bond.stage(s, str(p["id"])) == "regular":
			return {"t": "bond", "op": "ask", "who": str(p["id"])}
	var day := Fmt.day_of(s.clock)
	if not s.bond_log.is_empty() and day - Fmt.day_of(int((s.bond_log.back() as Dictionary)["t"])) < every:
		return {}
	var hour := posmod(s.clock, 1440) / 60
	if hour < h0 or hour >= h1 or s.hp < hp_min or s.full < 35.0:
		return {}
	var due := int(Bank.next_due(s)["total"])
	for sp: Dictionary in CliBondPlan._options(s):
		var p2 := Actions.preview(s, sp)
		if bool(p2["ok"]) and s.cash - int(p2["cost"]) - due >= keep:
			return sp
	return {}


## 주식: 첫 방 계약 뒤 여유돈의 절반씩을 거듭 산다(사실상 전부). one이면 한 종목(첫 종목) 몰빵, 아니면 가장 적게 산 종목부터 세 종목에 고르게.
## 정산 하루 전 현금이 모자라면 모자란 만큼 판다(안 팔면 미납이 쌓인다).
static func _stock(s: GameState, one: bool) -> Dictionary:
	if s.contract.is_empty():
		return {}
	var due := int(Bank.next_due(s)["total"])
	var short := due + 50000 - s.cash
	if short > 0 and s.next_settle - s.clock <= 1440 and Market.value(s) > 0:
		var best := ""
		for st: Dictionary in Market.stocks():
			var id := str(st["id"])
			if Market.held(s, id) > 0 and (best == "" or Market.held(s, id) * Market.price(s, id) > Market.held(s, best) * Market.price(s, best)):
				best = id
		if best != "":
			var qty := mini(Market.held(s, best), int(ceil(float(short) / maxi(1, Market.price(s, best)))))
			return {"t": "stock", "op": "sell", "id": best, "qty": qty}
	var spare := s.cash - due - CliInvestPlan.KEEP
	if spare < CliInvestPlan.BUY_MIN:
		return {}
	var pick_id := ""
	for st2: Dictionary in Market.stocks():
		var id2 := str(st2["id"])
		if pick_id == "" or (not one and Market.cost(s, id2) < Market.cost(s, pick_id)):
			pick_id = id2
		if one:
			break
	var budget := spare if one else spare / 2
	var q := budget / maxi(1, Market.price(s, pick_id))
	if q <= 0:
		return {}
	var spec := {"t": "stock", "op": "buy", "id": pick_id, "qty": q}
	return spec if bool(Actions.preview(s, spec).get("ok", false)) else {}


## 인연 전념: 월세·식사·잠은 하되, 현금이 넉넉하면(다음 정산 + 70만 원 이상) 일하지 않고 매일 휴일 코스·안부. 모자라면 알바(승진 없음).
static func _bond_only(s: GameState) -> Dictionary:
	if Ending.last_day(s):
		return {"t": "life", "op": "pass"}
	if s.contract.is_empty():
		return CliStrategies.next("basic", s)
	var due := int(Bank.next_due(s)["total"])
	var b := _bond(s, 1, 100000, 6, 22, 40.0)
	if not b.is_empty():
		return b
	if s.full < CliStrategies.HUNGRY:
		var m := CliStrategies.meal(s, false)
		if not m.is_empty():
			return m
	if s.hp < CliStrategies.TIRED:
		var z := CliStrategies.recover(s, false)
		if not z.is_empty():
			return z
	if s.cash - due < 700000:
		return CliStrategies.next("basic", s)
	return {}   # 넉넉하면 일하지 않는다: 러너가 자기·쉬기·오가기로 시간을 보낸다


## 최소: 집 계약·일 없이 무료 급식과 잠만(가능한 가장 게으른 길).
static func _minimal(s: GameState) -> Dictionary:
	if Ending.last_day(s):
		return {"t": "life", "op": "pass"}
	if s.full < CliStrategies.HUNGRY:
		var m := CliStrategies.meal(s, true)
		if not m.is_empty():
			return m
	if s.hp < CliStrategies.TIRED:
		var z := CliStrategies.recover(s, true)
		if not z.is_empty():
			return z
	return {}


## ---------- 실행 ----------

static func run_one(strat: String, id: String) -> Dictionary:
	var s := Life.new_state(id)
	s.seed = absi(hash("sim:" + id))   # cli_sim과 같은 인생 시드
	CliStrategies.setup("life", s)
	CliStrategies.allowed_jobs = []
	var day0 := Fmt.day_of(s.clock)
	var clock0 := s.clock
	var r := {"id": id, "name": s.name, "strat": strat, "steps": 0, "halt": "", "collapse": 0, "holidays": 0, "unpaid_settles": 0, "settles": 0, "stuck": 0, "cp": {}, "first": {}}
	var seen := _seen(s)
	var bench_only := strat == "min" or strat == "bench"
	while int(r["steps"]) < MAX_STEPS and not Ending.over(s) and s.ended.is_empty():
		r["steps"] = int(r["steps"]) + 1
		for d: int in CHECKPOINTS:
			if d < 1800 and not (r["cp"] as Dictionary).has(d) and s.clock - clock0 >= d * 1440:
				r["cp"][d] = {"nw": Bank.net_worth(s), "day": Fmt.day_of(s.clock) - day0}
		var spec := pick(strat, s)
		var res: Dictionary = {}
		if not spec.is_empty():
			res = Actions.execute(s, spec)
		if res.is_empty():
			r["stuck"] = int(r["stuck"]) + 1
			var fb := CliStrategies.fallback(s, bench_only)
			if fb.is_empty():
				r["halt"] = "더 할 수 있는 행동이 없어 %s에 멈춤" % Fmt.when(s.clock)
				break
			res = Actions.execute(s, fb)
			if res.is_empty():
				r["halt"] = "더 할 수 있는 행동이 없어 %s에 멈춤" % Fmt.when(s.clock)
				break
		if res.has("collapse"):
			r["collapse"] = int(r["collapse"]) + 1
		if str(spec.get("t", "")) == "bond" and str(spec.get("op", "")) == "go" and not res.is_empty():   # 휴일 기록은 200줄만 남아 직접 센다
			r["holidays"] = int(r["holidays"]) + 1
			if not (r["first"] as Dictionary).has("첫 휴일"):
				r["first"]["첫 휴일"] = Fmt.day_of(s.clock) - day0
		if not s.pending_settlement.is_empty():
			r["settles"] = int(r["settles"]) + 1
			if int(s.pending_settlement.get("unpaid", 0)) > 0:
				r["unpaid_settles"] = int(r["unpaid_settles"]) + 1
			s.pending_settlement = {}
		_note_new(s, seen, r, day0)
	if int(r["steps"]) >= MAX_STEPS:
		r["halt"] = "행동 %d번 상한에 걸림 (%s)" % [MAX_STEPS, Fmt.when(s.clock)]
	_logs(s, r, day0)
	r["snap"] = snap(s)
	r["end_day"] = Fmt.day_of(s.clock) - day0 + 1
	return r


static func _seen(s: GameState) -> Dictionary:
	return {"met": s.met.size(), "scenes": s.scenes_seen.size(), "bond": false, "friends": 0, "promises": 0, "hold": false}


## 단계마다 새로 생긴 것(로그 없는 것만)의 첫 날을 적는다.
static func _note_new(s: GameState, seen: Dictionary, r: Dictionary, day0: int) -> void:
	var day := Fmt.day_of(s.clock) - day0
	var f: Dictionary = r["first"]
	if s.met.size() != int(seen["met"]):
		for i in range(int(seen["met"]), s.met.size()):
			f["일: " + str(s.met[i])] = day
		seen["met"] = s.met.size()
	if s.scenes_seen.size() != int(seen["scenes"]):
		for i in range(int(seen["scenes"]), s.scenes_seen.size()):
			f["장면: " + str(s.scenes_seen[i])] = day
		seen["scenes"] = s.scenes_seen.size()
	if not bool(seen["bond"]) and Bond.open(s):
		seen["bond"] = true
		f["사람 탭 열림"] = day
	if not bool(seen["hold"]) and not s.stocks.is_empty():
		seen["hold"] = true
		f["첫 주식 보유"] = day
	var fr := 0
	var pr := 0
	for pid: String in s.bonds:
		if Bond.is_friend(s, pid):
			fr += 1
		if Bond.has_promise(s, pid):
			pr += 1
	if fr > int(seen["friends"]):
		if int(seen["friends"]) == 0:
			f["첫 친구"] = day
		seen["friends"] = fr
		f["친구 %d명째" % fr] = day
	if pr > int(seen["promises"]):
		if int(seen["promises"]) == 0:
			f["첫 약속"] = day
		seen["promises"] = pr


## 로그에 시각이 있는 것(직장·사진·가게·계약·휴일)의 날짜.
static func _logs(s: GameState, r: Dictionary, day0: int) -> void:
	var f: Dictionary = r["first"]
	for e: Dictionary in s.career_log:
		var k := "%s%s" % [str(e.get("kind", "")), "" if str(e.get("kind", "")) != "promote" else " %d" % int(e.get("rank", 0))]
		if not f.has("직장: " + k):
			f["직장: " + k] = Fmt.day_of(int(e["t"])) - day0
	for ph: Dictionary in (s.ended.get("photos", s.photos) as Array):
		f["사진: " + str(ph["id"])] = Fmt.day_of(int(ph["t"])) - day0
	for e: Dictionary in s.shop_log:
		if str(e["kind"]) == "open" and not f.has("가게 개업"):
			f["가게 개업"] = Fmt.day_of(int(e["t"])) - day0
	if s.first_room >= 0:
		f["첫 집 계약"] = Fmt.day_of(s.first_room) - day0


static func snap(s: GameState) -> Dictionary:
	var e := s.ended
	var w := Ending.worth(s)
	var sc: Dictionary = {}
	if e.is_empty():
		sc = Ending.scores(s, int(w["final"]))
	var tot := Bond.totals(s)
	var fr := 0
	var pr := 0
	for pid: String in s.bonds:
		fr += 1 if Bond.is_friend(s, pid) else 0
		pr += 1 if Bond.has_promise(s, pid) else 0
	return {"ended": not e.is_empty(), "reason": str(e.get("reason", "미종료")), "age": Life.age(s),
		"final": int((e.get("worth", w) as Dictionary).get("final", 0)),
		"scores": e.get("scores", sc.get("fields", {})), "avg": float(e.get("avg", sc.get("avg", 0.0))), "grade": str(e.get("grade", sc.get("grade", "-"))),
		"with": int(tot["with"]), "friends": fr, "promises": pr, "unpaid": s.unpaid,
		"shop": str(s.shop.get("id", "")) if Shop.has(s) else "", "shop_past": s.shop_past.size(), "rank": Career.rank(s) if Career.employed(s) else -1,
		"stocks": Market.value(s)}
