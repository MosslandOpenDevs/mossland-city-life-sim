class_name Facts
extends RefCounted
## 대본이 보는 값 네 묶음을 만든다(data/README.md 빈칸 목록).
##   values: 조건용 값(day, weather_id, stamina, hunger, stress, money, owed, repaid, player_age, zone, 횟수, var, yesterday_* ...)
##   이름은 원고(design/script/first-version/scenes.md 0-1번)를 따른다. 코드 안 이름과 다른 것: 체력 energy = 원고 stamina, 구역 district = 원고 zone.
##   flags:  플래그
##   nums:   {수치.이름} (pay.stall, price.bread3, act.job.energy, rent.week ...) - 숫자
##   texts:  글에 끼울 값({weather}, {balance}, {player.name}, {last.pay} ...) - 이미 화면 글 모양

## 돈으로 끼우는 수치 이름의 머리(나머지는 숫자 그대로)
const MONEY_HEADS := ["pay.", "price.", "rent.", "last.pay", "fee.", "repaid", "settle.rent", "settle.phone", "settle.total", "settle.before", "away.total"]
const MONEY_TAILS := [".fare"]


static func build(game) -> Dictionary:
	var st: Dictionary = game.state
	var city: Dictionary = game.city
	var now := Clock.now()
	var counts: Dictionary = st.get("counts", {})
	var vars: Dictionary = st.get("vars", {})
	var y: Dictionary = st.get("yesterday", {})
	var player: Dictionary = st.get("player", {})
	var weather := str(city.get("weather", ""))
	var money := int(st.get("money", 0))
	var values := {
		"day": game.day() if not st.is_empty() else 1,
		"weather_id": weather,
		"energy": int(floor(Rules.energy_now(st, now))) if not st.is_empty() else 0,
		"stamina": int(floor(Rules.energy_now(st, now) + 0.001)) if not st.is_empty() else 0,   # 소수 끝(9.9999)으로 카드와 위 띠가 9·10으로 갈리지 않게
		"energy_max": int(Rules.energy_max(st)),
		"hunger": int(st.get("hunger", 0)),
		"stress": int(st.get("stress", 0)),
		"money": money, "balance": money,
		"owed": int(st.get("owed", 0)),
		"player_age": int(player.get("age", 25)),
		"district": str(st.get("district", "")),
		"zone": str(st.get("district", "")),
		"repaid": int(st.get("repaid", 0)),
		"at_home": Rules.at_home(st) if not st.is_empty() else false,
		"sleep_ready": Rules.sleep_wait(st, now) <= 0.0,
		"last_pay": int(st.get("last_pay", 0)),
		"market_ok": city.get("btc") != null,
		"mood_ok": bool(city.get("mood_ok", false)),
		"yesterday_job_id": str(y.get("job_id", "")),
		"yesterday_job_count": int(y.get("job_count", 0)),
		"yesterday_weather_id": str(y.get("weather_id", "")),
		"credit": int(st.get("credit", Data.dict("numbers/bank").get("credit_start", 600))),
		"settle_today": not st.is_empty() and Clock.weekday(game.today()) == Days.settle_weekday(),
		"news_1_ok": (city.get("news", []) as Array).size() >= 1,
		"news_2_ok": (city.get("news", []) as Array).size() >= 2,
	}
	# 돌아왔을 때 묶음(Days.catch_up이 채움, 원고 welcome_back)
	var away: Dictionary = game.away if game.get("away") != null else {}
	values["away_hours"] = int(away.get("hours", 0))
	values["away_settles"] = int(away.get("settles", 0))
	values["away_owed"] = int(away.get("owed", 0))
	if city.get("btc") != null:
		values["btc_pct"] = float(city["btc"])
	# 아직 한 번도 세지 않은 횟수·var도 조건에서 0·""으로 보이게(없는 값과 비교하면 거짓이라 "meal_count<=2"가 막힌다)
	for k in ["job_count", "job_count_today", "meal_count", "collapse_count", "sleep_count"]:
		values[k] = 0
	for id in Rules.all_jobs():
		values["job_" + str(id)] = 0
	for id in Rules.all_food():
		values["meal_" + str(id)] = 0
	for k in ["last_job", "last_meal", "last_move", "collapse_reason"]:
		values[k] = ""
	for k in counts:
		values[k] = int(counts[k])
	for k in vars:
		values[k] = str(vars[k])
	var nums := _nums(st, weather, now)
	_away_nums(game, nums)
	var texts := _texts(st, city, values, nums, now)
	return {"values": values, "flags": st.get("flags", {}), "bag": st.get("bag", {}), "nums": nums, "texts": texts}


static func _nums(st: Dictionary, weather: String, now: float) -> Dictionary:
	var season := Clock.season(now)
	var n := {}
	for id in Rules.all_jobs():
		var j := Rules.job(str(id))
		n["pay." + str(id)] = Rules.pay(str(id), weather, season, st)
		n["act.job." + str(id) + ".stamina"] = int(j.get("energy", 0))
		n["act.job." + str(id) + ".hunger"] = int(j.get("hunger", 0))
	var last := str((st.get("vars", {}) as Dictionary).get("last_job", "stall"))
	n["act.job.stamina"] = int(Rules.job(last).get("energy", 0))
	n["act.job.energy"] = n["act.job.stamina"]
	n["act.job.hunger"] = int(Rules.job(last).get("hunger", 0))
	for id in Rules.all_food():
		var m := Rules.food(str(id))
		n["price." + str(id)] = int(m.get("price", 0))
		n["food." + str(id) + ".hunger"] = int(m.get("hunger", 0))
	n["last.pay"] = int(st.get("last_pay", 0))
	n["repaid"] = int(st.get("repaid", 0))
	var g := Rules.sleep_gain(st) if not st.is_empty() else {}
	n["sleep.stamina"] = int(st.get("last_sleep_energy", g.get("energy", 0)))
	n["sleep.hours"] = int(Rules.body().get("sleep_cooldown_hours", 8))
	var bank := Data.dict("numbers/bank")
	var rents: Dictionary = bank.get("rent_week", {})
	n["rent.room"] = int(rents.get(str(st.get("room", "jjokbang")), 0))
	n["rent.week"] = n["rent.room"]
	n["fee.phone"] = int(bank.get("phone_week", 0))
	# 정산: 오늘 정산을 했으면 그 값, 아니면 다음 정산(한 주 치) 값
	var bill: Dictionary = st.get("settle", {})
	if bill.is_empty() or int(bill.get("day", -1)) != Clock.today():
		bill = Days.weekly_bill(st) if not st.is_empty() else {}
	n["settle.rent"] = int(bill.get("rent", 0))
	n["settle.phone"] = int(bill.get("phone", 0))
	n["settle.total"] = int(bill.get("total", 0))
	n["settle.before"] = int(bill.get("before", st.get("money", 0)))   # 정산 직전 통장(count_down 머리)
	n["settle.days_left"] = Days.days_to_settle(Clock.today())
	n["credit"] = int(st.get("credit", bank.get("credit_start", 600)))
	var rel := Data.dict("numbers/relations")
	var likes: Dictionary = rel.get("like", {})
	for k in likes:
		n["like." + str(k)] = int(likes[k])
	n["need.hunger_notice"] = int(rel.get("need_hunger_notice", 50))
	var col: Dictionary = Rules.body().get("collapse", {})
	n["collapse.stamina"] = int(col.get("energy", 10))
	n["collapse.hours"] = int(col.get("block_hours", 1))
	var vs: Dictionary = Data.dict("numbers/travel").get("vehicles", {})
	n["travel.walk.stamina"] = int((vs.get("walk", {}) as Dictionary).get("energy_per_step", 0))
	n["travel.subway.fare"] = int((vs.get("subway", {}) as Dictionary).get("money", 0))
	n["travel.taxi.fare"] = int((vs.get("taxi", {}) as Dictionary).get("money", 0)) + int((vs.get("taxi", {}) as Dictionary).get("money_per_step", 0))
	return n


## 돌아왔을 때 수치(away.settles, away.total)는 game.away에서.
static func _away_nums(game, n: Dictionary) -> void:
	var away: Dictionary = game.away if game.get("away") != null else {}
	n["away.settles"] = int(away.get("settles", 0))
	n["away.total"] = int(away.get("total", 0))


static func _texts(st: Dictionary, city: Dictionary, values: Dictionary, nums: Dictionary, now: float) -> Dictionary:
	var weather := str(values["weather_id"])
	var player: Dictionary = st.get("player", {})
	var t := {
		"weather": Data.text("weather." + weather) if weather != "" else "",
		"balance": Fmt.money(int(values["money"])),
		"money": Fmt.money(int(values["money"])),
		"owed": Fmt.money(int(values["owed"])),
		"player.name": str(player.get("name", Data.text("player.default_name"))),
		"player_name": str(player.get("name", Data.text("player.default_name"))),
		"player.age": str(player.get("age", 25)),
		"mood_text": str(city.get("mood", "")),
		"notice.full": Data.text("notice_full"),
		"district_name": Rules.district_name(str(values["district"])),
		"sleep.gap": Clock.span(float(nums["sleep.hours"]) * 3600.0),
		"meal.name": str(Rules.food(_meal_id(str(values.get("last_meal", "")))).get("name", "")),
		"energy_full_time": "",
		"sleep_ready_time": "",
		"ledger.share": "%d%%" % int(round(float(Data.dict("numbers/bank").get("repay_ratio", 0.3)) * 100.0)),
	}
	var news: Array = city.get("news", [])
	for i in 2:
		var it: Dictionary = news[i] if i < news.size() else {}
		t["news_%d" % (i + 1)] = str(it.get("title", ""))
		t["news_%d_src" % (i + 1)] = str(it.get("source", ""))
	if not st.is_empty():
		var full := Rules.full_at(st, now)
		t["energy_full_time"] = Clock.when_text(full) if full > 0.0 else ""
		var w := Rules.sleep_wait(st, now)
		t["sleep_ready_time"] = Clock.when_text(now + w) if w > 0.0 else ""
	for k in nums:
		if is_money(str(k)):
			t[k] = Fmt.money(int(nums[k]))
	return t


static func is_money(key: String) -> bool:
	for h in MONEY_HEADS:
		if key.begins_with(str(h)):
			return true
	for t in MONEY_TAILS:
		if key.ends_with(str(t)):
			return true
	return false


## 원고 last_meal(bread, gukbap 또는 메뉴 아이디) -> 메뉴 아이디.
static func _meal_id(tag: String) -> String:
	for id in Rules.all_food():
		if str(Rules.food(str(id)).get("tag", id)) == tag:
			return str(id)
	return tag
