class_name Menus
extends RefCounted
## 화면에 보일 목록을 "무엇을 보이고, 누르면 무엇을 하나"로만 만든다(모양은 화면 쪽이 정한다).
## 홈 배치가 바뀌어도 이 목록과 main.run_cmd는 그대로 쓴다.
## 줄 하나: {title, sub, ok, reason, warn, cmd}
## cmd(누르면 할 일, main.run_cmd가 처리):
##   {"act": "job.stall"}           장소 행동(일·밥·잠)
##   {"ride": "city_gate"}          그 구역으로 가는 탈것 고르기
##   {"travel": "city_gate", "vehicle": "walk"}   이동
##   {"app": "map"}                 휴대폰 앱 열기(map, notice, food, jobs, ledger)


static func row(title: String, sub: String, cmd: Dictionary, ok: bool = true, reason: String = "", warn: bool = false) -> Dictionary:
	return {"title": title, "sub": sub, "ok": ok, "reason": reason, "warn": warn, "cmd": cmd}


## 휴대폰 첫 화면 앱(data/world/apps.json, 지금 판까지).
static func apps(st: Dictionary) -> Array:
	var out: Array = []
	for a in Data.dict("world/apps").get("apps", []):
		var ad: Dictionary = a
		if not Rules.stage_ok(str(ad.get("stage", ""))):
			continue
		var id := str(ad.get("id", ""))
		var title := Data.text("phone.apps." + id)
		if id == "notice" and int(st.get("unread", 0)) > 0:
			title += " %d" % int(st.get("unread", 0))
		out.append(row(title, "", {"app": id}))
	return out


## 이곳에서 할 수 있는 것(지금 구역 행동 + 다른 곳으로 가기).
static func place_rows(st: Dictionary, weather: String) -> Array:
	var out: Array = []
	var now := Clock.now()
	for id in Rules.actions_here(st):
		out.append(_act_row(str(id), st, weather, now))
	out.append(row(Data.text("home.go_map"), Data.text("home.go_map_sub"), {"app": "map"}))
	return out


static func _act_row(id: String, st: Dictionary, weather: String, now: float, extra: String = "") -> Dictionary:
	var p := Rules.preview(id, st, weather, now)
	var sub := ActionRow.preview_text(p)
	if bool(p.get("collapse", false)):
		sub += Data.text("preview.sep") + Data.text("preview.collapse")
	if extra != "":
		sub += Data.text("preview.sep") + extra
	return row(str(p["name"]), sub, {"act": id}, bool(p["ok"]), str(p["reason"]), bool(p.get("collapse", false)))


## 지도: 구역 목록(지금 판에 열린 곳만 누를 수 있음).
static func map_rows(st: Dictionary) -> Array:
	var out: Array = []
	var here := str(st.get("district", ""))
	for id in Rules.world().get("order", []):
		var d := Rules.district(str(id))
		if str(d.get("stage", "")) == "never":
			continue   # 지도에 띄우지 않는 구역(16번 5-1)
		var open := Rules.stage_ok(str(d.get("stage", "")))
		var chips: Array = []
		if str(id) == here:
			chips.append(Data.text("map.here"))
		if str(id) == Rules.home(st) and (st.get("flags", {}) as Dictionary).has("day1_roomed"):
			chips.append(Data.text("map.home"))
		if open and str(id) != here:
			chips.append(Data.text("map.steps", {"n": Rules.steps(here, str(id))}))
		var line := Data.text("preview.sep").join(PackedStringArray(chips))
		out.append(row(str(d.get("name", id)), line, {"ride": str(id)}, open and str(id) != here,
			line if str(id) == here else Data.text("map.locked")))
	return out


## 탈것 고르기. zero_home 줄은 "체력이 바닥나도 집까지는 가요".
static func ride_rows(st: Dictionary, to: String) -> Array:
	var out: Array = []
	for o in Rules.travel_options(st, to, Clock.now()):
		var opt: Dictionary = o
		var r := row(str(opt["name"]), ActionRow.preview_text(opt), {"travel": to, "vehicle": str(opt["vehicle"])},
			bool(opt["ok"]), str(opt["reason"]), bool(opt["zero_home"]))
		r["zero_home"] = bool(opt["zero_home"])
		out.append(r)
	return out


## 맛집 앱(16번 6-2): 지금 구역 먼저, 가게마다 값·배고픔·덤·거리. 여기 있는 집은 바로 먹고, 다른 구역은 [가기].
static func food_rows(st: Dictionary, weather: String) -> Array:
	var here := str(st.get("district", ""))
	var now := Clock.now()
	var rows: Array = []
	for id in Rules.all_food():
		var m := Rules.food(str(id))
		if not Rules.stage_ok(str(m.get("stage", ""))):
			continue
		var d := str(m.get("district", ""))
		var n := Rules.steps(here, d)
		var where := Data.text("apps.here") if d == here else Data.text("apps.there", {"place": Rules.district_name(d), "n": n})
		var r: Dictionary
		if d == here:
			r = _act_row("food." + str(id), st, weather, now, where)
		else:
			var p := Rules.preview("food." + str(id), st, weather, now)
			r = row(str(m.get("name", id)), Data.text("preview.sep").join(PackedStringArray([ActionRow.preview_text(p), where])), {"ride": d})
		r["_order"] = n * 1000000 + int(m.get("price", 0))
		rows.append(r)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["_order"]) < int(b["_order"]))
	return rows


## 지금 서 있는 장소에서 바로 할 수 있는 행동 아이디(구역 행동 중 그 장소에 있는 것). 장소가 없는 구역이면 구역 행동 전부.
## 홈 격자 첫 줄과 금빛 실행이 쓴다(2026-12-16 디렉터: 홈 = 여기서 바로 할 것만, 다른 곳은 휴대폰 앱).
static func place_acts(st: Dictionary) -> Array:
	var all := Rules.actions_here(st)
	var p := Places.current(st)
	if p.is_empty():
		return all
	var mine: Array = (p.get("actions", []) as Array).map(func(a: Variant) -> String: return str((a as Dictionary).get("id", "")) if a is Dictionary else str(a))
	return all.filter(func(id: Variant) -> bool: return mine.has(str(id)))


## 일자리 앱(16번 6-2): 지금 날씨로 센 예상 수입과 장소. 배달(어디서나)과 여기 있는 일은 바로 하고, 나머지는 [가기].
static func job_rows(st: Dictionary, weather: String) -> Array:
	var here := str(st.get("district", ""))
	var now := Clock.now()
	var rows: Array = []
	for id in Rules.all_jobs():
		var j := Rules.job(str(id))
		if not Rules.stage_ok(str(j.get("stage", ""))):
			continue
		var d := str(j.get("district", ""))
		if d == "any" or d == here:
			rows.append(_act_row("job." + str(id), st, weather, now, Data.text("apps.anywhere") if d == "any" else Data.text("apps.here")))
		else:
			var p := Rules.preview("job." + str(id), st, weather, now)
			rows.append(row(str(j.get("name", id)), Data.text("preview.sep").join(PackedStringArray([ActionRow.preview_text(p),
				Data.text("apps.there", {"place": Rules.district_name(d), "n": Rules.steps(here, d)})])), {"ride": d}))
	return rows


## 외상 장부(16번 7-3): 합, 규칙 줄, 다음 정산, 최근 기록(새것 먼저).
static func ledger(st: Dictionary) -> Dictionary:
	var bank := Data.dict("numbers/bank")
	var bill := Days.weekly_bill(st)
	var lines: Array = [
		Data.text("ledger.rule_interest"),
		Data.text("ledger.rule_repay", {"share": "%d%%" % int(round(float(bank.get("repay_ratio", 0.3)) * 100.0)), "min": Fmt.money(int(bank.get("repay_min", 0)))}),
		Data.text("ledger.next_settle", {"days": Days.days_to_settle(Clock.today()), "rent": Fmt.money(int(bill["rent"])), "phone": Fmt.money(int(bill["phone"]))}),
	]
	if int(st.get("settles", 0)) > 0:
		lines.append(Data.text("ledger.credit", {"credit": int(st.get("credit", 0))}))
	var entries: Array = []
	var book: Array = (st.get("ledger", []) as Array).duplicate()
	book.reverse()
	for e in book:
		var ed: Dictionary = e
		var n := int(ed.get("n", 0))
		entries.append({"when": Clock.when_text(float(ed.get("t", 0)), false), "what": str(ed.get("what", "")),
			"amount": ("+" if n > 0 else Fmt.MINUS) + Fmt.money(absi(n))})
	return {"owed": int(st.get("owed", 0)), "lines": lines, "entries": entries}


## 금빛 상황 단추 하나: 지금 가장 그럴듯한 다음 할 일. {text, cmd}(cmd가 비면 누를 수 없음).
static func situation(st: Dictionary, weather: String) -> Dictionary:
	var now := Clock.now()
	var e := Rules.energy_now(st, now)
	var b := Rules.body()
	var here := place_acts(st)   # 지금 서 있는 장소의 행동(카페에 서 있는데 "노점 돕기"가 뜨지 않게, QA 2026-12-16 3번)
	var home := Rules.home(st)
	var roomed := (st.get("flags", {}) as Dictionary).has("day1_roomed")
	if Rules.blocked_wait(st, now) > 0.0:
		return {"text": Data.text("situation.rest"), "cmd": {}}
	if Rules.at_home(st) and Rules.sleep_wait(st, now) <= 0.0 and e < float(b.get("hint_sleep_energy", 40)):
		return {"text": Data.text("situation.sleep"), "cmd": {"act": "sleep"}}
	if int(st.get("hunger", 0)) >= int(b.get("hint_hungry", 60)):
		for id in here:
			if str(id).begins_with("food."):
				var p := Rules.preview(str(id), st, weather, now)
				if bool(p["ok"]):
					return {"text": Data.text("situation.eat", {"name": str(Rules.food(str(p["key"])).get("name", ""))}), "cmd": {"act": id}}
	if e < float(b.get("low_energy_hint", 20)) and str(st.get("district", "")) != home and roomed:
		return {"text": Data.text("situation.go_home"), "cmd": {"ride": home}}
	var best := {}
	for id in here:
		if str(id).begins_with("job."):
			var p := Rules.preview(str(id), st, weather, now)
			if bool(p["ok"]) and not bool(p["collapse"]) and (best.is_empty() or int(p["money"]) > int(best["money"])):
				best = p
	if not best.is_empty():
		return {"text": Data.text("situation.work", {"name": str(best["name"])}), "cmd": {"act": best["id"]}}
	if str(st.get("district", "")) != home and roomed:
		return {"text": Data.text("situation.go_home"), "cmd": {"ride": home}}
	return {"text": Data.text("situation.rest"), "cmd": {}}
