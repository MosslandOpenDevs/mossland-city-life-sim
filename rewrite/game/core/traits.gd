class_name Traits
## 캐릭터 장단점 효과. characters.json의 effects를 종류별로 찾는다.


static func _effects(state: GameState) -> Array:
	var c := Db.character(state.char_id)
	var out: Array = []
	for side: String in ["pro", "con"]:
		out.append_array(c.get(side, {}).get("effects", []))
	return out


## 곱하는 효과. tag가 있으면 tags 안에 있을 때만 적용한다.
static func mult(state: GameState, type: String, tags: Variant = "") -> float:
	var m := 1.0
	for e: Dictionary in _effects(state):
		if e["type"] != type:
			continue
		if _tag_ok(e, tags):
			m *= float(e["value"])
	return m


## 더하는 효과.
static func sum(state: GameState, type: String, tags: Variant = "") -> float:
	var s := 0.0
	for e: Dictionary in _effects(state):
		if e["type"] != type:
			continue
		if _tag_ok(e, tags):
			s += float(e["value"])
	return s


static func _tag_ok(e: Dictionary, tags: Variant) -> bool:
	if not e.has("tag"):
		return true
	if tags is Array:
		return (tags as Array).has(e["tag"])
	return str(tags) == str(e["tag"])
