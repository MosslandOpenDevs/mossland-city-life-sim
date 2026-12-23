## 글자 판의 목록 출력: 상태, 할일, 공고, 집, 이동, 지갑, 기록, 캐릭터.
## 화면 코드(PlayScreen, JobsPage, HousesPage, MovePage, InfoPage)와 같은 core 함수를 써서 같은 내용을 만든다.

const CliText = preload("res://tools/cli_text.gd")



static func status(s: GameState) -> Array[String]:
	var c := Db.character(s.char_id)
	var out: Array[String] = []
	out.append("이름: %s (%d세) · 남은 인생 %d일" % [s.name, Life.age(s), Life.life_days_left(s)])
	out.append("시각: " + Fmt.when(s.clock))
	out.append("현금: %s (%s원)" % [Fmt.won(s.cash), Fmt.comma(s.cash)])
	out.append(CliText.stats_line(s))
	var pl := Db.place(s.location)
	out.append("위치: %s · %s%s" % [Db.district_name(str(pl.get("zone", ""))), pl.get("name", ""), " (지금 거처)" if Life.at_home(s) else ""])
	var home := Life.home_name(s)
	if s.home == "lodging":
		home += " (무료 %d일 남음)" % Life.lodging_days_left(s)
	out.append("거처: " + home)
	out.append("목표: %s · %s" % [Goal.text(s), Goal.side(s)])
	if Career.employed(s):
		out.append("직장: %s · %s (회당 %s)" % [Career.current_title(s), Db.place(str(Career.current(s)["place"])).get("name", ""), Fmt.won(int(Career.tier(Career.rank(s))["pay"]))])
	for place: String in s.place_counts:
		var pt := FirstMonth.progress_text(s, place)
		out.append("일터: " + (pt if pt != "" else "%s 단골" % FirstMonth.place_name(place)))
	out.append("다음 정산: %s" % Fmt.when(s.next_settle))
	if s.unpaid > 0:
		out.append("못 낸 주거비: " + Fmt.won(s.unpaid))
	out.append("장점: %s — %s" % [c["pro"]["name"], c["pro"]["text"]])
	out.append("단점: %s — %s" % [c["con"]["name"], c["con"]["text"]])
	var ab := PackedStringArray()
	for a: String in Db.file("characters")["abilities"]:
		ab.append("%s %.2f" % [a, float(s.abilities.get(a, 0.0))])
	out.append("능력: " + " · ".join(ab))
	var cr := PackedStringArray()
	for k: String in s.careers:
		cr.append("%s %s" % [k, Fmt.dur(int(s.careers[k]))])
	out.append("경력: " + (" · ".join(cr) if not cr.is_empty() else "아직 없어"))
	return out


static func characters() -> Array[String]:
	var out: Array[String] = ["[캐릭터 8명] `새 <id 또는 이름>`으로 시작"]
	for c: Dictionary in Db.characters():
		out.append("%s  %s (%s) · 시작금 %s · 장점 %s, 단점 %s · 추천 공고 %s" % [c["id"], c["name"], c["gender"], Fmt.won(int(c["cash"])), c["pro"]["name"], c["con"]["name"], c["rec_text"]])
	return out


# ---------- 할일 (메인 B와 같은 내용) ----------

## 번호를 붙일 수 있는 행동 목록 = 메인 행동칸(SCREEN_PLAN 12). 같은 상태면 늘 같은 순서다.
## 돌려주는 값: {"items": [{"label","spec","ok","why","sub"}], "hints": 화면 열기 칸 안내}
static func todo(s: GameState) -> Dictionary:
	var items: Array = []
	var hints: Array[String] = []
	for a: Dictionary in PlaceMenu.bottom_actions(s):
		if a.has("spec"):
			items.append({"label": str(a["label"]), "spec": a["spec"], "ok": a.get("ok", true), "why": str(a.get("why", "")), "sub": str(a.get("sub", ""))})
		elif str(a.get("open", "")) == "jobs":
			var place := str(a.get("place", ""))
			hints.append("%s → 아래 번호 또는 `공고 %s`" % [a["label"], Db.place(place).get("name", "")])
			for j: Dictionary in Db.jobs():
				if j["place"] == place:
					items.append({"label": "근무 · " + str(j["title"]), "spec": {"t": "work", "id": j["id"]}, "ok": true, "why": "", "sub": ""})
	return {"items": items, "hints": hints}


static func hint_of(s: GameState, spec: Dictionary) -> String:
	var p := Actions.preview(s, spec)
	if not p.has("end"):
		return ""
	var t := Fmt.dur(int(p["end"]) - s.clock)
	var cost := int(p.get("cost", 0))
	var txt := t if cost <= 0 else "%s · %s" % [t, Fmt.won(cost)]
	if str(spec.get("t", "")) == "work":
		txt = "%s~%s · %s" % [Fmt.rel(int(p["work_start"]), s.clock), Fmt.hhmm(int(p["end"])), Fmt.won(int(p.get("income", 0)))]
	if not p.get("ok", false):
		txt += " · 못 함: " + str(p.get("short", ""))   # 흐린 칸 안에 쓰는 같은 글
	return txt


static func todo_text(s: GameState) -> Array[String]:
	var d := todo(s)
	var out: Array[String] = []
	var pl := Db.place(s.location)
	out.append("[지금] %s · %s · %s%s" % [Fmt.when(s.clock), Db.district_name(str(pl.get("zone", ""))), pl.get("name", ""), " (지금 거처)" if Life.at_home(s) else ""])
	out.append("[띠] " + str(PlaceMenu.band(s)["text"]))
	out.append("[목표] %s · %s" % [Goal.text(s), Goal.side(s)])
	out.append("[행동칸] `하기 <번호>`로 실행, `보기 <번호>`로 미리보기%s" % (" · [?] 점 있음(`해설`)" if Helper.has_dot(s) else ""))
	var items: Array = d["items"]
	for i in items.size():
		var it: Dictionary = items[i]
		var tail := str(it["sub"]) if it["ok"] and str(it["sub"]) != "" else hint_of(s, it["spec"])
		if not it["ok"] and str(it["why"]) != "":
			tail = "못 함: " + str(it["why"])
		out.append("  %d) %s | %s" % [i + 1, it["label"], tail])
	for h: String in d["hints"]:
		out.append("  - " + h)
	var people := PlaceMenu.people_here(s)
	if not people.is_empty():
		var names := PackedStringArray()
		for pid: String in people:
			names.append("%s(`대화 %s`)" % [Db.person(pid).get("name", pid), pid])
		out.append("  - 사람: " + ", ".join(names))
	var tabs := PackedStringArray()
	for tb: Array in Db.file("main_ui")["tabs"]:
		if PlaceMenu.tab_open(s, str(tb[0])):
			tabs.append(str(tb[1]))
	out.append("[탭] %s · `이동` · `공고` · `집` · `귀가` · `기록` · `상태`" % " · ".join(tabs))
	return out


# ---------- 공고 ----------

## 인자: 정렬(보수·가까운·시간), 전체, 장소 이름. 기본은 오늘 출발해 일할 수 있는 것만, 시작 시각 순.
static func jobs(s: GameState, args: PackedStringArray) -> Array[String]:
	var all := false
	var sort := "time"
	var place := ""
	for a: String in args:
		match a:
			"보수", "보수순":
				sort = "pay"
			"가까운", "가까운순", "거리":
				sort = "near"
			"시간", "시간순":
				sort = "time"
			"전체":
				all = true
			_:
				place = a
	var rows: Array = []
	for j: Dictionary in Db.jobs():
		var pn: String = Db.place(str(j["place"])).get("name", "")
		if place != "" and not (pn.contains(place) or str(j["place"]) == place):
			continue
		var p := Actions.preview(s, {"t": "work", "id": j["id"]})
		if not p.has("work_start"):
			continue
		if not all and place == "" and not p["today"]:
			continue
		rows.append({"job": j, "p": p, "place": pn})
	match sort:
		"pay":
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["p"]["income"]) > int(b["p"]["income"]))
		"near":
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["p"]["travel"]) < int(b["p"]["travel"]))
		_:
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["p"]["work_start"]) < int(b["p"]["work_start"]))
	var out: Array[String] = ["[공고 %d개 · %s] `보기 <id>`, `하기 <id>` (놓친 공고는 `다음` 붙임)" % [rows.size(), ("전체" if all or place != "" else "지금 출발해 오늘 일할 수 있는 것") + ", " + {"pay": "보수순", "near": "가까운 순", "time": "시간순"}[sort]]]
	for r: Dictionary in rows:
		var j: Dictionary = r["job"]
		var p: Dictionary = r["p"]
		var st := int(p["work_start"])
		var day := "" if p["today"] else ("내일 " if Fmt.day_of(st) == Fmt.day_of(s.clock) + 1 else "%d일 차 " % Fmt.day_of(st))
		var line := "  [%s] %s · %s | %s%s~%s | %s | 도보 %s | 체력 -%d" % [j["id"], r["place"], j["title"], day, Fmt.hhmm(st), Fmt.hhmm(int(p["end"])), Fmt.won(int(p["income"])), Fmt.dur(int(p["travel"])), int(WorkCalc.hp_cost(s, j))]
		if p.get("locked", false):
			line += " | 잠김: " + str(p["need_text"])
		elif not p.get("ok", false):
			line += " | 못 함: " + str(p.get("short", ""))
		out.append(line)
	if rows.is_empty():
		out.append("  지금 출발해서 오늘 일할 수 있는 공고가 없어. `공고 전체`로 내일 이후 공고를 볼 수 있어.")
	return out


# ---------- 집 ----------

static func _field(type: String) -> String:
	return {"monthly": "deposit", "jeonse": "jeonse", "sale": "sale"}[type]


static func type_of(word: String) -> String:
	return {"월세": "monthly", "전세": "jeonse", "매매": "sale"}.get(word, "")


## 집 id나 이름으로 찾는다. 못 찾으면 빈 사전.
static func find_house(q: String) -> Dictionary:
	var h := Db.house(q)
	if not h.is_empty():
		return h
	for o: Dictionary in Db.houses():
		if str(o["name"]) == q:
			return o
	for o: Dictionary in Db.houses():
		if str(o["name"]).contains(q):
			return o
	return {}


static func houses(s: GameState, args: PackedStringArray) -> Array[String]:
	var type := "monthly"
	var zone := ""
	var by_cost := true
	var detail: Dictionary = {}
	for a: String in args:
		if type_of(a) != "":
			type = type_of(a)
		elif a == "비용순":
			by_cost = true
		else:
			var z := ""
			for d: Dictionary in Db.districts():
				if d["name"] == a or d["id"] == a:
					z = d["id"]
			if z != "":
				zone = z
			else:
				detail = find_house(a)
				if detail.is_empty():
					return ["못 함: `%s` 집이나 지역을 찾지 못했어. `집`으로 목록을 봐." % a]
	if not detail.is_empty():
		return house_detail(s, detail, type)
	var f := _field(type)
	var rows: Array = []
	for h: Dictionary in Db.houses():
		if h.get(f) == null or (zone != "" and h["zone"] != zone):
			continue
		rows.append(h)
	if by_cost:
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a[f]) < int(b[f]))
	var out: Array[String] = ["[집 · %s %d채] 지금 가진 돈 %s · %s" % [Life.type_name(type), rows.size(), Fmt.won(s.cash), Goal.text(s)]]
	out.append("  `집 <id>`로 상세, `목표 <id>`로 목표 저장, `계약 <id>`로 계약")
	for h: Dictionary in rows:
		var price := ""
		match type:
			"monthly":
				price = "보증금 %s · 월세 %s" % [Fmt.won(int(h["deposit"])), Fmt.won(int(h["rent"]))]
			"jeonse":
				price = "전세금 %s" % Fmt.won(int(h["jeonse"]))
			"sale":
				price = "매매 %s" % Fmt.won(int(h["sale"]))
		var need := Life.need_for(h, type)
		out.append("  [%s] %s · %s %d등급%s | %s | %s" % [h["id"], h["name"], Db.district_name(str(h["zone"])), int(h["grade"]),
			" · 목표" if s.goal_house == str(h["id"]) else "", price, "계약금 충분" if s.cash >= need else "부족 " + Fmt.won(need - s.cash)])
	return out


static func house_detail(s: GameState, h: Dictionary, type: String) -> Array[String]:
	if h.get(_field(type)) == null:
		type = Life.goal_type(h)
	var need := Life.need_for(h, type)
	var out: Array[String] = ["[집 상세] %s · %s [%s]" % [Db.district_name(str(h["zone"])), h["name"], h["id"]], str(h["desc"])]
	out.append("등급 · 특화: %d등급 · %s 효과 조금 더" % [int(h["grade"]), {"meal": "식사", "hobby": "취미", "sleep": "수면", "exercise": "운동", "rest": "휴식", "study": "공부"}.get(str(h["special"]), str(h["special"]))])
	var kinds := PackedStringArray()
	for t: String in Life.contract_types(h):
		kinds.append(Life.type_name(t))
	out.append("계약: %s  (가능한 계약: %s)" % [Life.type_name(type), "·".join(kinds)])
	out.append("지금 가진 돈: " + Fmt.won(s.cash))
	out.append("계약까지 필요한 돈: " + (Fmt.won(need - s.cash) if need > s.cash else "충분해 (%s)" % Fmt.won(need)))
	if type == "monthly":
		out.append("보증금: %s · 30일을 모두 거주할 때 월세 %s" % [Fmt.won(need), Fmt.won(Life.rent_period(h))])
		out.append("다음 월세 · 첫 납부일: " + Life.rent_note(s, h))
	elif type == "jeonse":
		out.append("전세금: %s · 월세 없음" % Fmt.won(need))
	else:
		out.append("매매 기준가: %s (1편은 대출 없이 현금만)" % Fmt.won(need))
	if not s.contract.is_empty():
		out.append("이미 계약한 집이 있어. 이사는 다음 편에서 열린다.")
	return out


# ---------- 이동·지갑·기록 ----------

static func moves(s: GameState) -> Array[String]:
	var here := Db.place(s.location)
	var out: Array[String] = ["[이동] 현재 위치 %s %s · `이동 <장소 이름 또는 id>`로 걸어가기, `보기 이동 <장소>`로 미리보기" % [Db.district_name(str(here.get("zone", ""))), here.get("name", "")]]
	var places: Array = Db.places().duplicate()
	if s.home.begins_with("house:"):
		places.append(Db.place(s.home))
	for p: Dictionary in places:
		var m := Travel.minutes(s.location, str(p["id"]), s)
		var mark := " · 내 거처" if p["id"] == Life.home_place(s) else ""
		out.append("  [%s] %s · %s%s | %s | %s" % [p["id"], Db.district_name(str(p.get("zone", ""))), p["name"], mark, "여기" if str(p["id"]) == s.location else "도보 " + Fmt.dur(m), p.get("desc", "")])
	return out


static func wallet(s: GameState) -> Array[String]:
	var out: Array[String] = ["[지갑] 가용 현금 " + Fmt.won(s.cash)]
	var expect := int(Bank.next_due(s)["total"])
	out.append("다음 정산: %s · 예상 %s · 순자산 %s" % [Fmt.when(s.next_settle), Fmt.won(expect), Fmt.won(Bank.net_worth(s))])
	if not s.contract.is_empty():
		out.append("보증금: %s · 반환 예정 %s" % [Fmt.won(int(s.contract.get("deposit", 0))), Fmt.won(HomeBenefit.refund(s))])
		out.append("계산 근거: 30일 청구 %s × 산 기간 ÷ 30일" % Fmt.won(int(s.contract.get("rent_period", 0))))
	else:
		out.append("계약한 집이 없어 주거비가 없어.")
	if s.unpaid > 0:
		out.append("못 낸 주거비: " + Fmt.won(s.unpaid))
	out.append("최근 입출금 (최근 30건)")
	var n := 0
	for i in range(s.ledger.size() - 1, -1, -1):
		var e: Dictionary = s.ledger[i]
		out.append("  %s %s %s" % [Fmt.when(int(e["t"])), e["text"], Fmt.signed_won(int(e["amount"]))])
		n += 1
		if n >= 30:
			break
	if n == 0:
		out.append("  아직 없어.")
	return out


static func records(s: GameState, limit: int = 30) -> Array[String]:
	var out: Array[String] = []
	if not s.last_result.is_empty():
		out.append("마지막으로 한 일: %s · %s" % [Fmt.when(int(s.last_result.get("t", 0))), s.last_result.get("title", "")])
	out.append("[기록] 최근 것부터")
	var n := 0
	for i in range(s.records.size() - 1, -1, -1):
		var r: Dictionary = s.records[i]
		out.append("  %s%s %s" % ["(새 소식) " if i >= s.news_seen else "", Fmt.when(int(r["t"])), r["text"]])
		n += 1
		if n >= limit:
			break
	s.news_seen = s.records.size()
	return out
