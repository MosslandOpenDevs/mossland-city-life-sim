class_name PagesList
extends RefCounted
## 밥·일·쉬기 판의 내용(2026-12-17 사용자가 A 표 줄 목록 고름, 모양은 DataList ui/data_list.gd).
## 장소·가게로 쪼개지 않고 종류별 한 목록, 장소는 꼬리표(UI규칙 5). 못 하는 것도 흐리게 + 까닭(UI규칙 4).
## 읽는 곳: data/numbers/food.json menus·jobs.json jobs(값·효과), body.json(잠), data/world/places.json(어느 장소), items.json(가방의 먹는 것).
## 줄 하나: {id, icon, name, money_text, fx[{k, n}], tag, near(0 여기 / 1 같은 동 / 2 가방 / 3 다른 동 / 4 잠김), sort, ok, reason, warn, lock, cmd}
## 누르면: 같은 동이면 {act}(다른 장소면 걸어가서 함, MainActs.run), 가방이면 {item}, 다른 동이면 {ride}(지도 판).
## 판 머리에는 위쪽 줄에 있는 값(체력·배고픔·스트레스·돈·날짜)을 다시 넣지 않는다(UI규칙 1).

const FX_KEYS := ["energy", "hunger", "stress"]   # 효과 열 차례(위쪽 줄 게이지 차례와 같게)


static func food(st: Dictionary, w: String) -> Dictionary:
	var rows := _food_rows(st, w)
	rows.append_array(_bag_rows(st))
	return _page("food", rows, Data.text("data_list.empty_food"))


static func work(st: Dictionary, w: String) -> Dictionary:
	return _page("work", _job_rows(st, w), Data.text("board.nothing_here"))


static func rest(st: Dictionary, w: String) -> Dictionary:
	return _page("rest", _rest_rows(st, w), Data.text("board.nothing_here"))


static func _page(name: String, rows: Array, empty: String) -> Dictionary:
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _order(a) < _order(b))
	var pg := {"title": Data.text("board." + name), "icon": name, "data_list": {"rows": rows}}
	if rows.is_empty():
		pg["lines"] = [empty]
	return pg


static func _order(r: Dictionary) -> int:
	return int(r["near"]) * 100000000 + int(r.get("steps", 0)) * 1000000 + int(r.get("sort", 0))


## 미리 보기에서 바뀌는 막대만(체력 −20, 배고픔 +10 ...).
static func _fx(p: Dictionary) -> Array:
	var out: Array = []
	for k in FX_KEYS:
		if int(p.get(k, 0)) != 0:
			out.append({"k": k, "n": int(p[k])})
	return out


## 줄 바탕: 미리 보기 결과로 ok·까닭·쓰러짐 경고까지.
static func _row(id: String, icon: String, name: String, p: Dictionary) -> Dictionary:
	return {"id": id, "icon": icon if UiStyle.icon(icon) != null else "meal", "name": name, "money_text": "", "fx": _fx(p),
		"ok": bool(p["ok"]), "reason": str(p["reason"]), "warn": bool(p.get("collapse", false)), "lock": false, "sort": 0}


## 어디서 하나: 잠김 / 같은 동(여기·걸어서) / 다른 동(지도 판). d는 그 일·밥의 구역("any"면 어디서나).
static func _where(r: Dictionary, st: Dictionary, d: String, open: bool) -> void:
	var here_d := str(st.get("district", ""))
	var id := str(r["id"])
	if not open:
		r.merge({"lock": true, "ok": false, "reason": Data.text("data_list.locked"), "near": 4, "tag": Rules.district_name(d), "cmd": {}}, true)
	elif Rules.at_home(st) if id == "sleep" else Rules.actions_here(st).has(id):
		var at := Places.of_action(st, id)
		var is_here := at == "" or at == Places.current_id(st)
		r["near"] = 0 if is_here else 1
		if d == "any":
			r["tag"] = Data.text("data_list.anywhere")
		else:
			r["tag"] = Data.text("data_list.here") if is_here else Data.text("data_list.walk", {"place": str(Places.find(here_d, at).get("name", ""))})
		r["cmd"] = {"act": id}
	else:
		var n := Rules.steps(here_d, d)
		r["near"] = 3
		r["steps"] = n
		r["tag"] = Data.text("data_list.there", {"place": Rules.district_name(d), "n": n})
		r["cmd"] = {"ride": d}


static func _never(stage: String, d: String) -> bool:
	return stage == "never" or str(Rules.district(d).get("stage", "")) == "never"


static func _open(stage: String, d: String) -> bool:
	return Rules.stage_ok(stage) and (d == "any" or Rules.stage_ok(str(Rules.district(d).get("stage", ""))))


static func _food_rows(st: Dictionary, w: String) -> Array:
	var now := Clock.now()
	var out: Array = []
	for key in Rules.all_food():
		var m := Rules.food(str(key))
		var d := str(m.get("district", ""))
		if _never(str(m.get("stage", "")), d):
			continue
		var id := "food." + str(key)
		var p := Rules.preview(id, st, w, now)
		var r := _row(id, str(key), str(m.get("name", key)), p)
		var price := int(m.get("price", 0))
		r["sort"] = price
		r["money_text"] = Data.text("data_list.credit", {"price": UiStyle.short_money(price)}) if bool(p.get("credit", false)) else UiStyle.short_money(price)
		_where(r, st, d, _open(str(m.get("stage", "")), d))
		out.append(r)
	return out


static func _job_rows(st: Dictionary, w: String) -> Array:
	var now := Clock.now()
	var out: Array = []
	for key in Rules.all_jobs():
		var j := Rules.job(str(key))
		var d := str(j.get("district", ""))
		if _never(str(j.get("stage", "")), d):
			continue
		var id := "job." + str(key)
		var p := Rules.preview(id, st, w, now)
		var r := _row(id, str(key), str(j.get("name", key)), p)
		r["money_text"] = "+" + UiStyle.short_money(int(p["money"]))
		r["sort"] = -int(p["money"])   # 같은 자리면 많이 버는 일이 위
		if Rules.blocked_wait(st, now) > 0.0 and not bool(p["ok"]):   # 남은 시간은 위쪽 줄 타이머에(UI규칙 1)
			r["reason"] = Data.text("data_list.wait_blocked")
		_where(r, st, d, _open(str(j.get("stage", "")), d))
		out.append(r)
	return out


## 쉬기: 잠(집이 없으면 흐린 줄). 집이 다른 동이면 지도 판으로.
static func _rest_rows(st: Dictionary, w: String) -> Array:
	var now := Clock.now()
	var p := Rules.preview("sleep", st, w, now)
	var r := _row("sleep", "rest", Data.text("data_list.sleep"), p)
	if not (st.get("flags", {}) as Dictionary).has("day1_roomed"):   # 집이 생기기 전에도 숨기지 않고 흐리게(UI규칙 4)
		r.merge({"ok": false, "reason": Data.text("data_list.no_home"), "near": 4, "tag": "", "cmd": {}}, true)
		return [r]
	if Rules.sleep_wait(st, now) > 0.0:   # 남은 시간은 위쪽 줄 타이머에(UI규칙 1)
		r["reason"] = Data.text("data_list.wait_sleep")
	_where(r, st, Rules.home(st), true)
	return [r]


## 가방의 먹는 물건(가진 것만): 공짜, 누르면 바로 먹음.
static func _bag_rows(st: Dictionary) -> Array:
	var out: Array = []
	var items: Dictionary = Data.dict("world/items").get("items", {})
	var bag: Dictionary = st.get("bag", {})
	for id in items:
		var it: Dictionary = items[id]
		var n := int(bag.get(id, 0))
		if str(it.get("use", "")) != "eat" or n <= 0:
			continue
		var fx: Array = [{"k": "hunger", "n": -int(it.get("hunger", 0))}]
		if int(it.get("stress", 0)) != 0:
			fx.append({"k": "stress", "n": -int(it.get("stress", 0))})
		out.append({"id": "use." + str(id), "icon": str(it.get("icon", "meal")), "name": str(it.get("name", id)), "money_text": Data.text("data_list.free"),
			"fx": fx, "ok": true, "reason": "", "warn": false, "lock": false, "near": 2, "sort": 0,
			"tag": Data.text("data_list.bag", {"n": n}), "cmd": {"item": str(id)}})
	return out
