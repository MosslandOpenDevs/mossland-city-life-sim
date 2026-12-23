class_name DetailsAct
extends RefCounted
## 세부 카드 내용(기획 19번 1-6~1-10, T1~T8, C1): 일·밥·쉬기·장소·사람·동네·구역. 행동 카드만 금빛 단추를 단다.
## 같은 대상은 어디서 눌러도 같은 카드(홈 격자, 동네 지도 할 일 줄, 휴대폰 앱).

const T := preload("res://core/details.gd")


## 행동이 어디서 되는가: 지금 장소/같은 동(공짜) {here:true}, 다른 동이면 {d}.
static func _where(st: Dictionary, id: String) -> Dictionary:
	if Rules.actions_here(st).has(id):
		var at := Places.of_action(st, id)
		var here := at == "" or at == Places.current_id(st)
		return {"here": true, "text": T.t("ui.card.here_free") if here else T.t("town.walk", {"place": str(Places.find(str(st.get("district", "")), at).get("name", ""))})}
	var d := _district_of(id)
	var cost := ""   # 걸어서 가는 값(체력·배고픔). 0이면 공짜
	for o in Rules.travel_options(st, d, Clock.now()):
		if str((o as Dictionary).get("vehicle", "")) == "walk":
			cost = ActionRow.preview_text(o)
	return {"here": false, "d": d, "text": T.t("apps.there", {"place": Rules.district_name(d), "n": Rules.steps(str(st.get("district", "")), d)}) + T.t("preview.sep") + T.t("ui.card.walk_cost", {"cost": cost if cost != "" else T.t("ui.card.walk_free")})}


static func _district_of(id: String) -> String:
	var key := id.get_slice(".", 1)
	return str(Rules.job(key).get("district", "")) if id.begins_with("job.") else str(Rules.food(key).get("district", ""))


static func _bar_row(name: String, now_v: int, delta: int) -> Dictionary:
	return T.row(name, "%d → %d" % [now_v, clampi(now_v + delta, 0, 100)])


## 일 카드(1-6).
static func job(st: Dictionary, id: String) -> Dictionary:
	var key := id.get_slice(".", 1)
	var j := Rules.job(key)
	var pv := Rules.preview(id, st, Game.weather(), Clock.now())
	var e := int(Rules.energy_now(st, Clock.now()))
	var wh := _where(st, id)
	var w := Game.weather()
	var season := Clock.season(Clock.now())
	var calc := "%s × %s %s × %s %s" % [UiStyle.short_money(int(j.get("base", 0))), T.t("weather." + w), T._x(float((j.get("weather", {}) as Dictionary).get(w, 1.0))),
		T.t("h2.season_" + season), T._x(float((j.get("season", {}) as Dictionary).get(season, 1.0)))]
	var rows: Array = [T.row(T.t("board.earn"), "+" + Fmt.money(int(pv["money"])), _pay_table(id)),
		_bar_row(T.t("body.energy"), e, int(pv["energy"])), _bar_row(T.t("body.hunger"), int(st.get("hunger", 0)), int(pv["hunger"])),
		_bar_row(T.t("body.stress"), int(st.get("stress", 0)), int(pv["stress"])), T.row(T.t("h2.where"), str(wh["text"])),
		T.row(T.t("h2.today_times"), T.t("h2.times_done", {"n": _today_n("job_" + key)}) if _today_n("job_" + key) > 0 else T.t("h2.times_none"))]
	var warn := str(pv.get("reason", "")) if not bool(pv["ok"]) else (T.t("ui.card.collapse_warn") if bool(pv["collapse"]) else "")
	var btn := {"text": T.t("h2.do"), "cmd": {"act": id}, "gold": true, "keep": true, "ok": bool(pv["ok"]), "reason": str(pv.get("reason", "")), "confirm": bool(pv["collapse"])}
	if not bool(wh["here"]):
		btn = {"text": T.t("h2.go_do"), "cmd": {"ride": str(wh["d"])}, "gold": true}
	return {"tag": T.t("h2.job_tag", {"place": _place_name(st, id)}), "title": str(j.get("name", key)), "icon": key, "warn": warn,
		"lines": [Data.maybe("info.job." + key), calc], "rows": rows, "buttons": [btn]}


static func _today_n(count_name: String) -> int:
	var dc: Dictionary = (Game.state.get("day_counts", {}) as Dictionary).get(str(Game.today()), {})
	return int(dc.get(count_name, 0))


static func _place_name(st: Dictionary, id: String) -> String:
	var at := Places.of_action(st, id)
	if at != "":
		return "%s %s" % [Rules.district_name(str(st.get("district", ""))), str(Places.find(str(st.get("district", "")), at).get("name", ""))]
	return Rules.district_name(_district_of(id))


## "버는 돈 ›": 날씨 다섯 가지 배수 표(어떤 날 어떤 일이 좋은지 배우는 자리).
static func _pay_table(id: String) -> Dictionary:
	var j := Rules.job(id.get_slice(".", 1))
	var rows: Array = []
	for w in ["clear", "cloudy", "foggy", "storm", "aurora"]:
		rows.append(T.row(T.t("weather." + w), "×" + T._x(float((j.get("weather", {}) as Dictionary).get(w, 1.0)))))
	return {"tag": T.t("ui.card.by_weather"), "title": str(j.get("name", "")), "rows": rows}


## 밥 카드(1-7).
static func food(st: Dictionary, id: String) -> Dictionary:
	var key := id.get_slice(".", 1)
	var m := Rules.food(key)
	var pv := Rules.preview(id, st, Game.weather(), Clock.now())
	var wh := _where(st, id)
	var bonus := T.t("ui.card.bonus_none")
	if int(m.get("stress", 0)) > 0:
		bonus = "%s %s%d" % [T.t("body.stress"), Fmt.MINUS, int(m["stress"])] + ((" · " + T.t("ui.card.bonus_daily")) if bool(m.get("bonus_daily", false)) else "")
	var rows: Array = [T.row(T.t("board.price"), Fmt.money(int(m.get("price", 0))) + ((" · " + T.t("h2.credit_ok")) if bool(pv.get("credit", false)) else "")),
		_bar_row(T.t("body.hunger"), int(st.get("hunger", 0)), int(pv["hunger"])), T.row(T.t("h2.bonus"), bonus),
		T.row(T.t("h2.where"), str(wh["text"])), T.row(T.t("ui.card.visit_count"), T.t("ui.card.visit_nth", {"n": Game.count("meal_" + key)}) if Game.count("meal_" + key) > 0 else T.t("ui.card.visit_none"))]
	var btn := {"text": T.t("board.eat_credit") if bool(pv.get("credit", false)) else T.t("board.eat"), "cmd": {"act": id}, "gold": true, "keep": true,
		"ok": bool(pv["ok"]), "reason": str(pv.get("reason", ""))}
	if not bool(wh["here"]):
		btn = {"text": T.t("h2.go_do"), "cmd": {"ride": str(wh["d"])}, "gold": true}
	return {"tag": T.t("h2.food_tag", {"place": _place_name(st, id)}), "title": str(m.get("name", key)), "icon": key,
		"warn": "" if bool(pv["ok"]) else str(pv.get("reason", "")), "lines": [Data.maybe("info.food." + key)], "rows": rows, "buttons": [btn]}


## 쉬기 카드(1-8).
static func rest(st: Dictionary) -> Dictionary:
	var pv := Rules.preview("sleep", st, Game.weather(), Clock.now())
	var g := Rules.sleep_gain(st)
	var e := int(Rules.energy_now(st, Clock.now()))
	var sw := Rules.sleep_wait(st, Clock.now())
	var room := str((Rules.world().get("rooms", {}) as Dictionary).get(str(st.get("room", "")), {}).get("name", ""))
	var roomed := (st.get("flags", {}) as Dictionary).has("day1_roomed")
	var gain := int(pv["energy"])   # 미리 보기와 같은 값(꽉 차면 그만큼만)
	var rows: Array = [T.row(T.t("body.energy"), "+%d  (%d → %d)" % [gain, e, mini(100, e + gain)]),
		T.row(T.t("body.stress"), "%s%d" % [Fmt.MINUS, absi(int(g["stress"]))] if int(g["stress"]) != 0 else "0"),
		T.row(T.t("body.hunger"), "+%d" % int(g["hunger"])),
		T.row(T.t("h2.sleep_turn"), T.t("ui.card.sleep_ready") if sw <= 0.0 else T.t("ui.card.sleep_wait", {"t": Clock.span(sw)})),
		T.row(T.t("h2.sleep_gap"), T.t("h2.hours", {"n": int(Rules.body().get("sleep_cooldown_hours", 8))}))]
	var here := Rules.actions_here(st).has("sleep")
	var btn := {"text": T.t("board.sleep"), "cmd": {"act": "sleep"}, "gold": true, "keep": true, "ok": bool(pv["ok"]) and roomed, "reason": str(pv.get("reason", ""))}
	if roomed and not here:
		btn = {"text": T.t("board.go_home_sleep"), "cmd": {"ride": Rules.home(st)}, "gold": true}
	var warn := str(pv.get("reason", "")) if roomed and not bool(pv["ok"]) else (T.t("ui.card.sleep_tired") if int(st.get("stress", 0)) >= int(Rules.body().get("high_stress", 70)) else "")
	return {"tag": T.t("h2.rest_tag", {"place": room if roomed else ""}), "title": T.t("board.sleep_card"), "icon": "rest", "warn": warn,
		"rows": rows, "buttons": [btn] if roomed else []}


## 배고픔 카드의 가까운 밥 셋.
static func near_food(st: Dictionary) -> Array:
	var out: Array = []
	for r in Menus.food_rows(st, Game.weather()).slice(0, 3):
		out.append(T.row(str((r as Dictionary).get("title", "")), str(r.get("sub", ""))))
	return out


## 장소 카드(H10, T3, T4). docked면 [가기] 금빛(지도), 아니면 [동네 지도에서 보기].
static func place(st: Dictionary, d_id: String, pid: String, docked: bool = false) -> Dictionary:
	var p := Places.find(d_id, pid)
	var mine := d_id == str(st.get("district", ""))
	var here := mine and pid == Places.current_id(st)
	if p.is_empty():
		var d := Rules.district(d_id)
		return {"tag": Rules.district_name(d_id), "title": str(d.get("spot", "")), "lines": [Data.maybe("info.town." + d_id)], "rows": []}
	if not Places.is_open(p, st):
		return {"tag": T.t("h2.place_tag", {"town": Rules.district_name(d_id), "kind": str(p.get("kind", ""))}), "title": str(p.get("name", pid)), "icon": "lock",
			"lines": [T.t("town.closed"), str(p.get("teaser", ""))], "rows": []}
	var rows: Array = []
	for a in p.get("actions", []):
		var aid := str((a as Dictionary).get("id", ""))
		if a.has("needs_flag") and not (st.get("flags", {}) as Dictionary).has(str(a["needs_flag"])):
			continue
		var pv := Rules.preview(aid, st, Game.weather(), Clock.now())
		var sub := ActionRow.preview_text({"money": pv.get("money", 0), "energy": pv.get("energy", 0)} if aid.begins_with("job.") else ({"energy": pv.get("energy", 0)} if aid == "sleep" else {"money": pv.get("money", 0), "hunger": pv.get("hunger", 0)}))
		rows.append(T.row(_act_name(aid), sub, card_for(st, aid)))
	var who := str(p.get("resident", ""))
	if who != "":
		rows.append(T.row(T.t("h2.who_here"), str(ScriptDB.speaker(who).get("name", who)), person(st, who)))
	var btns: Array = []
	if docked:
		var go := PagesTown._go(st, d_id, pid, mine)
		if not here and not go.get("cmd", {}).is_empty():
			btns.append({"text": str(go["text"]), "cmd": go["cmd"], "gold": true, "ok": bool(go.get("ok", true)), "reason": str(go.get("reason", ""))})
	elif mine:
		btns.append({"text": T.t("ui.card.see_on_map"), "cmd": {"open": "map"}})
	var sub_l := [str(p.get("kind", ""))]
	if str(p.get("hours_note", "")) != "":
		sub_l.append(str(p["hours_note"]))
	return {"tag": (T.t("ui.card.here_now") + " · " if here else "") + T.t("preview.sep").join(PackedStringArray(sub_l)), "title": str(p.get("name", pid)),
		"face": who, "lines": [Data.maybe("info.place." + pid)], "rows": rows.slice(0, 6), "buttons": btns}


static func _act_name(id: String) -> String:
	var key := id.get_slice(".", 1)
	if id.begins_with("job."):
		return str(Rules.job(key).get("name", key))
	if id.begins_with("food."):
		return str(Rules.food(key).get("name", key))
	return T.t("board.sleep_card")


static func card_for(st: Dictionary, id: String) -> Dictionary:
	if id.begins_with("job."):
		return job(st, id)
	if id.begins_with("food."):
		return food(st, id)
	return rest(st)


## 인물 카드(1-10). 호감 숫자는 보이지 않는다(같이 한 일 사실 줄로).
static func person(st: Dictionary, who: String) -> Dictionary:
	var sp := ScriptDB.speaker(who)
	var at := _home_of(who)
	var rows: Array = []
	var jl := str(sp.get("job_line", ""))
	if jl != "":
		rows.append(T.row(T.t("ui.card.person_job"), jl))
	var seen: Dictionary = st.get("seen", {})
	var first := str(sp.get("first_scene", ""))
	if first != "" and seen.has(first):
		var v: Variant = seen[first]
		var tt := float((v as Dictionary).get("first", 0.0)) if v is Dictionary else 0.0
		if tt > 1000.0:
			rows.append(T.row(T.t("ui.card.person_first_met"), Clock.short_date(tt)))
	var together: Array = []
	for c in sp.get("together", []):
		var n := Game.count(str((c as Dictionary).get("count", "")))
		if n > 0:
			together.append(T.t("h2.together", {"what": str(c.get("name", "")), "n": n}))
	rows.append(T.row(T.t("ui.card.person_together"), " · ".join(PackedStringArray(together)) if not together.is_empty() else T.t("ui.card.person_none")))
	if who == "boss" and int(st.get("owed", 0)) > 0:
		rows.append(T.row(T.t("ui.card.person_debt"), Fmt.money(int(st["owed"])), {}, "warn"))
	var now_line := Barks.pick(who)
	var mine := str(at.get("d", "")) == str(st.get("district", ""))
	var btn := {"text": T.t("ui.card.talk"), "cmd": {"talk": who}} if mine else {"text": T.t("ui.card.go_there"), "cmd": {"ride": str(at.get("d", ""))}}
	var mark := T.t("h2.interest") if Barks.marked(who, now_line) == "interest" else ""   # 박오마이갓: 이름 옆 "이해관계 있음"
	return {"tag": T.t("h2.person_tag", {"place": str(at.get("name", ""))}), "title": str(sp.get("name", who)) + (" · " + mark if mark != "" else ""), "face": who,
		"lines": [(T.t("ui.card.person_now") + " · \"" + now_line + "\"") if now_line != "" else ""], "rows": rows,
		"buttons": [btn] if str(at.get("d", "")) != "" else []}


static func _home_of(who: String) -> Dictionary:
	var ds: Dictionary = Rules.world().get("districts", {})
	for d_id in ds:
		for p in (ds[d_id] as Dictionary).get("places", []):
			if str((p as Dictionary).get("resident", "")) == who:
				return {"d": str(d_id), "name": "%s %s" % [Rules.district_name(str(d_id)), str(p.get("name", ""))]}
		if str((ds[d_id] as Dictionary).get("resident", "")) == who:
			return {"d": str(d_id), "name": Rules.district_name(str(d_id))}
	return {}


## 동네 카드(T1).
static func town(st: Dictionary, d_id: String) -> Dictionary:
	var open := 0
	var shut := 0
	var jobs := 0
	var foods := 0
	for p in Places.list(d_id):
		if Places.is_open(p, st):
			open += 1
			for a in (p as Dictionary).get("actions", []):
				jobs += 1 if str(a.get("id", "")).begins_with("job.") else 0
				foods += 1 if str(a.get("id", "")).begins_with("food.") else 0
		else:
			shut += 1
	var rows: Array = [T.row(T.t("h2.open_places"), str(open)), T.row(T.t("h2.shut_places"), str(shut)), T.row(T.t("h2.jobs_foods"), T.t("h2.jf", {"j": jobs, "f": foods}))]
	if Rules.home(st) == d_id and (st.get("flags", {}) as Dictionary).has("day1_roomed"):
		rows.append(T.row(T.t("map.home"), str((Rules.world().get("rooms", {}) as Dictionary).get(str(st.get("room", "")), {}).get("name", ""))))
	return {"tag": T.t("h2.town_tag"), "title": Rules.district_name(d_id), "icon": "map", "lines": [Data.maybe("info.town." + d_id)], "rows": rows}


## 도시 지도 구역 카드(C1).
static func zone(st: Dictionary, d_id: String) -> Dictionary:
	var d := Rules.district(d_id)
	var rows: Array = []
	for a in d.get("actions", []):
		var aid := str((a as Dictionary).get("id", ""))
		if aid == "sleep" or (a.has("needs_flag") and not (st.get("flags", {}) as Dictionary).has(str(a["needs_flag"]))):
			continue
		rows.append(T.row(_act_name(aid), ActionRow.preview_text(Rules.preview(aid, st, Game.weather(), Clock.now()))))
	return {"tag": T.t("map.steps", {"n": Rules.steps(str(st.get("district", "")), d_id)}), "title": str(d.get("name", d_id)), "lines": [Data.maybe("info.town." + d_id)], "rows": rows.slice(0, 4)}
