class_name Helper
## [?] 해설자 김새봄(design/HELPER_SCRIPT.md). 누를 때만 대본 한 행을 고른다. 시간·돈·행동은 바뀌지 않는다.
## 순서: 지금 위험(H12→H13→H2→H3→H16) 중 안 읽은 것 → 최근 생긴 안 읽은 사건(같은 때면 작은 번호) →
## 다 읽었으면 지금 위험 또는 마지막 주제 반복 → 아무것도 없으면 H1 둘째 문장.


static func data() -> Dictionary:
	return Db.file("helper")


static func line(id: String) -> String:
	return str(data()["lines"].get(id, ""))


static func who() -> String:
	return str(data()["who"])


static func _num(id: String) -> int:
	return int(id.substr(1))


## 지금 이어지는 위험인가(상태에서 바로 판정).
static func risk(s: GameState, id: String) -> bool:
	var low := float(Db.rules()["first_room"]["low"])
	match id:
		"H12":
			var left := s.lodging_until - s.clock
			return s.home == "lodging" and s.contract.is_empty() and left > 0 and left <= int(data()["lodging_warn_days"]["value"]) * Life.DAY
		"H13":
			return s.home == "bench"
		"H2":
			return s.full <= low
		"H3":
			return s.hp <= low
		"H16":
			return Bond.open(s) and s.happy <= low   # 6편 행복 공개 뒤에만
	return false


static func _risks(s: GameState) -> Array:
	var out: Array = []
	for id: String in data()["risk_order"]:
		if risk(s, id):
			out.append(id)
	return out


## 사건이 처음 생겼을 때 한 번 부른다(이미 생긴 적 있으면 무시).
static func note(s: GameState, id: String) -> void:
	if s.helper_seen.has(id):
		return
	s.helper_seen = s.helper_seen + [id]
	s.helper_new = s.helper_new + [{"id": id, "t": s.clock, "o": s.helper_seen.size()}]   # o: 발생 순서(같은 시각이면 나중 것 먼저)


## 상태가 풀린 점을 지운다(첫 근무 뒤 H1, 풀린 위험의 읽음 표시).
static func tidy(s: GameState) -> void:
	var risks := _risks(s)
	s.helper_read = s.helper_read.filter(func(id: String) -> bool: return risks.has(id))
	if s.shifts_total > 0:
		s.helper_new = s.helper_new.filter(func(e: Dictionary) -> bool: return str(e["id"]) != "H1")


## 점을 보일까(안 읽은 위험이나 사건이 있음).
static func has_dot(s: GameState) -> bool:
	for id: String in _risks(s):
		if not s.helper_read.has(id):
			return true
	for e: Dictionary in s.helper_new:
		if str(e["id"]) != "H1" or s.shifts_total == 0:
			return true
	return false


## [?]를 눌렀을 때: 읽을 한 행 {"id", "who", "line"}. 읽음으로 표시한다.
static func pick(s: GameState) -> Dictionary:
	tidy(s)
	var risks := _risks(s)
	var id := ""
	for r: String in risks:
		if not s.helper_read.has(r):
			id = r
			s.helper_read = s.helper_read + [r]
			break
	if id == "" and not s.helper_new.is_empty():
		var ev: Array = s.helper_new.duplicate()
		ev.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["t"]) != int(b["t"]):
				return int(a["t"]) > int(b["t"])
			if a.has("o") and b.has("o"):   # 같은 시각: 저장된 발생 순서의 역순(방금 한 행동과 잇는다, 2026-12-22 결정)
				return int(a["o"]) > int(b["o"])
			return _num(str(a["id"])) < _num(str(b["id"])))   # 순서를 모르는 옛 기록끼리만 작은 번호 먼저
		id = str(ev[0]["id"])
		s.helper_new = s.helper_new.filter(func(e: Dictionary) -> bool: return str(e["id"]) != id)
	if id == "":
		id = risks[0] if not risks.is_empty() else s.helper_last
	var text := Bond.helper_text(s, id, line(id)) if id != "" else ""
	if text == "":
		id = "H1"
		var h1 := line("H1")
		text = h1.substr(h1.find(".") + 2) if h1.contains(". ") else h1   # 아무 조건도 없으면 H1의 둘째 문장
	s.helper_last = id
	return {"id": id, "who": who(), "line": text}
