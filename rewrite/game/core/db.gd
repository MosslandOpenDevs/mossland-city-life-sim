class_name Db
## data/*.json 읽기. 한 번 읽으면 기억해 둔다. 상태가 없는 정적 함수만 둔다.

static var _cache: Dictionary = {}
static var _index: Dictionary = {}


static func file(name: String) -> Dictionary:
	if _cache.has(name):
		return _cache[name]
	var path := "res://data/%s.json" % name
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("데이터 파일 없음: " + path)
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		push_error("데이터 파일 형식 오류: " + path)
		return {}
	_cache[name] = d
	return d


static func _find(name: String, id: String) -> Dictionary:
	var key := name + ":" + id
	if _index.has(key):
		return _index[key]
	for row: Dictionary in file(name).get("list", []):
		_index[name + ":" + str(row["id"])] = row
	return _index.get(key, {})


static func rules() -> Dictionary:
	return file("rules")


static func rule(key: String) -> Variant:
	var v: Variant = rules().get(key)
	if typeof(v) == TYPE_DICTIONARY and (v as Dictionary).has("value"):
		return v["value"]
	return v


static func character(id: String) -> Dictionary:
	return _find("characters", id)


static func characters() -> Array:
	return file("characters").get("list", [])


static func job(id: String) -> Dictionary:
	if id.begins_with(Career.PREFIX):
		return Career.job(id)   # 정규직 근무 공고(2편)
	return _find("jobs", id)


static func jobs() -> Array:
	return file("jobs").get("list", [])


static func activity(id: String) -> Dictionary:
	return _find("activities", id)


static func house(id: String) -> Dictionary:
	return _find("houses", id)


static func houses() -> Array:
	return file("houses").get("list", [])


static func text(key: String) -> Variant:
	return file("texts").get(key)


static func person(id: String) -> Dictionary:
	return file("places").get("people", {}).get(id, {})


static func districts() -> Array:
	return file("places").get("districts", [])


static func district_name(zone: String) -> String:
	if zone == "park":
		return "중앙공원"
	for d: Dictionary in districts():
		if d["id"] == zone:
			return d["name"]
	return zone


## 장소 하나. "house:h01"은 계약한 집으로 바꿔 준다.
static func place(id: String) -> Dictionary:
	if id.begins_with("house:"):
		var h := house(id.substr(6))
		return {"id": id, "name": h.get("name", "집"), "zone": h.get("zone", "ondeul"), "desc": h.get("desc", ""), "actions": []}
	return _find("places", id)


static func places() -> Array:
	return file("places").get("list", [])
