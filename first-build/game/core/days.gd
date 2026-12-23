class_name Days
extends RefCounted
## 시간 흐름(16번 3번). 흐른 시간만큼 체력을 채우고, 지나간 오전 5시를 차례로 처리한다:
## 하루 초기화(hooks.json daily_reset), 월요일 정산(집세·통신비, 모자라면 외상 장부). 끝에 오늘 아침 알림.
## 한 시간 넘게 비웠다 돌아오면 그동안 일을 game.away에 묶는다(원고 welcome_back). 결석을 벌하지 않는다.

const AWAY_SEC := 3600.0


## 넘긴 날 수.
static func catch_up(game) -> int:
	var st: Dictionary = game.state
	if st.is_empty():
		return 0
	var now := Clock.now()
	st["energy"] = Rules.energy_now(st, now)
	st["energy_at"] = now
	var gap := now - float(st.get("last_active", now))
	st["last_active"] = now
	if gap >= AWAY_SEC:
		var a: Dictionary = game.away
		a["hours"] = int(a.get("hours", 0)) + int(gap / 3600.0)
	var t: int = game.today()
	var last := int(st.get("last_day", t))
	if t <= last:
		return 0
	st["yesterday"] = _yesterday_of(st, last)
	for d in range(last + 1, t + 1):
		_daily_reset(game)
		if Clock.weekday(d) == settle_weekday():
			settle(game, d)
	st["last_day"] = t
	_prune_days(st, t)
	game.note_weather()
	_morning_notices(game)
	return t - last


static func settle_weekday() -> int:
	return int(Clock.cfg().get("settle_weekday", 1))


## 다음 정산까지 남은 날(오늘이 정산일이면 7).
static func days_to_settle(today: int) -> int:
	var n := (settle_weekday() - Clock.weekday(today) + 7) % 7
	return 7 if n == 0 else n


## 첫 정산 일할 몫(이주한 날부터 정산일까지 / 7). 첫 정산이 아니면 1.
static func first_share(st: Dictionary, settle_day: int) -> float:
	if int(st.get("settles", 0)) > 0:
		return 1.0
	return clampf(float(settle_day - int(st.get("start_day", settle_day))) / 7.0, 0.0, 1.0)


## 한 주 집세·통신비(일할 share를 곱하고 round_to로 반올림). share가 음수면 다음 정산 몫(첫 정산은 일할)으로 셈한다.
static func weekly_bill(st: Dictionary, share: float = -1.0) -> Dictionary:
	if share < 0.0:
		var today := Clock.today()
		share = first_share(st, today + days_to_settle(today))
	var bank := Data.dict("numbers/bank")
	var rents: Dictionary = bank.get("rent_week", {})
	var unit := maxi(1, int(bank.get("round_to", 100)))
	var rent := int(round(float(rents.get(str(st.get("room", "jjokbang")), 0)) * share / unit)) * unit
	var phone := int(round(float(bank.get("phone_week", 0)) * share / unit)) * unit
	return {"rent": rent, "phone": phone, "total": rent + phone}


## 정산(그 날 오전 5시). 첫 정산은 이주한 날부터 일할. 모자라면 외상 장부(단칸방에 사는 동안). 다 내면 신용 +.
static func settle(game, day_key: int) -> void:
	var st: Dictionary = game.state
	var bank := Data.dict("numbers/bank")
	var share := first_share(st, day_key)
	var bill := weekly_bill(st, share)
	var total := int(bill["total"])
	var before := int(st.get("money", 0))
	var paid := mini(total, maxi(0, before))
	if paid > 0:
		game.add_money(-paid, Data.text("money.settle"))
	var short := total - paid
	if short > 0 and (bank.get("ledger_rooms", []) as Array).has(str(st.get("room", ""))):
		game.add_debt(short, Data.text("ledger.settle_short"))   # 단칸방에 사는 동안은 사장님 외상 장부
		game.set_flag("had_ledger", true)
	elif short > 0:
		st["arrears"] = int(st.get("arrears", 0)) + short   # 밀린 돈(연체 규칙은 3나)
	else:
		st["credit"] = mini(int(bank.get("credit_max", 1000)), int(st.get("credit", bank.get("credit_start", 600))) + int(bank.get("credit_settle_paid", 0)))
	st["settles"] = int(st.get("settles", 0)) + 1
	bill["short"] = short
	bill["before"] = before
	bill["day"] = day_key
	st["settle"] = bill
	game.set_flag("settle_ready", true)   # 원고 event_first_settle / noti_settle_weekly가 끈다
	var a: Dictionary = game.away
	if not a.is_empty():
		a["settles"] = int(a.get("settles", 0)) + 1
		a["total"] = int(a.get("total", 0)) + total
		a["owed"] = int(a.get("owed", 0)) + short
	game.notify(Data.text("notice.settle", {"rent": Fmt.money(int(bill["rent"])), "phone": Fmt.money(int(bill["phone"])), "money": Fmt.money(int(st.get("money", 0)))}),
		{"ledger": true} if short > 0 else {}, true)


static func _morning_notices(game) -> void:
	var now := Clock.now()
	var d := Clock.date_of(now)
	game.notify(Data.text("notice.new_day", {"m": d["month"], "d": d["day"], "wd": Clock.wd_name(now)}), {}, true)
	game.notify(Data.text("notice.morning_weather", {"weather": Data.text("weather." + str(game.weather()))}), {}, true)
	var city: Dictionary = game.city
	if bool(city.get("mood_ok", false)):
		game.notify(Data.text("notice.morning_mood", {"mood": str(city.get("mood", ""))}), {}, true)
	for item in city.get("news", []):
		var it: Dictionary = item
		game.notify(Data.text("notice.morning_news", {"title": str(it.get("title", "")), "src": str(it.get("source", ""))}), {}, true)
	if days_to_settle(int(game.today())) == 1:   # 정산 전날 한 번(16번 3번)
		game.notify(Data.text("notice.settle_tomorrow", {"total": Fmt.money(int(weekly_bill(game.state)["total"]))}), {}, true)


## 어제(마지막으로 접속한 날) 가장 많이 한 알바(같으면 마지막에 한 알바), 알바 횟수, 날씨.
static func _yesterday_of(st: Dictionary, day_key: int) -> Dictionary:
	var dc: Dictionary = st.get("day_counts", {})
	var counts: Dictionary = dc.get(str(day_key), {})
	var last_job := str((st.get("vars", {}) as Dictionary).get("last_job", ""))
	var best := ""
	var best_n := 0
	for id in Rules.all_jobs():
		var n := int(counts.get("job_" + str(id), 0))
		if n > best_n or (n == best_n and n > 0 and str(id) == last_job):
			best = str(id)
			best_n = n
	var dw: Dictionary = st.get("day_weather", {})
	return {"job_id": best, "job_count": int(counts.get("job_count", 0)), "weather_id": str(dw.get(str(day_key), ""))}


static func _daily_reset(game) -> void:
	var reset: Dictionary = Data.dict("script/hooks").get("daily_reset", {})
	for c in reset.get("counts", []):
		game.set_count(str(c), 0)
	for f in reset.get("flags", []):
		game.set_flag(str(f), false)
	var vars: Dictionary = game.state["vars"]
	for v in reset.get("vars", []):
		vars.erase(str(v))


static func _prune_days(st: Dictionary, t: int) -> void:
	for key in ["day_counts", "day_weather"]:
		var d: Dictionary = st[key]
		for k in d.keys():
			if int(k) < t - 7:
				d.erase(k)
