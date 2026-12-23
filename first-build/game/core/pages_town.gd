class_name PagesTown
extends RefCounted
## 동네 지도 쪽(기획 18번 2번). 인자 "구역" 또는 "구역:장소"(고른 장소, 아래 시트).
## 지금 있는 동이면 [가기]는 공짜 걷기({spot}), 다른 동(세계 지도의 [동네 보기])이면 탈것 값을 단 [가기]({travel, vehicle, place}).
## 닫힌 곳은 흐린 이름표 + 자물쇠, 누르면 시트에 "아직 문을 안 열었어요"와 무엇을 하는 곳인지 한 줄(금빛 단추 없음).

const LABEL_AT := -20.0      # 이름표 가운데가 장소 자리(건물 입구 앞, town_spots.json)에 오게: 이름표 높이 40의 절반 위로


static func build(st: Dictionary, arg: String) -> Dictionary:
	var here_d := str(st.get("district", ""))
	var d_id := arg.get_slice(":", 0) if arg != "" else here_d
	var sel := arg.get_slice(":", 1) if arg.contains(":") else ""
	var d := Rules.district(d_id)
	var mine := d_id == here_d
	var here_p := Places.current_id(st) if mine else ""
	var nodes: Array = []
	var open_n := 0
	for p in Places.list(d_id):
		var pd: Dictionary = p
		var pid := str(pd.get("id", ""))
		var op := Places.is_open(pd, st)
		open_n += 1 if op else 0
		var who := str(pd.get("resident", ""))
		var shown := op and who != "" and (str(d.get("resident_after", "")) == "" or Game.has_flag(str(d["resident_after"])))
		nodes.append({"id": pid, "pos": Places.pin(d_id, pid), "name": str(pd.get("name", pid)), "open": op,
			"here": pid == here_p, "sel": pid == sel, "label_dy": LABEL_AT,
			"faces": [who] if shown else []})
	var back := {"page": ["map", "" if mine else d_id]}
	var pg := {"title": str(d.get("name", d_id)), "icon": "map", "full": true,
		"town": {"name": str(d.get("name", d_id)) if mine else Data.text("town.peek", {"place": str(d.get("name", d_id))}),
			"back": Data.text("town.back"), "back_cmd": back},
		"map": {"nodes": nodes, "links": [], "art": Rules.art_path(str(d.get("town_map", ""))), "scale": 0.0, "clouds": [],
			"town": true, "pick_page": "town", "pick_prefix": d_id + ":"},
		"blank_cmd": {"page": ["town", d_id]}, "d_id": d_id, "mine": mine,
		"map_sub": Data.text("h2.town_sub", {"n": open_n, "here": Places.spot_name(st)}) if mine else Data.text("h2.town_sub_peek", {"n": open_n})}
	if sel == "":
		return pg
	var p := Places.find(d_id, sel)
	pg["head"] = str(p.get("name", sel))
	var sub: Array = [str(p.get("kind", ""))]
	if str(p.get("hours_note", "")) != "":
		sub.append(str(p["hours_note"]))
	pg["head_sub"] = Data.text("preview.sep").join(PackedStringArray(sub))
	if not Places.is_open(p, st):
		pg["note"] = Data.text("town.closed") + ("\n" + str(p["teaser"]) if str(p.get("teaser", "")) != "" else "")
		return pg
	var go := _go(st, d_id, sel, mine)
	pg["cards"] = _acts(st, p, go.get("cmd", {}))
	if bool(p.get("entry", false)) and mine:
		pg["action"] = {"text": Data.text("town.city_map"), "cmd": back}
	else:
		pg["action"] = go
	return pg


## 장소의 행동 알약(이름 + 값 한 줄). 누르면 [가기]와 같다.
static func _acts(st: Dictionary, p: Dictionary, go_cmd: Dictionary) -> Array:
	var out: Array = []
	var flags: Dictionary = st.get("flags", {})
	for a in p.get("actions", []):
		var ad: Dictionary = a
		var id := str(ad.get("id", ""))
		if ad.has("needs_flag") and not flags.has(str(ad["needs_flag"])):
			continue
		if id != "sleep" and not _stage_ok(id):
			continue
		var pv := Rules.preview(id, st, Game.weather(), Clock.now())
		var short := {"money": pv.get("money", 0), "energy": pv.get("energy", 0)} if id.begins_with("job.") else {"money": pv.get("money", 0), "hunger": pv.get("hunger", 0)}
		if id == "sleep":
			short = {"energy": pv.get("energy", 0)}
		out.append({"icon": id.get_slice(".", 1) if id.contains(".") else "rest", "title": _name(id, pv),
			"sub": ActionRow.preview_text(short), "ok": true, "cmd": go_cmd})
	return out


static func _name(id: String, pv: Dictionary) -> String:
	var key := id.get_slice(".", 1)
	if id.begins_with("job."):
		return str(Rules.job(key).get("name", key))
	if id.begins_with("food."):
		return str(Rules.food(key).get("name", key))
	return str(pv.get("name", id))


static func _stage_ok(id: String) -> bool:
	var key := id.get_slice(".", 1)
	var stage := str(Rules.job(key).get("stage", "")) if id.begins_with("job.") else str(Rules.food(key).get("stage", ""))
	return Rules.stage_ok(stage)


## [가기]: 같은 동이면 공짜 걷기, 다른 동이면 탈것(처음 탈 수 있는 것) 값을 달고 그 장소로 바로.
static func _go(st: Dictionary, d_id: String, pid: String, mine: bool) -> Dictionary:
	if mine:
		if pid == Places.current_id(st):
			return {"text": Data.text("town.here"), "cmd": {}, "ok": false, "reason": Data.text("reason.here")}
		return {"text": Data.text("town.go_free"), "cmd": {"spot": pid}}
	for o in Rules.travel_options(st, d_id, Clock.now()):
		var od: Dictionary = o
		if bool(od["ok"]):
			var cost := ActionRow.preview_text(od)
			return {"text": Data.text("town.go_ride", {"how": str(od["name"]).get_slice("·", 0).strip_edges(), "cost": cost}) if cost != "" else Data.text("town.go_free"),
				"cmd": {"travel": d_id, "vehicle": str(od["vehicle"]), "place": pid}}
	return {"text": Data.text("town.go_free"), "cmd": {}, "ok": false, "reason": Data.text("reason.no_ride")}
