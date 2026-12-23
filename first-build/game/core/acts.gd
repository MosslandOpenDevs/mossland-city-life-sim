class_name Acts
extends RefCounted
## 행동을 실제로 한다(일·밥·잠·이동·쓰러짐). 계산은 Rules, 상태는 Game(오토로드)에 쓴다.
## 돌려주는 사전: {ok, reason, kind, key, money, energy, hunger, stress, ...}. 화면 연출은 main이 이 값으로 한다.
## 쓰러짐처럼 뒤따르는 장면은 game.push_event로 쌓는다(main이 장면 뒤에 차례로 보인다).


## 장소 화면의 행동(job.X, food.X, sleep).
static func do_action(game, id: String) -> Dictionary:
	var st: Dictionary = game.state
	var now := Clock.now()
	var p := Rules.preview(id, st, game.weather(), now)
	if not bool(p["ok"]):
		return p
	var before := {"money": int(st.get("money", 0)), "energy": int(Rules.energy_now(st, now)), "hunger": int(st.get("hunger", 0)), "stress": int(st.get("stress", 0)), "owed": int(st.get("owed", 0))}
	match str(p["kind"]):
		"job":
			_job(game, p)
		"food":
			_food(game, p)
		"sleep":
			sleep(game)
	var after := {"money": int(st.get("money", 0)), "energy": int(Rules.energy_now(st, Clock.now())), "hunger": int(st.get("hunger", 0)), "stress": int(st.get("stress", 0)), "owed": int(st.get("owed", 0))}
	game.last_result = {"id": id, "kind": str(p["kind"]), "before": before, "after": after, "at": Time.get_ticks_msec(), "accident": bool(p.get("accident", false)), "collapse": bool(p.get("collapse", false))}   # 결과 카드 숫자 상자(저장 안 함)
	game.save_game()
	return p


static func _job(game, p: Dictionary) -> void:
	var key := str(p["key"])
	var j := Rules.job(key)
	var amount := int(p["money"])
	var acc: Dictionary = j.get("accident", {})
	if not acc.is_empty() and str(acc.get("weather", "")) == game.weather():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([game.today(), game.count("job_count")])
		if rng.randf() < float(acc.get("chance", 0.0)):
			amount = int(round(amount * float(acc.get("pay_factor", 1.0))))
			p["energy"] = int(p["energy"]) - int(acc.get("energy", 0))
			p["accident"] = true
	p["money"] = amount
	game.add_bar("energy", int(p["energy"]))
	game.add_bar("hunger", int(p["hunger"]))
	game.add_bar("stress", int(p["stress"]))
	game.add_count("job_" + key, 1)
	game.add_count("job_count", 1)
	game.add_count("job_count_today", 1)
	game.set_var("last_job", key)
	game.state["last_pay"] = amount
	game.add_money(amount, str(j.get("name", key)))
	p["repaid"] = _repay(game, amount)
	p["first_money"] = not game.has_flag("first_money")
	game.set_flag("first_money", true)   # 첫 돈 사건 카드는 원고(job_result_* 의 [삽입] event_first_money)가 낸다
	_check_collapse(game, bool(p["collapse"]))   # 모자란 체력으로 일함: 일은 끝나고 그 자리에서 쓰러짐(16번 4번)


## 수입이 들어오면 외상 장부부터 갚는다: 수입의 repay_ratio(최소 repay_min), 외상과 수입을 넘지 않게. 갚은 돈.
static func _repay(game, income: int) -> int:
	var owed := int(game.state.get("owed", 0))
	var bank := Data.dict("numbers/bank")
	var n := 0
	if owed > 0 and income > 0:
		n = mini(owed, mini(income, maxi(int(bank.get("repay_min", 0)), int(round(income * float(bank.get("repay_ratio", 0.0)))))))
		game.add_debt(-n, Data.text("money.repay"))
		game.add_money(-n, Data.text("money.repay"))
	game.state["repaid"] = n
	return n


static func _food(game, p: Dictionary) -> void:
	var key := str(p["key"])
	var m := Rules.food(key)
	var tag := str(m.get("tag", key))
	if bool(p["credit"]):
		game.add_debt(-int(p["money"]), str(m.get("name", key)))
		game.set_flag("meal_on_credit", true)
		game.set_flag("had_ledger", true)
	else:
		game.add_money(int(p["money"]), str(m.get("name", key)))
	game.add_bar("hunger", int(p["hunger"]))
	game.add_bar("stress", int(p["stress"]))
	if bool(m.get("bonus_daily", false)) and int(p["stress"]) != 0:
		game.set_flag("food_bonus_today", true)
	game.add_count("meal_" + key, 1)
	game.add_count("meal_count", 1)
	game.set_var("last_meal", tag)
	game.set_flag("chose_meal_" + tag, false)   # 옛 저장의 플래그 정리(밥 끝 장면은 2026-12-16부터 last_meal로 나뉨: meal_done_bread/gukbap)


## 잠: 집에서. 체력 +, 스트레스 −, 배고픔 +, 병 기운 판정, 다음 잠은 sleep_cooldown_hours 뒤.
static func sleep(game) -> Dictionary:
	var st: Dictionary = game.state
	var b := Rules.body()
	var g := Rules.sleep_gain(st)
	var before := Rules.energy_now(st, Clock.now())
	var stress := int(st.get("stress", 0))
	var sk: Dictionary = b.get("sick_on_sleep", {})
	if stress >= int(sk.get("very_high", 85)):
		game.add_bar("sick", int(sk.get("very_high_add", 0)))
	elif stress >= int(sk.get("high", 70)):
		game.add_bar("sick", int(sk.get("high_add", 0)))
	elif stress < int(sk.get("low", 40)) and int(st.get("sick", 0)) <= int(sk.get("self_heal_max", 5)):
		game.add_bar("sick", -int(sk.get("low_sub", 0)))
	game.add_bar("energy", int(g["energy"]))
	game.add_bar("stress", int(g["stress"]))
	game.add_bar("hunger", int(g["hunger"]))
	st["sleep_ready_at"] = Clock.now() + float(b.get("sleep_cooldown_hours", 8)) * 3600.0
	game.add_count("sleep_count", 1)
	var gained := int(round(Rules.energy_now(st, Clock.now()) - before))
	st["last_sleep_energy"] = gained
	return {"ok": true, "kind": "sleep", "energy": gained,
		"stress": int(g["stress"]), "hunger": int(g["hunger"]), "hours": int(b.get("sleep_cooldown_hours", 8))}


## 이동. 돌려주는 사전에 arrived_zero(집에 체력 0으로 도착), slept(도착하자마자 잠듦).
## place: 동네 지도에서 고른 장소(동네 보기 -> [가기]). 비면 그 동의 들어서는 곳(Places.arrive_id).
static func travel(game, to: String, vehicle: String, place: String = "") -> Dictionary:
	var st: Dictionary = game.state
	var opt: Dictionary = {}
	for o in Rules.travel_options(st, to, Clock.now()):
		if str((o as Dictionary)["vehicle"]) == vehicle:
			opt = o
	if opt.is_empty() or not bool(opt["ok"]) or to == str(st.get("district", "")):
		return {"ok": false, "reason": str(opt.get("reason", Data.text("reason.here")))}
	game.add_bar("energy", int(opt["energy"]))
	game.add_bar("hunger", int(opt["hunger"]))
	game.add_bar("stress", int(opt["stress"]))
	if int(opt["money"]) != 0:
		game.add_money(int(opt["money"]), str(opt["name"]))
	var from := str(st.get("district", ""))
	st["district"] = to
	st["place"] = Places.arrive_id(to, st, place)
	game.add_count("travel_" + vehicle, 1)
	game.set_var("last_move", vehicle)
	var r := opt.duplicate()
	r["to"] = to
	r["from"] = from
	if Rules.at_home(st) and Rules.energy_now(st, Clock.now()) < 1.0:
		r["arrived_zero"] = true
		game.set_flag("home_zero", true)   # 원고 home_zero_sleep(1나)이 끈다
		if Rules.sleep_wait(st, Clock.now()) <= 0.0:
			r["slept"] = sleep(game)
	_check_collapse(game, false)
	game.save_game()
	game.traveled.emit(r)
	return r


## 쓰러짐: 모자란 체력으로 일함(overwork), 또는 스트레스 100. 체력 +10, 스트레스 +10(100이면 80으로), 병 기운 +1(+2),
## 1시간 동안 돈 버는 일 못 함. 잠 차례는 쓰지 않는다.
static func _check_collapse(game, overwork: bool) -> void:
	var st: Dictionary = game.state
	var from_stress := int(st.get("stress", 0)) >= 100
	if not overwork and not from_stress:
		return
	var c: Dictionary = Rules.body().get("collapse", {})
	game.add_bar("energy", int(c.get("energy", 10)))
	if from_stress:
		st["stress"] = int(c.get("stress100_to", 80))
		game.add_bar("sick", int(c.get("stress100_sick", 2)))
	else:
		game.add_bar("stress", int(c.get("stress", 10)))
		game.add_bar("sick", int(c.get("sick", 1)))
	st["blocked_until"] = Clock.now() + float(c.get("block_hours", 1)) * 3600.0
	game.set_flag("collapsed_now", true)   # 원고 collapse_outside가 끄고 collapse_count를 센다(대체 카드면 main이)
	game.set_var("collapse_reason", "stress" if from_stress else "overwork")
	game.push_event({"hook": "after.collapse", "fallback": "collapse", "shake": true})


## 가방 물건 쓰기(지금은 먹기만). {ok, reason, name, hunger}
static func use_item(game, id: String) -> Dictionary:
	var it: Dictionary = (Data.dict("world/items").get("items", {}) as Dictionary).get(id, {})
	if it.is_empty() or str(it.get("use", "")) != "eat" or game.item_count(id) <= 0:
		return {"ok": false, "reason": ""}
	var h := int(it.get("hunger", 0))
	game.add_bar("hunger", -h)
	game.add_bar("stress", -int(it.get("stress", 0)))
	game.add_item(id, -1)
	game.save_game()
	return {"ok": true, "name": str(it.get("name", id)), "hunger": h}


## 동네 안 장소 사이 걷기(기획 18번 3번: 체력·돈·배고픔·스트레스 0). 닫힌 곳·지금 자리면 못 감.
static func walk_to(game, pid: String) -> Dictionary:
	var st: Dictionary = game.state
	var p := Places.find(str(st.get("district", "")), pid)
	if p.is_empty() or not Places.is_open(p, st):
		return {"ok": false, "reason": Data.text("town.closed")}
	if pid == Places.current_id(st):
		return {"ok": false, "reason": Data.text("reason.here")}
	st["place"] = pid
	game.save_game()
	return {"ok": true, "to": pid, "name": str(p.get("name", ""))}
