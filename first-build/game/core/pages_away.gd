class_name PagesAway
## 다른 구역의 일·밥(1나): 휴대폰 맛집·일자리 앱.
## 다른 구역 카드는 누르면 지도 판(그 구역을 골라 둠). 이동의 문은 지도 판 하나(2026-12-15 홈 UI 회의 결정 5).


## kind "job" | "food". 여기와 어디서나(배달)는 빼고, 가까운 차례. 둘째 줄은 "+5만 · 시그널 타워 2칸".
static func cards(kind: String, st: Dictionary, w: String) -> Array:
	var here := str(st.get("district", ""))
	var season := Clock.season(Clock.now())
	var out: Array = []
	for id in (Rules.all_jobs() if kind == "job" else Rules.all_food()):
		var it: Dictionary = Rules.job(str(id)) if kind == "job" else Rules.food(str(id))
		if not Rules.stage_ok(str(it.get("stage", ""))):
			continue
		var d := str(it.get("district", ""))
		if d == "" or d == "any" or d == here:
			continue
		var n := Rules.steps(here, d)
		var val := ("+" + UiStyle.short_money(Rules.pay(str(id), w, season, st))) if kind == "job" else (Fmt.MINUS + UiStyle.short_money(int(it.get("price", 0))))
		out.append({"icon": str(id), "title": str(it.get("name", id)), "_n": n * 1000000 + int(it.get("price", 0)),
			"sub": Data.text("preview.sep").join(PackedStringArray([val, Data.text("board.away_place", {"place": Rules.district_name(d), "n": n})])),
			"cmd": {"ride": d}})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["_n"]) < int(b["_n"]))
	return out


## 휴대폰 앱(맛집·일자리): 여기 것은 휴대폰 판 안에서 그 세부로([‹]는 휴대폰으로), 다른 구역은 지도 판으로. 가까운 차례.
static func app(app_id: String, here_cards: Array, st: Dictionary, w: String) -> Dictionary:
	var detail := "meal" if app_id == "food" else "job"
	var cards: Array = []
	for c in here_cards:
		var cd: Dictionary = (c as Dictionary).duplicate()
		cd["cmd"] = {"detail": [detail, str(cd["id"])]}
		cards.append(cd)
	cards.append_array(cards("food" if app_id == "food" else "job", st, w))
	return {"title": Data.text("phone.apps." + app_id), "phone": true, "cards": cards,
		"lines": [Data.text("apps.food_sub") if app_id == "food" else Data.text("apps.jobs_sub", {"weather": Data.text("weather." + w)})]}
