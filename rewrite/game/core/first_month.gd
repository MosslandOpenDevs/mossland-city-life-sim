class_name FirstMonth
## 일터 기억(GAME_DESIGN B2): 일터별 근무 횟수, 1·3·5회 담당 인물 대사, 5회 단골 등록, 6회부터 근무당 수당.
## 값과 대사는 data/first_month.json에서 읽는다. 상태는 GameState의 납작한 값(place_counts 등)에만 둔다.
## 근무 한 건이 끝나면 Actions가 after_work를 한 번 부른다(취소·조회·재로드는 증가 없음).


static func data() -> Dictionary:
	return Db.file("first_month")


static func cfg(place: String) -> Dictionary:
	return data()["places"].get(place, {})


static func steps() -> Array:
	var out: Array = []
	for v: Variant in data()["regular"]["steps"]:
		out.append(int(v))   # JSON 숫자는 실수라 Array.has(int)가 어긋난다
	return out


static func need() -> int:
	return int(data()["regular"]["count"])


static func bonus_amount() -> int:
	return int(data()["regular"]["bonus"])


static func text(key: String) -> String:
	return str(data()["text"][key])


## 문구의 {키}를 값으로 바꾼다.
static func fmt(t: String, vals: Dictionary) -> String:
	var out := t
	for k: String in vals:   # {키|이야/야} 모양은 앞 낱말 받침에 맞는 조사를 붙인다
		var tag := "{%s|" % k
		while out.contains(tag):
			var a := out.find(tag)
			var b := out.find("}", a)
			out = out.substr(0, a) + Fmt.josa(str(vals[k]), out.substr(a + tag.length(), b - a - tag.length())) + out.substr(b + 1)
	for k: String in vals:
		out = out.replace("{%s}" % k, str(vals[k]))
	return out


static func count(s: GameState, place: String) -> int:
	return int(s.place_counts.get(place, 0))


static func is_regular(s: GameState, place: String) -> bool:
	return s.regulars.has(place)


## 이 공고의 이번 근무에 붙는 단골 수당(6회차부터).
static func job_bonus(s: GameState, job: Dictionary) -> int:
	return bonus_amount() if count(s, str(job["place"])) >= need() else 0


## 성을 뺀 캐릭터 이름(대사의 {이름}).
static func short_name(s: GameState) -> String:
	return s.name.substr(1) if s.name.length() > 2 else s.name


static func place_name(place: String) -> String:
	return str(Db.place(place).get("name", place))


## 진행 표시 한 줄(GAME_DESIGN B2): "골목 카페 3/5". 5에서 표시를 멈춘다(빈 글).
static func progress_text(s: GameState, place: String, _job: Dictionary = {}) -> String:
	var n := count(s, place)
	if n >= need():
		return ""
	return fmt(text("progress"), {"장소": place_name(place), "c": n, "n": need()})


## 일터가 아닌 장소면 빈 글.
static func place_of_job_place(place: String) -> bool:
	return not cfg(place).is_empty()


## 단계 대사 한 줄: '서윤서 “소미 씨, 첫 주문 기억나요?”'(이름 뒤 빈칸 둘 대신 따옴표, 6편 테스트 하3)
static func dialogue(s: GameState, place: String, n: int) -> String:
	var c := cfg(place)
	if c.is_empty() or not (c["lines"] as Dictionary).has(str(n)):
		return ""
	return "%s “%s”" % [c["npc"], fmt(str(c["lines"][str(n)]), {"이름": short_name(s)})]


## 근무 한 건 처리(급여는 이미 받았다). 횟수 증가 → 수당 기록 → 첫 급여 기록 → 단계 대사·단골 등록 순서.
static func after_work(s: GameState, job: Dictionary, bonus: int, res: Dictionary) -> void:
	var place := str(job["place"])
	var n := count(s, place) + 1
	s.place_counts[place] = n
	if bonus > 0:
		s.month_log.append({"t": s.clock, "place": place, "amount": bonus})
	if s.month_first.is_empty():
		s.month_first = {"place": place, "t": s.clock}
	var mem: Dictionary = {}
	var key := "%s:%d" % [place, n]
	if steps().has(n) and not s.memory_seen.has(key):
		s.memory_seen.append(key)
		mem = {"place": place, "n": n, "line": dialogue(s, place, n), "who": str(cfg(place).get("npc", ""))}
	res["memory"] = mem
	res["place_count"] = n
	if n == need() and not s.regulars.has(place):
		s.regulars[place] = s.clock
		Life.record(s, "%s 단골 직원이 됐다. 다음부터 근무마다 %s이 더 붙는다." % [place_name(place), Fmt.won(bonus_amount())])


static func jobs_at(place: String) -> Array:
	var out: Array = []
	for j: Dictionary in Db.jobs():
		if str(j["place"]) == place:
			out.append(j)
	return out


## 옛 저장을 불러온 뒤: 장소별 횟수가 없으면 공고별 횟수로 복원한다(과거 수당은 소급하지 않는다). 정수가 실수가 된 값도 고친다.
static func fix_loaded(s: GameState, d: Dictionary) -> void:
	for k: String in ["place_counts", "regulars"]:
		var m: Dictionary = s.get(k)
		for key: String in m:
			m[key] = int(m[key])
	for k: String in ["month_first"]:
		var m2: Dictionary = s.get(k)
		if m2.has("t"):
			m2["t"] = int(m2["t"])
	for e: Dictionary in s.month_log:
		e["t"] = int(e["t"])
		e["amount"] = int(e["amount"])
	if not d.has("place_counts"):
		restore(s)


static func restore(s: GameState) -> void:
	var counts: Dictionary = {}
	var first_place := ""
	for id: String in s.job_counts:
		var n := int(s.job_counts[id])
		if n <= 0:
			continue
		var place := str(Db.job(id).get("place", ""))
		if place == "":
			continue
		if first_place == "":
			first_place = place
		counts[place] = int(counts.get(place, 0)) + n
	s.place_counts = counts
	for place: String in counts:
		var n2 := int(counts[place])
		if n2 >= need():
			s.regulars[place] = s.clock
		for st: int in steps():
			if n2 >= st:
				s.memory_seen.append("%s:%d" % [place, st])
	if first_place != "":
		var t := s.clock
		for e: Dictionary in s.ledger:
			if str(e["kind"]) == "income":
				t = int(e["t"])
				break
		s.month_first = {"place": first_place, "t": t}
