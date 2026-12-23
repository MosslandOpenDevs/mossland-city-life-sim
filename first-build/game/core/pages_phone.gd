class_name PagesPhone
## 모스폰 쪽(2026-12-16 진짜 휴대폰 모양, design/research/art-research-phone.md 1안). 그리는 것은 ui/phone_screen.gd.
##   phone(홈 화면): {phone_home, apps[격자], dock[아래 줄], widget{time, weather, date, summary, cmd}}
##   app news(소식): 알림을 앱별로 묶고(같은 글 ×n, 한 앱 3개 넘으면 접음), "오늘"/"이전" 머리, 상대 시각.
## 앱 한 칸: {id, title, art, color, count, cmd}. count는 새 알림 수(0이면 숫자 없음).

const FOLD := 3


static func home(st: Dictionary, w: String) -> Dictionary:
	var apps: Array = []
	var dock: Array = []
	var unread := int(st.get("unread", 0))
	for a in Data.dict("world/apps").get("apps", []):
		var ad: Dictionary = a
		if not Rules.stage_ok(str(ad.get("stage", ""))):
			continue
		var id := str(ad["id"])
		if id == "news":   # 소식은 앱이 아니라 위쪽 종 아이콘의 알림 목록(2026-12-16 사용자). 독 자리도 없음
			continue
		var cell := {"id": id, "title": Data.text("phone.apps." + id), "art": str(ad.get("art", "")), "color": str(ad.get("color", "#5D6BE0")),
			"count": 0, "cmd": {"detail": ["app", id]}}
		(dock if bool(ad.get("dock", false)) else apps).append(cell)
	var now := Clock.now()
	var d := Clock.date_of(now)
	var date := Data.text("time.date", {"m": int(d.get("month", 1)), "d": int(d.get("day", 1))}) + " " + Clock.wd_name(now) + "요일"
	return {"title": Data.text("phone.name"), "phone": true, "phone_home": true, "unread": unread, "apps": apps, "dock": dock,
		"wallpaper": str(Data.dict("world/apps").get("wallpaper", "")),
		"widget": {"time": Clock.hhmm(now), "weather": Data.text("weather." + w), "weather_icon": "weather_" + w, "date": date,
			"summary": summary(unread),
			"cmd": {"phone_notices": true}}}   # 위젯을 누르면 알림 목록(종과 같은 값)


## 시계 위젯 줄과 종 숫자가 같은 값을 쓰도록 한 곳에서 만든다.
static func summary(unread: int) -> String:
	return Data.text("phone.summary", {"n": unread}) if unread > 0 else Data.text("phone.summary_none")


## 소식 목록(알림 목록과 소식 앱 쪽). open이 앱 아이디면 그 묶음은 접지 않는다(n개 더 보기를 누른 뒤).
static func news(st: Dictionary, open: String = "") -> Dictionary:
	var list: Array = (st.get("notices", []) as Array).duplicate()
	list.reverse()   # 새것이 위
	var today := int(floor(Clock.local(Clock.now()) / 86400.0))
	var rows: Array = []
	for part in ["today", "before"]:
		var groups := {}   # 앱 -> [{text, t, n, go}]
		var order: Array = []
		for n in list:
			var nd: Dictionary = n
			var is_today := int(floor(Clock.local(float(nd.get("t", 0))) / 86400.0)) == today
			if is_today != (part == "today"):
				continue
			var app := str(nd.get("app", "system"))
			if not groups.has(app):
				groups[app] = []
				order.append(app)
			var same := false
			for it in groups[app]:
				if str(it["text"]) == str(nd.get("text", "")):
					it["n"] = int(it["n"]) + 1
					same = true
					break
			if not same:
				(groups[app] as Array).append({"text": str(nd.get("text", "")), "t": float(nd.get("t", 0)), "n": 1, "go": nd.get("go", {})})
		if order.is_empty():
			continue
		rows.append({"head": Data.text("phone." + part)})
		for app in order:
			var items: Array = groups[app]
			var shown := items if (items.size() <= FOLD or open == app) else items.slice(0, 1)
			for i in shown.size():
				var it: Dictionary = shown[i]
				rows.append({"app": app, "app_name": Data.text("phone.system") if app == "system" else Data.text("phone.apps." + app),
					"when": Clock.ago_text(float(it["t"])), "text": str(it["text"]),
					"same": Data.text("phone.same", {"n": int(it["n"])}) if int(it["n"]) > 1 else "",
					"cmd": _go(it["go"], st), "cmd_text": Data.text("phone.go")})
			if shown.size() < items.size():
				rows.append({"more": Data.text("phone.more_n", {"n": items.size() - shown.size()}), "cmd": {"page": ["app", "news:" + app]}})
	if rows.is_empty():
		rows.append({"text": Data.text("notice.empty")})
	return {"title": Data.text("phone.apps.news"), "phone": true, "news": rows}


static func _go(go: Dictionary, st: Dictionary) -> Dictionary:
	if go.has("travel") and str(go["travel"]) != str(st.get("district", "")):
		return {"ride": str(go["travel"])}
	if go.has("ledger"):
		return {"open": "wallet"}
	return {}
