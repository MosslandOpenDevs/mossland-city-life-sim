## 시뮬 전략 `career`의 정규직 길 찾기(2편). 알바로 직군 경력·능력을 쌓아 자기에게 맞는 진로에 지원하고, 조건이 되면 승진한다.
## basic과 같은 습관(식사·잠·집)을 쓰되 일만 정규직 중심이다. 결정적이며 core의 미리보기만 쓴다.

## 캐릭터별 목표 진로(시작 능력·알바가 맞는 곳). 기획에 없는 시뮬 가정이다.
const TARGET := {"jihan": "mart", "haewon": "hotel", "dogyeom": "mart", "somi": "hotel", "taeo": "logistics", "narae": "logistics", "geonu": "mart", "yuri": "hotel"}   # 모집은 대표 3곳만
const TRAIN_HP := 60.0
const TRAIN_FULL := 40.0


static func target(s: GameState) -> Dictionary:
	return Career.find(str(TARGET.get(s.char_id, "hotel")))


## 정규직 쪽 다음 행동. 비면 basic의 알바 선택으로 넘어간다.
## st는 cli_strategies.gd 스크립트(서로 불러오면 순환이라 넘겨 받는다).
static func next(s: GameState, bench_only: bool, st: GDScript) -> Dictionary:
	if bench_only or not Career.open(s):
		return {}
	if Career.employed(s):
		return _employed(s, st)
	var c := target(s)
	var ap := {"t": "career", "op": "apply", "career": str(c["id"])}
	if bool(Actions.preview(s, ap).get("ok", false)):
		return ap
	var adv := Career.advice(s, c, 0)
	var k := Career.check(s, c, 0)
	if not bool(k["ab_ok"]) and str(adv["act"]) != "" and s.hp >= TRAIN_HP and s.full >= TRAIN_FULL:
		var tp := {"t": "act", "id": str(adv["act"])}
		if bool(Actions.preview(s, tp).get("ok", false)):
			return tp
	return {}


static func _employed(s: GameState, st: GDScript) -> Dictionary:
	var pr := {"t": "career", "op": "promote"}
	if bool(Actions.preview(s, pr).get("ok", false)):
		return pr
	var work := Career.work_spec(s)
	var p := Actions.preview(s, work)
	if bool(p.get("ok", false)):
		if int(p["wait"]) >= 240 and s.hp < 90.0:
			var z: Dictionary = st.sleep_spec(s, false)
			if not z.is_empty():
				return z
		return work
	if (p.get("fix", []) as Array).has("food"):
		return st.meal(s, false)
	if (p.get("fix", []) as Array).has("rest"):
		var z2: Dictionary = st.recover(s, false)
		return z2 if not z2.is_empty() else st.wait_spec(s)
	return {}
