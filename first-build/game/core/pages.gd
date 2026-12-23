class_name Pages
extends RefCounted
## 판(Board)에 그릴 쪽 사전을 만든다: 무엇을 보이고, 누르면 무엇을 하나(cmd)만. 모양은 Board가 정한다.
## 쪽 이름: work(일 목록) food(밥 목록) rest(쉬기 목록) here(지금 장소의 일·밥) job(일 세부) meal(밥 세부) bag(가방) item(물건 세부) map(지도, 인자 "구역|탈것")
##   phone(휴대폰) app(앱 세부: food, jobs) today(오늘) me(나) wallet(지갑) settings(설정)
## cmd는 main.run_cmd가 처리한다: {act}, {travel, vehicle}, {ride: 구역}(지도 판), {item: 물건}, {open: 쪽}, {setting: 이름}.


static func build(page_name: String, arg: String) -> Dictionary:
	var st: Dictionary = Game.state
	var w := Game.weather()
	match page_name:
		"food":   # 밥·일·쉬기: 종류별 한 목록, 누르면 바로(PagesList, 모양 DataList)
			return PagesList.food(st, w)
		"work":
			return PagesList.work(st, w)
		"here":
			return _here(st, w)
		"job", "meal":
			return _act_detail(arg, st, w)
		"rest":
			return PagesList.rest(st, w)
		"bag":
			return _bag(st)
		"item":
			return _item(arg)
		"map":
			return _map(st, arg)
		"town":
			return PagesTown.build(st, arg)
		"phone":
			return PagesPhone.home(st, w)
		"app":
			if arg.begins_with("news"):
				return PagesPhone.news(st, arg.trim_prefix("news").trim_prefix(":"))
			return _app(arg, st, w)
		"today":
			return _today(w)
		"me":
			return _me(st)
		"wallet":
			return _wallet(st)
		"settings":
			return _settings(arg)
	return {"title": page_name}


## 지금 장소 칸(아래 바 셋째 칸, 2026-12-16 밤): 이 장소의 일·밥 카드를 한 판에. 장소 목록이 없는 동이면 구역 전체.
static func _here(st: Dictionary, w: String) -> Dictionary:
	var name := BottomBar.here_name(st)
	var here := Places.current_id(st)
	var cards: Array = (_acts(st, w, "job.") + _acts(st, w, "food.")).filter(func(c: Dictionary) -> bool:
		return here == "" or Places.of_action(st, str(c["id"])) == here)
	var pg := {"title": Data.text("board.here", {"place": name}), "icon": BottomBar.here_icon(st), "cards": cards}
	if cards.is_empty():
		pg["lines"] = [Data.maybe("info.place." + here) if here != "" else "", Data.text("board.nothing_here")]
	return pg


## 여기서 할 수 있는 일·밥 카드(이름 2~5글자, 둘째 줄 값·막대 변화). 누르면 세부.
static func _acts(st: Dictionary, w: String, prefix: String) -> Array:
	var out: Array = []
	var now := Clock.now()
	var ids: Array = Rules.actions_here(st)
	var here := Places.current_id(st)
	if here != "":
		var mine := ids.filter(func(i: Variant) -> bool: return Places.of_action(st, str(i)) == here)
		ids = mine + ids.filter(func(i: Variant) -> bool: return not mine.has(i))
	for id in ids:
		if not str(id).begins_with(prefix):
			continue
		var p := Rules.preview(str(id), st, w, now)
		var key := str(p.get("key", str(id).get_slice(".", 1)))
		var title := str(Rules.job(key).get("name", key)) if prefix == "job." else str(Rules.food(key).get("name", key))
		# 카드 둘째 줄은 짧게(일: 돈·체력, 밥: 수량·값·배고픔). 나머지 막대는 세부에서.
		var sub := ActionRow.preview_text({"money": p.get("money", 0), "energy": p.get("energy", 0)} if prefix == "job." else {"money": p.get("money", 0), "hunger": p.get("hunger", 0)})
		if prefix == "food." and str(Rules.food(key).get("qty", "")) != "":
			sub = str(Rules.food(key)["qty"]) + Data.text("preview.sep") + sub
		if bool(p.get("credit", false)):
			sub = Data.text("board.credit_price", {"price": UiStyle.short_money(int(Rules.food(key).get("price", 0)))})
		out.append({"id": id, "icon": key, "title": title, "sub": sub, "ok": bool(p["ok"]), "reason": str(p["reason"]),
			"warn": bool(p.get("collapse", false)), "cmd": {"detail": ["job" if prefix == "job." else "meal", id]}})
	return out


## 막대 변화 카드 넷(돈, 체력, 배고픔, 스트레스): "74 → 54".
static func _stats(p: Dictionary, st: Dictionary, money_label: String) -> Array:
	var e := int(floor(Rules.energy_now(st, Clock.now())))
	var h := int(st.get("hunger", 0))
	var s := int(st.get("stress", 0))
	var out: Array = []
	var m := int(p.get("money", 0))
	if m != 0 or money_label != "":
		out.append({"label": money_label if money_label != "" else Data.text("board.earn"), "value": ("+" if m > 0 else Fmt.MINUS) + Fmt.money(absi(m)), "color": "text"})
	for k in [["energy", e, int(p.get("energy", 0)), int(Rules.energy_max(st))], ["hunger", h, int(p.get("hunger", 0)), 100], ["stress", s, int(p.get("stress", 0)), 100]]:
		if int(k[2]) != 0:
			out.append({"label": Data.text("body." + str(k[0])), "value": Data.text("board.stat_from_to", {"from": k[1], "to": clampi(int(k[1]) + int(k[2]), 0, int(k[3]))})})
	return out


static func _act_detail(id: String, st: Dictionary, w: String) -> Dictionary:
	var p := Rules.preview(id, st, w, Clock.now())
	var key := str(p.get("key", id.get_slice(".", 1)))
	var is_job := id.begins_with("job.")
	var pg := {"title": str(Rules.job(key).get("name", key)) if is_job else str(Rules.food(key).get("name", key))}
	if is_job:
		var at := Places.of_action(st, id)   # 그 일을 하는 장소 그림. 장소 그림이 없으면 그림 칸을 뺀다(배달에 노점 사진이 뜨던 것, 재시험 63)
		var ap := Places.find(str(st.get("district", "")), at)
		var art_key := str(ap.get("art", "")) if not ap.is_empty() else str(Rules.district(str(st.get("district", ""))).get("art", ""))
		if art_key != "":
			pg["art"] = Rules.art_path(art_key)
		pg["stats"] = _stats(p, st, "")
		pg["lines"] = [Data.text("board.today_weather", {"weather": Data.text("weather." + w)})]
		if bool(p.get("collapse", false)):
			pg["lines"].push_front(Data.text("board.collapse_warn"))
		pg["action"] = {"text": pg["title"], "cmd": {"act": id}, "ok": bool(p["ok"]), "reason": str(p["reason"])}
	else:
		var credit := bool(p.get("credit", false))
		pg["stats"] = _stats(p, st, Data.text("board.price"))
		if credit:
			pg["stats"][0]["value"] = Data.text("board.credit_price", {"price": Fmt.money(int(Rules.food(key).get("price", 0)))})
		if str(Rules.food(key).get("qty", "")) != "":
			pg["lines"] = [str(Rules.food(key)["qty"])]
		pg["action"] = {"text": Data.text("board.eat_credit" if credit else "board.eat"), "cmd": {"act": id}, "ok": bool(p["ok"]), "reason": str(p["reason"])}
	return pg


static func _items() -> Dictionary:
	return Data.dict("world/items").get("items", {})


static func _bag(st: Dictionary) -> Dictionary:
	var cards: Array = []
	var bag: Dictionary = st.get("bag", {})
	for id in _items():   # items.json 차례(저장은 글자 차례로 섞인다)
		var n := int(bag.get(id, 0))
		if n <= 0:
			continue
		var it: Dictionary = _items()[id]
		cards.append({"icon": str(it.get("icon", "")), "title": str(it.get("name", id)), "sub": Data.text("board.item_count", {"n": n}) if n > 1 else "",
			"cmd": {"detail": ["item", id]}})
	var pg := {"title": Data.text("board.bag"), "icon": "bag", "cards": cards}
	if cards.is_empty():
		pg["lines"] = [Data.text("board.bag_empty")]
	return pg


static func _item(id: String) -> Dictionary:
	var it: Dictionary = _items().get(id, {})
	var pg := {"title": str(it.get("name", id)), "lines": [str(it.get("desc", ""))]}
	if str(it.get("use", "")) == "eat":
		var h := int(Game.state.get("hunger", 0))
		pg["stats"] = [{"label": Data.text("body.hunger"), "value": Data.text("board.stat_from_to", {"from": h, "to": maxi(0, h - int(it.get("hunger", 0)))})}]
		pg["action"] = {"text": Data.text("board.eat"), "cmd": {"item": id}, "ok": Game.item_count(id) > 0, "reason": ""}
	return pg


## 지도: 전체 지도 -> 구역 누름 -> 탈것 카드 -> 금빛 [이동]. 인자 "구역|탈것".
static func _map(st: Dictionary, arg: String) -> Dictionary:
	var here := str(st.get("district", ""))
	var to := arg.get_slice("|", 0)
	var pick := arg.get_slice("|", 1) if arg.contains("|") else ""
	var w := Rules.world()
	var art := Rules.art_path(str(w.get("map_art", ""))) if str(w.get("map_art", "")) != "" else ""
	var zf: Dictionary = _zones(str(w.get("map_zones", ""))) if art != "" else {}
	var zones: Dictionary = zf.get("zones", zf)   # 넓은 세계 파일은 {zones: {id: {pos}}, areas}, 옛 파일은 {id: [x, y]}
	var home := Rules.home(st) if bool((st.get("flags", {}) as Dictionary).get("day1_roomed", false)) else ""
	var nodes: Array = []
	var open_n := 0
	for id in w.get("order", []):
		var d := Rules.district(str(id))
		var z: Variant = zones.get(str(id), d.get("map_pos", [0.5, 0.5]))
		var op := Rules.stage_ok(str(d.get("stage", "")))
		open_n += 1 if op and str(d.get("stage", "")) != "never" else 0
		var who := str(d.get("resident", ""))
		var shown := op and who != "" and (str(d.get("resident_after", "")) == "" or Game.has_flag(str(d["resident_after"])))
		nodes.append({"id": id, "pos": (z as Dictionary).get("pos", [0.5, 0.5]) if z is Dictionary else z, "name": str(d.get("name", id)),
			"open": op, "here": str(id) == here, "sel": str(id) == to, "home": str(id) == home,
			"label_dy": float(d.get("map_label_dy", 56.0)), "faces": [who] if shown else []})
	for aid in zf.get("areas", {}):   # 아직 이름 없는 동네: 누름 칸만(누르면 자물쇠 + "아직 길이 없어요")
		nodes.append({"id": "area_" + str(aid), "pos": (zf["areas"][aid] as Dictionary).get("pos", [0.5, 0.5]), "name": "", "open": false})
	var pg := {"title": Data.text("board.map"), "icon": "map", "map": {"nodes": nodes, "links": w.get("map_links", []),
		"art": art, "scale": float(w.get("map_scale", 1.0)),
		"clouds": (w.get("map_clouds", []) as Array).map(func(k: Variant) -> String: return Rules.art_path(str(k)))}, "full": true,
		"map_sub": Data.text("h2.city_sub", {"n": open_n, "here": Rules.district_name(here)}),
		"town_cmd": {"page": ["town", here]} if Places.has_town(here) else {}}
	if not Game.has_flag("map_hint_seen"):
		pg["aside"] = Data.text("board.map_hint")
	if to == "" or to == here:
		pg["lines"] = [Data.text("board.map_pick")]
		return pg
	var d := Rules.district(to)
	pg["head"] = str(d.get("name", to))
	if Places.has_town(to):   # 흐린 [동네 보기]: 가지 않고 그 동 지도를 미리 봄(기획 18번 2번)
		pg["peek"] = {"text": Data.text("town.peek_btn"), "cmd": {"page": ["town", to]}}
	pg["head_sub"] = Data.text("board.map_sub", {"n": Rules.steps(here, to), "spots": ", ".join(PackedStringArray(d.get("spots", [])))})
	var cards: Array = []
	var chosen := {}
	for o in Rules.travel_options(st, to, Clock.now()):
		var od: Dictionary = o
		if pick == "" and bool(od["ok"]):
			pick = str(od["vehicle"])
		if str(od["vehicle"]) == pick:
			chosen = od
		var short := (Fmt.MINUS + UiStyle.short_money(absi(int(od["money"])))) if int(od["money"]) != 0 else ActionRow.preview_text({"energy": od["energy"]})   # 탈것 카드 둘째 줄은 하나만
		cards.append({"icon": str(od["vehicle"]), "title": str(od["name"]).get_slice("·", 0), "sub": short, "ok": bool(od["ok"]),
			"reason": str(od["reason"]), "sel": str(od["vehicle"]) == pick, "cmd": {"page": ["map", to + "|" + str(od["vehicle"])]}})
	pg["cards"] = cards
	pg["cols"] = 3
	if not chosen.is_empty():
		pg["lines"] = [ActionRow.preview_text(chosen)]
	if bool(chosen.get("zero_home", false)):
		pg["lines"].append(Data.text("map.ride_zero"))
	if not chosen.is_empty():
		var how := Data.text("board.how_" + pick) if Data.has_text("board.how_" + pick) else Data.text("board.how_default")
		pg["action"] = {"text": Data.text("board.map_go", {"place": str(d.get("name", to)), "how": how}), "cmd": {"travel": to, "vehicle": pick},
			"ok": bool(chosen["ok"]), "reason": str(chosen["reason"])}
	return pg


## 앱 세부(1나): 맛집·일자리. 여기 것은 일·밥 판 세부로, 다른 구역은 지도 판([가기]).
static func _app(app: String, st: Dictionary, w: String) -> Dictionary:
	return PagesAway.app(app, _acts(st, w, "food." if app == "food" else "job."), st, w)


## 오늘: 날씨와 일마다 오늘 수입, 도시 분위기, 구역 소식 두 줄.
static func _today(w: String) -> Dictionary:
	var lines: Array = []
	var stats: Array = []
	var season := Clock.season(Clock.now())
	for id in Rules.all_jobs():
		var j := Rules.job(str(id))
		if Rules.stage_ok(str(j.get("stage", ""))):
			stats.append({"label": str(j.get("name", id)), "value": "+" + Fmt.money(Rules.pay(str(id), w, season, Game.state)), "color": "text"})
	var city: Dictionary = Game.city
	if bool(city.get("mood_ok", false)):
		lines.append(Data.text("board.today_mood", {"mood": str(city.get("mood", ""))}))
	var news: Array = city.get("news", [])
	for i in mini(2, news.size()):
		lines.append(Data.text("notice.morning_news", {"title": str(news[i].get("title", "")), "src": str(news[i].get("source", ""))}))
	if news.is_empty():
		lines.append(Data.text("board.today_quiet"))
	return {"title": Data.text("board.today"), "icon": "weather_" + w, "head": Data.text("board.today_weather", {"weather": Data.text("weather." + w)}),
		"stats": stats, "lines": lines}


## 나: 내 정보 판 본문(MeInfo)이 쓰는 값만. 체력·배고픔·스트레스·돈·외상은 위 상태 카드에 있어 넣지 않는다(UI 규칙 1).
static func _me(st: Dictionary) -> Dictionary:
	var p: Dictionary = st.get("player", {})
	var roomed := (st.get("flags", {}) as Dictionary).has("day1_roomed")
	var room := str((Rules.world().get("rooms", {}) as Dictionary).get(str(st.get("room", "")), {}).get("name", ""))
	var last_job := str((st.get("vars", {}) as Dictionary).get("last_job", ""))
	var me := {"name": str(p.get("name", "")), "age": int(p.get("age", 0)), "energy": int(Rules.energy_now(st, Clock.now())), "energy_max": Rules.energy_max(st),
		"hunger": int(st.get("hunger", 0)), "stress": int(st.get("stress", 0)), "home": room if roomed else "",
		"job": str(Rules.job(last_job).get("name", "")), "job_id": last_job,
		"money": int(st.get("money", 0)), "settle_total": int(Days.weekly_bill(st)["total"]),
		"likes": (st.get("likes", {}) as Dictionary).duplicate(), "credit": int(st.get("credit", 0))}
	return {"title": Data.text("board.me"), "icon": "me", "me": me}   # 2026-12-17 동그라미 "나" + 제목 "나" 겹침 뺌(UI규칙 1)


## 지갑: 현금·외상, 1나부터 외상 장부(규칙 줄과 기록).
static func _wallet(st: Dictionary) -> Dictionary:
	var stats: Array = [{"label": Data.text("board.wallet_cash"), "value": Fmt.money(int(st.get("money", 0))), "color": "text"}]
	var pg := {"title": Data.text("board.wallet"), "icon": "wallet", "stats": stats}
	var owed := int(st.get("owed", 0))
	if owed > 0 or (st.get("flags", {}) as Dictionary).has("had_ledger") or not (st.get("ledger", []) as Array).is_empty():
		stats.append({"label": Data.text("board.wallet_owed"), "value": Fmt.money(owed), "color": "warn" if owed > 0 else "text"})
		var info := Menus.ledger(st)
		pg["head"] = Data.text("ledger.title")
		pg["lines"] = info["lines"]
		var rows: Array = []
		for e in info["entries"]:
			rows.append({"when": "%s · %s" % [str(e["when"]), str(e["amount"])], "text": str(e["what"])})
		pg["rows"] = rows
	return pg


static func _settings(_arg: String) -> Dictionary:
	var cards: Array = [
		{"icon": "sound", "title": Data.text("board.set_sound"), "sub": Data.text("board.off" if Sfx.muted else "board.on"), "cmd": {"setting": "sound"}},
		{"icon": "motion", "title": Data.text("board.set_motion"), "sub": Data.text("board.on" if Juice.reduce_motion else "board.off"), "cmd": {"setting": "motion"}},
	]
	if OS.is_debug_build():
		cards.append({"icon": "dev", "title": Data.text("board.set_dev"), "sub": "", "cmd": {"setting": "dev"}})
	cards.append({"icon": "reset", "title": Data.text("board.set_reset"), "sub": "", "cmd": {"setting": "reset"}})   # 누르면 확인 카드(main)
	return {"title": Data.text("board.settings"), "icon": "settings", "cards": cards}


## 그림 지도 구역 좌표 파일(assets/art/map/world_zones.json, 그림 담당 것). 없거나 깨지면 빈 사전(map_pos로 넘어감).
static func _zones(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}
