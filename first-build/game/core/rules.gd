class_name Rules
extends RefCounted
## 게임 규칙 계산(숫자는 모두 data/numbers/, 장소는 data/world/). 상태 사전(Game.state)을 받아 계산만 하고 바꾸지 않는다.
## 바꾸는 쪽은 Acts(core/acts.gd).


static func start() -> Dictionary:
	return Data.dict("numbers/start")


static func body() -> Dictionary:
	return Data.dict("numbers/body")


static func world() -> Dictionary:
	return Data.dict("world/places")


## 데이터의 stage가 지금 판 안인가("1a" < "1b" < "2" ...). "never"는 늘 거짓.
static func stage_ok(stage: String) -> bool:
	if stage == "" :
		return true
	var order: Array = start().get("stage_order", [])
	var i := order.find(stage)
	return i >= 0 and i <= order.find(str(start().get("stage", "1a")))


static func job(id: String) -> Dictionary:
	var jobs: Dictionary = Data.dict("numbers/jobs").get("jobs", {})
	var j: Dictionary = jobs.get(id, {})
	return j


static func all_jobs() -> Array:
	var jobs: Dictionary = Data.dict("numbers/jobs").get("jobs", {})
	return jobs.keys()


static func food(id: String) -> Dictionary:
	var menus: Dictionary = Data.dict("numbers/food").get("menus", {})
	var m: Dictionary = menus.get(id, {})
	return m


static func all_food() -> Array:
	var menus: Dictionary = Data.dict("numbers/food").get("menus", {})
	return menus.keys()


static func district(id: String) -> Dictionary:
	var ds: Dictionary = world().get("districts", {})
	var d: Dictionary = ds.get(id, {})
	return d


static func district_name(id: String) -> String:
	return str(district(id).get("name", id))


static func art_path(key: String) -> String:
	var arts: Dictionary = world().get("art", {})
	return str(arts.get(key, ""))


static func home(st: Dictionary) -> String:
	return str(st.get("home", start().get("home_district", "npc_alley")))


static func at_home(st: Dictionary) -> bool:
	return str(st.get("district", "")) == home(st) and bool((st.get("flags", {}) as Dictionary).get("day1_roomed", false))


# ---- 체력 ----

static func energy_max(_st: Dictionary) -> float:
	return float(body().get("energy_max", 100))


## 지난 계산 뒤 흐른 시간까지 넣은 지금 체력(상태는 안 바꿈).
static func energy_now(st: Dictionary, now: float) -> float:
	var last := float(st.get("energy_at", now))
	var gain := float(body().get("regen_per_hour", 4)) * maxf(0.0, now - last) / 3600.0
	return minf(energy_max(st), float(st.get("energy", 0)) + gain)


## 체력이 다 차는 시각. 이미 가득이면 0.
static func full_at(st: Dictionary, now: float) -> float:
	var missing := energy_max(st) - energy_now(st, now)
	if missing <= 0.01:
		return 0.0
	return now + missing / maxf(0.01, float(body().get("regen_per_hour", 4))) * 3600.0


## 다시 잘 수 있을 때까지 남은 초(0이면 지금 잘 수 있음).
static func sleep_wait(st: Dictionary, now: float) -> float:
	return maxf(0.0, float(st.get("sleep_ready_at", 0)) - now)


static func blocked_wait(st: Dictionary, now: float) -> float:
	return maxf(0.0, float(st.get("blocked_until", 0)) - now)


# ---- 돈 ----

## 알바 한 번 수입 = 기본 x 날씨 x 계절 (스트레스 70 이상 x0.9), round_to 단위.
static func pay(id: String, weather: String, season: String, st: Dictionary = {}) -> int:
	var j := job(id)
	if j.is_empty():
		return 0
	var wm: Dictionary = j.get("weather", {})
	var sm: Dictionary = j.get("season", {})
	var raw := float(j.get("base", 0)) * float(wm.get(weather, 1.0)) * float(sm.get(season, 1.0))
	if int(st.get("stress", 0)) >= int(body().get("high_stress", 70)):
		raw *= float(body().get("high_stress_pay_factor", 1.0))
	var unit := maxi(1, int(Data.dict("numbers/jobs").get("round_to", 1)))
	return int(round(raw / unit)) * unit


static func sleep_gain(st: Dictionary) -> Dictionary:
	var rooms: Dictionary = body().get("sleep", {})
	var r: Dictionary = rooms.get(str(st.get("room", "jjokbang")), {})
	var e := float(r.get("energy", 0))
	if int(st.get("stress", 0)) >= int(body().get("high_stress", 70)):
		e *= float(body().get("high_stress_sleep_factor", 1.0))
	return {"energy": int(round(e)), "stress": int(r.get("stress", 0)), "hunger": int(body().get("sleep_hunger", 0))}


# ---- 이곳에서 할 수 있는 것 ----

## 지금 구역의 행동 아이디(판·플래그로 거름).
static func actions_here(st: Dictionary) -> Array:
	var out: Array = []
	var flags: Dictionary = st.get("flags", {})
	for a in district(str(st.get("district", ""))).get("actions", []):
		var ad: Dictionary = a
		var id := str(ad.get("id", ""))
		if ad.has("needs_flag") and not flags.has(str(ad["needs_flag"])):
			continue
		var kind := id.get_slice(".", 0)
		var key := id.get_slice(".", 1)
		var stage := ""
		if kind == "job":
			stage = str(job(key).get("stage", ""))
		elif kind == "food":
			stage = str(food(key).get("stage", ""))
		if stage_ok(stage):
			out.append(id)
	return out


## 행동 미리 보기: {id, kind, key, name, energy, hunger, stress, money, ok, reason, collapse, credit}
## 바뀌는 양은 부호를 붙인 수(체력 −20이면 -20).
static func preview(id: String, st: Dictionary, weather: String, now: float) -> Dictionary:
	var kind := id.get_slice(".", 0)
	var key := id.get_slice(".", 1)
	var b := body()
	var e_now := energy_now(st, now)
	var p := {"id": id, "kind": kind, "key": key, "name": "", "energy": 0, "hunger": 0, "stress": 0, "money": 0,
		"ok": true, "reason": "", "collapse": false, "credit": false}
	var hungry := int(st.get("hunger", 0)) >= int(b.get("hungry", 70))
	match kind:
		"job":
			var j := job(key)
			p["name"] = str(j.get("name", key))
			p["energy"] = -int(j.get("energy", 0))
			p["hunger"] = int(j.get("hunger", 0))
			p["stress"] = int(j.get("stress", 0)) + (int(b.get("hungry_stress", 0)) if hungry else 0)
			p["money"] = pay(key, weather, Clock.season(now), st)
			p["collapse"] = e_now + float(p["energy"]) < 0.0   # 체력이 그 일의 값보다 적으면 "하면 쓰러져요"
			if e_now < 1.0:
				_no(p, Data.text("reason.no_energy"))
			elif int(st.get("hunger", 0)) >= int(b.get("starving", 90)):
				_no(p, Data.text("reason.starving"))
			elif blocked_wait(st, now) > 0.0:
				_no(p, Data.text("reason.blocked", {"time": Clock.span(blocked_wait(st, now))}))
		"food":
			var m := food(key)
			p["name"] = Data.text("action.food", {"name": str(m.get("name", key))})
			p["hunger"] = -int(m.get("hunger", 0))
			var bonus := not bool(m.get("bonus_daily", false)) or not (st.get("flags", {}) as Dictionary).has("food_bonus_today")
			p["stress"] = -int(m.get("stress", 0)) if bonus else 0
			p["money"] = -int(m.get("price", 0))
			if int(st.get("money", 0)) < int(m.get("price", 0)):
				if bool(m.get("credit", false)) and (st.get("flags", {}) as Dictionary).has("day1_roomed"):   # 사장님과 방을 튼 뒤로는 어디 살든 외상 밥(경제 검증 2026-12-15)
					p["credit"] = true
					p["name"] = Data.text("action.food_credit", {"name": str(m.get("name", key))})
				else:
					_no(p, Data.text("reason.no_money"))
		"sleep":
			var g := sleep_gain(st)
			p["name"] = Data.text("action.sleep")
			p["energy"] = mini(int(g["energy"]), int(ceil(energy_max(st) - e_now)))
			p["stress"] = int(g["stress"])
			p["hunger"] = int(g["hunger"])
			if sleep_wait(st, now) > 0.0:
				_no(p, Data.text("reason.sleep_wait", {"time": Clock.span(sleep_wait(st, now))}))
	return p


static func _no(p: Dictionary, why: String) -> void:
	p["ok"] = false
	p["reason"] = why


# ---- 이동 ----

static func steps(from: String, to: String) -> int:
	var dist: Dictionary = Data.dict("numbers/travel").get("distance", {})
	var row: Dictionary = dist.get(from, {})
	return int(row.get(to, 0))


## 탈것마다 미리 보기: [{vehicle, name, energy, hunger, stress, money, ok, reason, zero_home}]
static func travel_options(st: Dictionary, to: String, now: float) -> Array:
	var tr := Data.dict("numbers/travel")
	var vs: Dictionary = tr.get("vehicles", {})
	var n := steps(str(st.get("district", "")), to)
	var e_now := energy_now(st, now)
	var going_home := to == home(st)
	var hungry := int(st.get("hunger", 0)) >= int(body().get("hungry", 70))
	var out: Array = []
	for vid in tr.get("vehicle_order", []):
		var v: Dictionary = vs.get(str(vid), {})
		if bool(v.get("needs_car", false)) and str(st.get("car", "")) == "":
			continue   # 차가 없으면 줄 자체를 보이지 않는다
		var o := {"vehicle": str(vid), "name": str(v.get("name", vid)), "energy": 0, "hunger": 0, "stress": 0, "money": 0,
			"ok": true, "reason": "", "zero_home": false}
		match str(vid):
			"walk":
				o["energy"] = -int(v.get("energy_per_step", 0)) * n
				o["hunger"] = int(v.get("hunger_per_step", 0)) * n
			"subway":
				o["energy"] = -int(v.get("energy", 0))
				o["hunger"] = int(v.get("hunger", 0))
				o["stress"] = int(v.get("stress", 0))
				o["money"] = -int(v.get("money_long", 0) if n >= int(v.get("long_steps", 99)) else v.get("money", 0))
			"taxi":
				o["money"] = -(int(v.get("money", 0)) + int(v.get("money_per_step", 0)) * n)
			"car":
				o["money"] = -int(v.get("money_per_step", 0)) * n
		if int(o["energy"]) < 0 and hungry:
			o["stress"] = int(o["stress"]) + int(body().get("hungry_stress", 0))
		if bool(v.get("needs_car", false)) and str(st.get("car", "")) == "":
			_no(o, Data.text("reason.need_car"))
		elif int(st.get("money", 0)) < -int(o["money"]):
			_no(o, Data.text("reason.no_money"))
		elif e_now + float(o["energy"]) < 0.0:
			if going_home:
				o["zero_home"] = true   # 집으로 가는 길은 체력이 모자라도 된다(도착하면 0, 그냥 잠듦)
			else:
				_no(o, Data.text("reason.tired_walk"))
		out.append(o)
	return out
