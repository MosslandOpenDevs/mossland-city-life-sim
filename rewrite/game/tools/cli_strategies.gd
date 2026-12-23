## 자동 시뮬레이션용 전략. 상태를 보고 다음 행동 spec 하나를 고른다(못 고르면 빈 사전 = 막힘).
## 모두 결정적이다(무작위 없음). 규칙은 core의 미리보기만 쓰고 전략이 몰래 상태를 바꾸지 않는다.
## 2026-12-21 단순화 반영: 집밥(재료 없음)·무료 급식, 잠은 어디서나 8시간(14시간 간격), 쉬기는 체력 30까지, 이동은 무료, 기다리기는 없다(근무 대기는 자동).
## 잠긴 공고가 더 벌이가 좋으면 공부·운동·취미로 조건을 연다(비는 시간이 있을 때만, 12번 안에 열리는 것만).

const NAMES := ["basic", "goal_first", "bench", "rec", "focus", "spread", "career", "home3", "career3", "invest", "shop", "people", "life"]
const CliCareerPlan = preload("res://tools/cli_career_plan.gd")
const CliMoneyPlan = preload("res://tools/cli_money_plan.gd")
const CliShopPlan = preload("res://tools/cli_shop_plan.gd")
const CliBondPlan = preload("res://tools/cli_bond_plan.gd")
const CliInvestPlan = preload("res://tools/cli_invest_plan.gd")
const HUNGRY := 30.0
const TIRED := 35.0

## 전략이 들고 있는 작은 기억(시작 때 setup이 비운다). 규칙이 아니라 전략의 습관이다.
## 잠 간격 14시간은 core(SleepGap)가 지킨다. 전략은 막히면 쉬거나 기다릴 뿐 규칙을 우회하지 않는다.
const TRAIN_MAX := 12   ## 조건을 열려고 하는 훈련 횟수의 상한
static var allowed_jobs: Array = []   ## 비어 있으면 모든 공고
static var risky := false   ## 참이면 '끝나면 쓰러져' 근무도 고른다(무리한 근무 반복 측정, --risky). 기본은 피한다


## focus: 첫 일터를 정하면 그 일터의 공고만 한다(단골 수당 노림). spread: 근무 횟수가 가장 적은 일터의 공고를 먼저 한다(여러 곳 돌기). 둘 다 나머지는 basic과 같다.
## 시작할 때 한 번 하는 준비(무료, 시간 없음).
static func setup(name: String, s: GameState) -> void:
	allowed_jobs = rec_jobs(str(s.char_id)) if name == "rec" else []
	if name == "goal_first":
		var h := cheapest_monthly()
		if not h.is_empty():
			s.goal_house = str(h["id"])


## 추천 일자리와 같은 직군·같은 보수의 공고들(Codex 표의 '추천 근무 1회 급여' 계산과 맞추기 위해).
static func rec_jobs(char_id: String) -> Array:
	var base := Db.job(str(Db.character(char_id).get("rec_job", "")))
	var out: Array = []
	for j: Dictionary in Db.jobs():
		if j["career"] == base["career"] and int(j["pay"]) == int(base["pay"]):
			out.append(j["id"])
	return out


## 실행이 끝난 뒤 불러 주는 곳(지금은 기억할 것이 없다).
static func note(_spec: Dictionary, _res: Dictionary, _s: GameState) -> void:
	pass


static func cheapest_monthly() -> Dictionary:
	var best: Dictionary = {}
	for h: Dictionary in Db.houses():
		if h.get("deposit") == null:
			continue
		if best.is_empty() or int(h["deposit"]) < int(best["deposit"]):
			best = h
	return best


static func _ok(s: GameState, spec: Dictionary) -> bool:
	return bool(Actions.preview(s, spec).get("ok", false))


static func _first_ok(s: GameState, specs: Array) -> Dictionary:
	for sp: Dictionary in specs:
		if _ok(s, sp):
			return sp
	return {}


## 먹기: 집이 있으면 집밥, 안 되면 무료 급식(가야 하면 공원으로 가는 이동은 행동이 알아서 붙인다).
static func meal(s: GameState, bench_only: bool) -> Dictionary:
	var specs: Array = []
	if not bench_only and s.home != "bench":
		specs.append({"t": "act", "id": "home_rice"})
	specs.append({"t": "act", "id": "free_meal"})
	return _first_ok(s, specs)


## 자기: 거처의 잠 8시간(벤치면 벤치 잠). 간격 때문에 막히면 {}.
static func sleep_spec(s: GameState, _bench_only: bool) -> Dictionary:
	return _first_ok(s, [{"t": "act", "id": "sleep"}])


## 기다리기가 없으니 시간을 보내는 마지막 수단: 공원과 거처 사이를 오간다(무료, 체력 0, 포만감만 시간대로 준다).
static func wait_spec(s: GameState) -> Dictionary:
	var to := "park" if s.location != "park" else Life.home_place(s)
	if to == s.location:
		to = "plaza"
	return _first_ok(s, [{"t": "move", "to": to}])


## 지쳤을 때 회복: 잔다.
static func recover(s: GameState, bench_only: bool) -> Dictionary:
	return sleep_spec(s, bench_only)


## 마지막 수단의 쉬기: 거처에서 쉬기 1시간(체력 30까지).
static func rest_spec(s: GameState, _bench_only: bool) -> Dictionary:
	return _first_ok(s, [{"t": "act", "id": "rest"}])


## 갈 수 있는 공고 중 (보수 ÷ 걸리는 전체 시간)이 가장 큰 것. 없으면 {}와 가장 좋은 막힌 공고를 함께 돌려준다.
static func best_job(s: GameState) -> Dictionary:
	var best: Dictionary = {}
	var oks: Array = []
	var best_rate := -1.0
	var blocked: Dictionary = {}
	var blocked_rate := -1.0
	var locked: Dictionary = {}
	var locked_rate := -1.0
	for j: Dictionary in Db.jobs():
		if not allowed_jobs.is_empty() and not allowed_jobs.has(j["id"]):
			continue
		var p := Actions.preview(s, {"t": "work", "id": j["id"]})
		if not p.has("work_start"):
			continue
		var hours := maxf(0.25, float(int(p["end"]) - s.clock) / 60.0)
		var rate := float(p["income"]) / hours
		if p.get("locked", false):
			if rate > locked_rate:   # 능력 조건이 모자라 못 하는 공고: 벌이가 좋으면 훈련으로 열 후보
				locked_rate = rate
				locked = {"job": j, "rate": rate}
		elif p["ok"] and (risky or not bool(p.get("collapse_warn", false))):
			oks.append({"spec": {"t": "work", "id": j["id"]}, "p": p, "rate": rate, "place": str(j["place"])})
			if rate > best_rate:
				best_rate = rate
				best = {"spec": {"t": "work", "id": j["id"]}, "p": p, "rate": rate}
		elif rate > blocked_rate:
			blocked_rate = rate
			blocked = {"spec": {"t": "work", "id": j["id"]}, "p": p}
	return {"best": best, "blocked": blocked, "locked": locked, "oks": oks}


## 잠긴 공고가 지금 고른 일보다 벌이가 좋고 12번 안에 열리면 훈련(공부·운동·취미)을 한다. 일 시작 전 비는 시간 안에 끝날 때만.
static func train_spec(s: GameState, r: Dictionary, bench_only: bool) -> Dictionary:
	var lk: Dictionary = r["locked"]
	if lk.is_empty() or bench_only or s.home == "bench" or s.hp < 60.0 or s.full < 40.0:
		return {}
	var best: Dictionary = r["best"]
	if not best.is_empty() and float(lk["rate"]) <= float(best["rate"]):
		return {}
	var n := JobNeed.nearest(s, lk["job"])
	if n.is_empty() or int(n["times"]) > TRAIN_MAX or str(n["act"]) == "":
		return {}
	var spec := {"t": "act", "id": str(n["act"])}
	var tp := Actions.preview(s, spec)
	if not tp.get("ok", false):
		return {}
	if not best.is_empty():
		var bp: Dictionary = best["p"]
		if int(tp["end"]) + int(bp["travel"]) > int(bp["work_start"]):
			return {}
	return spec


## spread: 지금 갈 수 있는 공고 중 근무 횟수가 가장 적은 일터, 같으면 시간당 보수가 큰 것.
static func _spread_pick(s: GameState, oks: Array) -> Dictionary:
	var pick: Dictionary = {}
	for o: Dictionary in oks:
		if pick.is_empty():
			pick = o
			continue
		var a := FirstMonth.count(s, str(o["place"]))
		var b := FirstMonth.count(s, str(pick["place"]))
		if a < b or (a == b and float(o["rate"]) > float(pick["rate"])):
			pick = o
	return pick


## 다음 행동. bench_only면 집·계약을 쓰지 않는다(벤치·무료 급식만).
static func next(name: String, s: GameState) -> Dictionary:
	var bench_only := name == "bench"
	if name == "life" and Ending.last_day(s):   # 7편: 마지막 24시간에는 끝 시각까지 보낸다(자연사까지 한 인생)
		return {"t": "life", "op": "pass"}
	if name == "home3" or name == "career3":   # 3편: 돈 결정(차·전세 이사·대출 매매·원금 갚기)을 먼저 본다
		var mp := CliMoneyPlan.pick(s)
		if not mp.is_empty():
			return mp
	if name == "shop" or name == "life":   # 5편: 개업비가 모이면 노점을 열고, 통장에 넘치는 돈은 꺼낸다
		var sp5 := CliShopPlan.pick(s)
		if not sp5.is_empty():
			return sp5
	if name == "people" or name == "life":   # 6편: 안부를 묻고, 이틀에 한 번 휴일 코스
		var bp := CliBondPlan.pick(s)
		if not bp.is_empty():
			return bp
	if name == "invest":   # 4편: 여유돈의 절반을 세 종목에 나눠 산다
		var ip := CliInvestPlan.pick(s)
		if not ip.is_empty():
			return ip
	# 1. 보증금이 모이면 가장 싼 월세 계약
	if not bench_only and s.contract.is_empty():
		var h := cheapest_monthly()
		if not h.is_empty() and s.cash >= int(h["deposit"]):
			var sp := {"t": "contract", "house": h["id"], "type": "monthly"}
			if _ok(s, sp):
				return sp
	# 2. 배고프면 식사
	if s.full < HUNGRY:
		var m := meal(s, bench_only)
		if not m.is_empty():
			return m
	# 3. 피곤하면 쉬거나 잔다(집 휴식 2시간 제한 안에서 먼저 쉬고, 한도가 차면 수면)
	if s.hp < TIRED:
		var z := recover(s, bench_only)
		if not z.is_empty():
			return z
	# 4. 정규직 길(career 전략): 지원·승진·정규직 근무 → 조건 훈련. 못 고르면 아래 알바 선택으로 간다
	if name == "career" or name == "career3" or name == "invest" or name == "shop" or name == "people" or name == "life":
		var cn := CliCareerPlan.next(s, bench_only, load("res://tools/cli_strategies.gd"))
		if not cn.is_empty():
			return cn
		if not Career.employed(s):
			var tg := CliCareerPlan.target(s)   # 알바는 목표 직군의 것을 우선(직군 경력 쌓기), 모두 막혔으면 아무 공고
			allowed_jobs = []
			for j: Dictionary in Db.jobs():
				if str(j["career"]) == str(tg["group"]):
					allowed_jobs.append(j["id"])
			if (best_job(s)["best"] as Dictionary).is_empty():
				allowed_jobs = []
	# 4. 시간당 보수가 가장 큰 일
	if name == "focus" and not s.month_first.is_empty():
		allowed_jobs = []
		for fj: Dictionary in FirstMonth.jobs_at(str(s.month_first["place"])):
			allowed_jobs.append(fj["id"])
	var r := best_job(s)
	if name == "spread" and not (r["oks"] as Array).is_empty():
		r["best"] = _spread_pick(s, r["oks"])
	var tr := train_spec(s, r, bench_only)
	if not tr.is_empty():
		return tr
	var best: Dictionary = r["best"]
	if not best.is_empty():
		var p: Dictionary = best["p"]
		var wait := int(p["wait"])
		if wait >= 240 and s.hp < 90.0:   # 대기가 길고 체력이 덜 찼으면 먼저 잔다
			var z2 := sleep_spec(s, bench_only)
			if not z2.is_empty():
				return z2
		return best["spec"]
	# 5. 일이 막혔으면 이유를 고친다(끝에 포만감이 모자람 → 식사, 체력이 모자람 → 잠·쉬기)
	var blocked: Dictionary = r["blocked"]
	if not blocked.is_empty():
		var bp: Dictionary = blocked["p"]
		if float(bp.get("full_raw", 0.0)) < 0.0:
			var m2 := meal(s, bench_only)
			if not m2.is_empty():
				return m2
		if float(bp.get("hp_raw", 0.0)) < 0.0:
			var z3 := recover(s, bench_only)
			if z3.is_empty():
				z3 = rest_spec(s, bench_only)
			if z3.is_empty():
				z3 = wait_spec(s)   # 쉴 방법이 다 막혔으면 오늘은 쉬는 날: 다음에 잘 수 있을 때까지 기다린다
			if not z3.is_empty():
				return z3
	return {}


## 전략이 못 골랐을 때 시간을 보내는 마지막 수단(잠 → 쉬기 → 오가기).
static func fallback(s: GameState, bench_only: bool) -> Dictionary:
	var z := sleep_spec(s, bench_only)
	if not z.is_empty():
		return z
	z = rest_spec(s, bench_only)
	if not z.is_empty():
		return z
	return wait_spec(s)
