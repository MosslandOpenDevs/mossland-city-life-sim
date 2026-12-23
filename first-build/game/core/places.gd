class_name Places
extends RefCounted
## 동네 지도의 장소(기획 18번, data/world/places.json 구역의 places). 구역 안 장소 사이 이동은 공짜.
## 지금 장소는 state.place. 장소 목록이 없는 구역(그림 없는 동네)은 모두 빈 값을 돌려주고 예전처럼 구역 단위로 돈다.


static func list(d_id: String) -> Array:
	return Rules.district(d_id).get("places", [])


const SPOTS := "res://assets/art/map/town_spots.json"   # 장소 자리는 그림 담당 파일 하나가 원본(그림과 같이 고침)
static var _spots: Dictionary = {}


## 동네 지도 그림 위 장소 자리(0~1). 그림 담당 town_spots.json에서 읽는다(places.json에 옮겨 적지 않음: 그림을 바꾸면 어긋남).
static func pin(d_id: String, pid: String) -> Array:
	if _spots.is_empty() and FileAccess.file_exists(SPOTS):
		_spots = JSON.parse_string(FileAccess.get_file_as_string(SPOTS))
	return ((_spots.get(d_id, {}) as Dictionary).get(pid, [0.5, 0.5]) as Array)


static func find(d_id: String, pid: String) -> Dictionary:
	for p in list(d_id):
		if str((p as Dictionary).get("id", "")) == pid:
			return p
	return {}


## 동네 지도가 있는 구역인가(그림 키가 있고 장소가 있음).
static func has_town(d_id: String) -> bool:
	var d := Rules.district(d_id)
	return str(d.get("town_map", "")) != "" and not (d.get("places", []) as Array).is_empty() and Rules.stage_ok(str(d.get("stage", "")))


## 들어가 무언가 되는 곳인가: 단계가 왔고, 조건 플래그가 켜졌고, 할 것(행동)이 있거나 입구.
## 할 것이 없는 곳은 단계가 왔어도 닫힘으로 둔다(되지 않는 곳을 열린 척하지 않음).
static func is_open(p: Dictionary, st: Dictionary) -> bool:
	if not Rules.stage_ok(str(p.get("stage", ""))):
		return false
	if p.has("needs_flag") and not (st.get("flags", {}) as Dictionary).has(str(p["needs_flag"])):
		return false
	return bool(p.get("entry", false)) or not (p.get("actions", []) as Array).is_empty()


## 그 구역에 들어서면 서는 곳: 고른 곳(열렸으면) > 주민을 아직 안 만났으면 arrive_first > 입구 > 첫 장소.
static func arrive_id(d_id: String, st: Dictionary, want: String = "") -> String:
	if want != "" and is_open(find(d_id, want), st):
		return want
	var d := Rules.district(d_id)
	var first := str(d.get("arrive_first", ""))
	if first != "" and not (st.get("flags", {}) as Dictionary).has(str(d.get("resident_after", ""))):
		return first
	for p in list(d_id):
		if bool((p as Dictionary).get("entry", false)):
			return str(p["id"])
	return str((list(d_id)[0] as Dictionary).get("id", "")) if not list(d_id).is_empty() else ""


## 지금 서 있는 장소 아이디(장소가 없는 구역이면 ""). 옛 저장(place 없음)은 들어서는 곳으로 본다.
static func current_id(st: Dictionary) -> String:
	var d_id := str(st.get("district", ""))
	if list(d_id).is_empty():
		return ""
	var pid := str(st.get("place", ""))
	if not find(d_id, pid).is_empty():
		return pid
	return arrive_id(d_id, st)


static func current(st: Dictionary) -> Dictionary:
	return find(str(st.get("district", "")), current_id(st))


## 행동 하나를 하는 장소(지금 장소에 있으면 그곳, 아니면 그 행동이 있는 열린 장소 중 처음). 없으면 "".
static func of_action(st: Dictionary, act_id: String) -> String:
	var d_id := str(st.get("district", ""))
	var here := current_id(st)
	var found := ""
	for p in list(d_id):
		var pd: Dictionary = p
		for a in pd.get("actions", []):
			if str((a as Dictionary).get("id", "")) == act_id and is_open(pd, st):
				if str(pd["id"]) == here:
					return here
				if found == "":
					found = str(pd["id"])
	return found


## 장소 장면 그림 키(장소 art, 없으면 구역 art).
static func art_key(st: Dictionary) -> String:
	var p := current(st)
	return str(p.get("art", "")) if str(p.get("art", "")) != "" else str(Rules.district(str(st.get("district", ""))).get("art", ""))


## 장소 칩 둘째 이름(장소 이름, 없으면 구역 대표 장소).
static func spot_name(st: Dictionary) -> String:
	var p := current(st)
	return str(p.get("name", "")) if not p.is_empty() else str(Rules.district(str(st.get("district", ""))).get("spot", ""))
