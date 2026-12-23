class_name Travel
## 이동 시간(2026-12-21 단순화 A2). 목적지까지 지도 최단 분 합 하나만 쓴다. 전 구간 0원·체력 소모 0, 구간 선택 없음.

static var _dist: Dictionary = {}


static func _zones() -> Array:
	var z: Array = ["park"]
	for d: Dictionary in Db.districts():
		z.append(d["id"])
	return z


static func _build() -> void:
	var t: Dictionary = Db.rules()["travel"]
	var zones := _zones()
	for a: String in zones:
		for b: String in zones:
			_dist[a + ">" + b] = 0 if a == b else 1000000
	for e: Array in t["edges"]:
		var a: String = e[0]
		var b: String = e[1]
		var w := int(e[2])
		_dist[a + ">" + b] = mini(_dist[a + ">" + b], w)
		_dist[b + ">" + a] = mini(_dist[b + ">" + a], w)
	for k: String in zones:
		for i: String in zones:
			for j: String in zones:
				var via: int = _dist[i + ">" + k] + _dist[k + ">" + j]
				if via < _dist[i + ">" + j]:
					_dist[i + ">" + j] = via


static func zone_minutes(za: String, zb: String) -> int:
	if _dist.is_empty():
		_build()
	return int(_dist.get(za + ">" + zb, 1000000))


## 장소 a에서 b까지 걸리는 분. 길치 특성(처음 가는 지구)은 state가 있을 때만 더한다.
static func minutes(a: String, b: String, state: GameState = null) -> int:
	if a == b:
		return int(Db.rules()["travel"]["same_place"])
	var za: String = Db.place(a).get("zone", "park")
	var zb: String = Db.place(b).get("zone", "park")
	var m := int(Db.rules()["travel"]["same_zone"]) if za == zb else zone_minutes(za, zb)
	if state != null and zb != "park" and not state.visited.has(zb):
		m += int(Traits.sum(state, "first_visit_extra_min", ""))
	return Bank.car_minutes(state, m)   # 3편: 차가 있으면 총분 x 2/3 올림


## 다른 지구로 가는 길인가(해설 H17용).
static func crosses_zone(a: String, b: String) -> bool:
	var za: String = Db.place(a).get("zone", "park")
	var zb: String = Db.place(b).get("zone", "park")
	return za != zb and za != "park" and zb != "park"
