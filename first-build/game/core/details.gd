class_name Details
extends RefCounted
## 세부 카드 내용(기획 19번 1번 표): 돈·시간·몸·소식 쪽. 행동·장소·사람 쪽은 DetailsAct.
## 돌려주는 사전은 DetailCard.open의 spec. 값은 모두 저장 값·수치 파일에서 셈하고, 지어낸 숫자는 넣지 않는다.
## 원고 글(press-texts.md -> text/press_ko.json)이 없는 줄은 빈 줄이라 숨는다(Data.maybe).


static func t(key: String, vals: Dictionary = {}) -> String:
	return Data.text(key, vals)


static func row(name: String, value: String, more: Dictionary = {}, color: String = "text") -> Dictionary:
	return {"name": name, "value": value, "more": more, "color": color}


static func signed(n: int) -> String:
	return ("+" if n > 0 else (Fmt.MINUS if n < 0 else "")) + Fmt.money(absi(n))


## 오늘(05시부터) 들어온 돈·나간 돈, 최근 n줄.
static func _today_flow(st: Dictionary) -> Dictionary:
	var start := Clock.day_start(Clock.today())
	var got := 0
	var spent := 0
	for e in st.get("log", []):
		var ed: Dictionary = e
		if float(ed.get("t", 0)) >= start:
			var n := int(ed.get("n", 0))
			if n > 0:
				got += n
			else:
				spent += -n
	return {"in": got, "out": spent}


static func _recent(book: Array, n: int) -> Array:
	var out: Array = []
	for i in range(book.size() - 1, maxi(-1, book.size() - 1 - n), -1):
		var e: Dictionary = book[i]
		out.append(row("%s · %s" % [Clock.hhmm(float(e.get("t", 0))), str(e.get("what", ""))], signed(int(e.get("n", 0)))))
	return out


static func wallet(st: Dictionary) -> Dictionary:
	var f := _today_flow(st)
	var rows: Array = [row(t("ui.card.today_in"), signed(int(f["in"]))), row(t("ui.card.today_out"), signed(-int(f["out"])))]
	rows.append_array(_recent(st.get("log", []), 3))
	var btns: Array = []
	if int(st.get("owed", 0)) > 0:
		btns.append({"text": t("ledger.title"), "cmd": {"open": "wallet"}})
	return {"tag": t("h2.bank"), "title": t("ui.card.wallet_title", {"balance": Fmt.money(int(st.get("money", 0)))}), "icon": "money",
		"rows": rows, "lines": [t("ui.card.wallet_note"), t("h2.credit_line", {"credit": int(st.get("credit", 0))})], "buttons": btns}


static func debt(st: Dictionary) -> Dictionary:
	var bank := Data.dict("numbers/bank")
	var rows: Array = [row(t("h2.debt"), Fmt.money(int(st.get("owed", 0))), {}, "warn")]
	rows.append_array(_recent(st.get("ledger", []), 3))
	return {"tag": t("h2.debt"), "title": t("ledger.owed", {"owed": Fmt.money(int(st.get("owed", 0)))}), "icon": "",   # 금빛 동전은 통장 카드만(QA 11: 뜻 불분명)
		"lines": [t("ui.card.debt_note"), t("ui.card.debt_rule", {"repay_pct": "%d%%" % int(round(float(bank.get("repay_ratio", 0.3)) * 100.0)), "repay_min": Fmt.money(int(bank.get("repay_min", 0)))}),
			t("ui.card.debt_credit")], "rows": rows, "buttons": [{"text": t("h2.ledger_all"), "cmd": {"open": "wallet"}}]}


static func settle(st: Dictionary) -> Dictionary:
	var bill := Days.weekly_bill(st)
	var room := str((Rules.world().get("rooms", {}) as Dictionary).get(str(st.get("room", "")), {}).get("name", ""))
	var short := int(bill["total"]) - int(st.get("money", 0))
	var left := Clock.next_boundary(Clock.now(), Days.settle_weekday()) - Clock.now()
	var rows: Array = [row(t("h2.rent", {"room": room}), Fmt.money(int(bill["rent"]))), row(t("h2.phone"), Fmt.money(int(bill["phone"]))),
		row(t("h2.total"), Fmt.money(int(bill["total"]))), row(t("h2.left"), Clock.span(left)),
		row(t("h2.can_pay"), t("ui.card.settle_ok") if short <= 0 else t("ui.card.settle_short", {"short": Fmt.money(short)}), {}, "text" if short <= 0 else "warn")]
	return {"tag": t("h2.settle_tag"), "title": t("h2.settle_title", {"total": Fmt.money(int(bill["total"]))}), "icon": "", "rows": rows,
		"lines": [t("ui.card.settle_when"), t("ui.card.settle_first") if int(st.get("settles", 0)) == 0 else "", t("ui.card.settle_short_note") if short > 0 else "", t("ui.card.settle_credit")]}


static func today(st: Dictionary) -> Dictionary:
	var now := Clock.now()
	var d := Clock.date_of(now)
	var sw := Rules.sleep_wait(st, now)
	var rows: Array = [row(t("h2.colony_day"), t("h2.nth_day", {"n": Game.day()})),
		row(t("h2.left"), Clock.span(Clock.next_boundary(now, Days.settle_weekday()) - now)),
		row(t("h2.sleep_turn"), t("ui.next_sleep_ready") if sw <= 0.0 else Clock.span(sw)),
		row(t("h2.weather"), t("weather." + Game.weather()), weather(st))]
	var mood := str(Game.city.get("mood", "")) if bool(Game.city.get("mood_ok", false)) else ""
	return {"tag": t("h2.today"), "title": t("top.date_long", {"m": d["month"], "d": d["day"], "wd": Clock.wd_name(now)}), "icon": "weather_" + Game.weather(),
		"lines": [t("ui.card.today_note"), t("board.today_mood", {"mood": mood}) if mood != "" else ""], "rows": rows,
		"buttons": [{"text": t("board.today"), "cmd": {"open": "today"}}]}


## 날씨: 일마다 오늘 배수, 계절, 폭풍 사고.
static func weather(st: Dictionary) -> Dictionary:
	var w := Game.weather()
	var season := Clock.season(Clock.now())
	var rows: Array = []
	var lines: Array = [t("ui.card.weather_default") if str(Game.city.get("source", "")) == "default" else t("ui.card.weather_from")]
	for id in Rules.all_jobs():
		var j := Rules.job(str(id))
		if not Rules.stage_ok(str(j.get("stage", ""))):
			continue
		var wm := float((j.get("weather", {}) as Dictionary).get(w, 1.0))
		var sm := float((j.get("season", {}) as Dictionary).get(season, 1.0))
		var v := "×%s" % _x(wm) if not is_equal_approx(wm, 1.0) or (j.get("weather", {}) as Dictionary).has(w) else t("ui.card.weather_none")
		if not is_equal_approx(sm, 1.0):
			v += "  " + t("h2.season_x", {"season": t("h2.season_" + season), "x": _x(sm)})
		rows.append(row(str(j.get("name", id)), v))
		var acc: Dictionary = j.get("accident", {})
		if not acc.is_empty() and str(acc.get("weather", "")) == w:
			lines.append(t("ui.card.storm_accident"))
	return {"tag": t("h2.weather"), "title": t("weather." + w), "icon": "weather_" + w, "lines": lines, "rows": rows}


static func _x(v: float) -> String:
	return str(snappedf(v, 0.01)).trim_suffix(".0")


## 이번 주(월요일 05시부터) 날마다 번 돈.
static func week(st: Dictionary) -> Dictionary:
	var now := Clock.now()
	var mon := Clock.next_boundary(now, Days.settle_weekday()) - 7.0 * 86400.0
	var by_day := {}
	var spent := 0
	var total := 0
	for e in st.get("log", []):
		var ed: Dictionary = e
		var tt := float(ed.get("t", 0))
		if tt < mon:
			continue
		var n := int(ed.get("n", 0))
		if n > 0:
			var k := Clock.day_key(tt)
			by_day[k] = int(by_day.get(k, 0)) + n
			total += n
		else:
			spent += -n
	var rows: Array = []
	for k in by_day:
		rows.append(row(Clock.short_date(Clock.day_start(int(k)) + 3600.0 * 6.0), "+" + Fmt.money(int(by_day[k]))))
	if rows.is_empty():
		rows.append(row(t("h2.week_in"), "0원"))
	rows.append(row(t("h2.week_out"), signed(-spent)))
	return {"tag": t("h2.week_in"), "title": "+" + Fmt.money(total), "icon": "", "rows": rows.slice(maxi(0, rows.size() - 6))}


static func week_total(st: Dictionary) -> int:
	var mon := Clock.next_boundary(Clock.now(), Days.settle_weekday()) - 7.0 * 86400.0
	var total := 0
	for e in st.get("log", []):
		if float((e as Dictionary).get("t", 0)) >= mon and int(e.get("n", 0)) > 0:
			total += int(e["n"])
	return total


## 막대 카드(체력·배고픔·스트레스·잠).
static func bar(st: Dictionary, key: String) -> Dictionary:
	var b := Rules.body()
	var now := Clock.now()
	match key:
		"energy":
			var e := int(Rules.energy_now(st, now))
			var full := Rules.full_at(st, now) - now
			return {"tag": t("h2.body"), "title": t("body.energy") + " %d" % e, "icon": "stamina",
				"rows": [row(t("h2.now"), "%d / %d" % [e, int(Rules.energy_max(st))]), row(t("h2.full_in"), Clock.span(full) if full > 0.0 else t("body.full")),
					row(t("h2.regen"), t("h2.per_hour", {"n": int(b.get("regen_per_hour", 4))}))],
				"lines": [t("h2.energy_rule")], "buttons": [{"text": t("h2.see_rest"), "cmd": {"grid": "rest"}}]}
		"hunger":
			return {"tag": t("h2.body"), "title": t("body.hunger") + " %d" % int(st.get("hunger", 0)), "icon": "meal",
				"rows": DetailsAct.near_food(st), "lines": [t("h2.hunger_rule", {"a": int(b.get("hungry", 70)), "b": int(b.get("starving", 90))})],
				"buttons": [{"text": t("h2.see_food"), "cmd": {"grid": "food"}}]}
		"stress":
			return {"tag": t("h2.body"), "title": t("body.stress") + " %d" % int(st.get("stress", 0)), "icon": "stress",
				"lines": [t("h2.stress_rule", {"a": int(b.get("high_stress", 70))}), t("h2.stress_ways")], "rows": [],
				"buttons": [{"text": t("h2.see_rest"), "cmd": {"grid": "rest"}}]}
	return DetailsAct.rest(st)


## 이번 주 목표: 정산 모으기(지금 목표는 하나뿐).
static func goal(st: Dictionary) -> Dictionary:
	var bill := Days.weekly_bill(st)
	var have := int(st.get("money", 0))
	var left := maxi(0, int(bill["total"]) - have)
	var pv := Rules.preview(str(Rules.district(str(st.get("district", ""))).get("resident_job", "job.stall")), st, Game.weather(), Clock.now())
	var n := int(ceil(float(left) / float(maxi(1, int(pv.get("money", 0)))))) if left > 0 else 0
	return {"tag": t("h2.goal_tag"), "title": t("h2.goal", {"total": Fmt.money(int(bill["total"]))}), "icon": "",   # 금빛 동전은 통장 카드만(QA 11: 뜻 불분명)
		"rows": [row(t("h2.now"), Fmt.money(have)), row(t("h2.left_money"), Fmt.money(left)),
			row(t("h2.need_jobs", {"job": str(pv.get("name", ""))}), t("h2.times", {"n": n}) if n > 0 else t("ui.card.settle_ok"))],
		"lines": [t("ui.card.settle_when"), t("ui.card.settle_first") if int(st.get("settles", 0)) == 0 else "", t("ui.card.settle_short_note")]}


## 오늘 일지: 오늘 한 일(장부 줄) 최대 6줄.
static func diary(st: Dictionary) -> Dictionary:
	var start := Clock.day_start(Clock.today())
	var rows: Array = []
	for e in st.get("log", []):
		if float((e as Dictionary).get("t", 0)) >= start:
			rows.append(row("%s · %s" % [Clock.hhmm(float(e["t"])), str(e.get("what", ""))], signed(int(e.get("n", 0)))))
	var f := _today_flow(st)
	var lines: Array = [t("ui.journal_empty")] if rows.is_empty() else [t("h2.diary_sum", {"in": Fmt.money(int(f["in"])), "out": Fmt.money(int(f["out"]))})]
	return {"tag": t("h2.diary"), "title": diary_short(st), "icon": "diary", "lines": lines, "rows": rows.slice(maxi(0, rows.size() - 6))}


static func diary_short(st: Dictionary) -> String:
	var dc: Dictionary = (st.get("day_counts", {}) as Dictionary).get(str(Game.today()), {})
	var parts: Array = []
	if int(dc.get("job_count", 0)) > 0:
		parts.append(t("h2.d_job", {"n": int(dc["job_count"])}))
	if int(dc.get("meal_count", 0)) > 0:
		parts.append(t("h2.d_meal", {"n": int(dc["meal_count"])}))
	return t("preview.sep").join(PackedStringArray(parts)) if not parts.is_empty() else t("h2.d_none")


## 도시 소식: 분위기, 구역 소식 두 줄, 받은 시각(못 받았으면 신호 늦음).
static func news() -> Dictionary:
	var c: Dictionary = Game.city
	var lines: Array = []
	if bool(c.get("mood_ok", false)):
		lines.append(t("board.today_mood", {"mood": str(c.get("mood", ""))}))
	var rows: Array = []
	for n in c.get("news", []):
		rows.append(row(str((n as Dictionary).get("source", "")), str(n.get("title", ""))))
	if rows.is_empty():
		lines.append(t("board.today_quiet"))
	var at := Clock.iso_to_unix(str(c.get("generated_at", ""))) if str(c.get("generated_at", "")) != "" else 0.0
	if at > 0.0 and Clock.real_now() - at > 3.0 * 3600.0:
		lines.append(t("ui.card.signal_late", {"h": int((Clock.real_now() - at) / 3600.0)}))
	elif at > 0.0:
		lines.append(t("h2.got_at", {"ago": Clock.ago_text(at)}))
	lines.append(t("ui.card.news_default") if str(c.get("source", "")) == "default" else t("ui.card.news_source"))
	return {"tag": t("h2.news"), "title": t("h2.news_title"), "icon": "notice", "lines": lines, "rows": rows}


static func news_line() -> String:
	var ns: Array = Game.city.get("news", [])
	if not ns.is_empty():
		return "%s · %s" % [str((ns[0] as Dictionary).get("source", "")), str(ns[0].get("title", ""))]
	if bool(Game.city.get("mood_ok", false)):
		return str(Game.city.get("mood", ""))
	return t("home.news_empty")
