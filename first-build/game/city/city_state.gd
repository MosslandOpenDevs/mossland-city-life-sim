class_name CityState
extends RefCounted
## 공개 상태(원본 JSON)를 게임이 쓰는 모양으로 바꾼다. 거르기는 여기서 끝낸다.
## 결과: {source, generated_at, time_of_day, weather, weather_ok, mood, mood_ok,
##        news[{title, source}](구역 소식, 거르기 통과분만, 최대 news_slots),
##        btc, kospi(없으면 null), market_source, metrics}


static func normalize(raw: Dictionary, source: String) -> Dictionary:
	var feed := Data.dict("city/feed")
	var market: Dictionary = feed.get("market", {})
	var st: Dictionary = raw.get("state", {}) if raw.get("state") is Dictionary else raw
	var weather := str(st.get("weather", ""))
	var weathers: Array = feed.get("weathers", [])
	var weather_ok := weathers.has(weather)
	if not weather_ok:
		weather = str(feed.get("default_weather", "cloudy"))
	var mood := str(st.get("mood", ""))
	var titles: Array = []
	var title_src := {}
	for item in raw.get("newspaper", []):
		var title := str(item.get("title", "")) if item is Dictionary else str(item)
		titles.append(title)
		if item is Dictionary:
			title_src[title] = str(item.get("source", ""))
	var texts := MarketParse.texts_of(titles, str(st.get("hotIssue", "")))
	var btc_name := str(market.get("btc_title", "비트코인 (KRW)"))
	var metrics: Dictionary = st.get("metrics", {}) if st.get("metrics") is Dictionary else {}
	return {
		"source": source,
		"generated_at": str(raw.get("generatedAt", "")),
		"time_of_day": str(raw.get("timeOfDay", "")),
		"weather": weather,
		"weather_ok": weather_ok,
		"mood": mood if TextFilter.ok(mood) else "",
		"mood_ok": TextFilter.ok(mood),
		"news": _district_news(raw.get("districts", []), int(feed.get("news_slots", 2))),
		"btc": MarketParse.find(texts, btc_name),
		"kospi": MarketParse.find(texts, str(market.get("kospi_title", "코스피"))),
		"market_source": _market_source(title_src, btc_name, str(market.get("source_default", ""))),
		"metrics": metrics,
	}


## 구역 소식: districts[].headline 중 거르기를 통과한 것을 앞에서부터 slots개(같은 문장은 한 번).
static func _district_news(districts: Variant, slots: int) -> Array:
	var out: Array = []
	if not districts is Array:
		return out
	var names: Dictionary = TextFilter.cfg().get("district_names", {})
	var seen := {}
	for d in districts:
		if out.size() >= slots or not d is Dictionary:
			break
		var head := str((d as Dictionary).get("headline", "")).strip_edges()
		if seen.has(head) or not TextFilter.ok(head):
			continue
		seen[head] = true
		var id := str((d as Dictionary).get("id", ""))
		out.append({"title": head, "source": str(names.get(id, TextFilter.cfg().get("source_unknown", "")))})
	return out


## 비트코인 줄을 낸 신문 출처(한글 이름). 못 찾으면 기본 출처.
static func _market_source(title_src: Dictionary, btc_name: String, fallback: String) -> String:
	for t in title_src:
		if str(t).begins_with(btc_name):
			return TextFilter.source_name(str(title_src[t]))
	return fallback


static func from_default() -> Dictionary:
	return normalize(Data.dict("city/default_state"), "default")


## 개발용 날짜 넘기기: n번째 날의 녹화 신호.
static func recorded(n: int) -> Dictionary:
	var list: Array = Data.dict("city/recorded_states").get("states", [])
	if list.is_empty():
		return from_default()
	var raw: Dictionary = list[posmod(n, list.size())]
	return normalize(raw, "recorded")
