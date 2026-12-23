class_name Album
## 7편 앨범 사진 네 장(GAME_DESIGN 7 표·'7편 구현 보충' [시험값], data/ending.json photos).
##   저녁(dinner): 첫 급여 뒤 첫 유료 식사 완료(집밥·사 먹기·국밥 코스, 무료식 제외)
##   입주(home): 첫 유료 주거 계약 입주(월세·전세·매매)
##   납부(calendar): 해당 회차 양수 청구 합계를 그 정산에서 다 내서 미납 0
##   마지막(last): 은퇴·자연사 확정 때. 이번 생 '함께한 약속' 기록일이 가장 늦은 친구 한 명과(동률은 연락처 순서), 없으면 독사진(codex 3e57fcf).
##     은퇴한 인생은 이름·글을 따로 쓴다(data photos.last.retire, Claude 임시 [시험값]).
## 장면마다 최초 시각·장소·인물·문구를 한 번만 고정한다(인생 ID별 상태 안). 앞 세 장이 공개 업적(달성 수 × 100 ÷ 3점).
## 화면과 떨어진 계산만 한다.


static func defs() -> Array:
	return Ending.data()["photos"]


static func def(id: String) -> Dictionary:
	for d: Dictionary in defs():
		if str(d["id"]) == id:
			return d
	return {}


static func get_photo(photos: Array, id: String) -> Dictionary:
	for p: Dictionary in photos:
		if str(p.get("id", "")) == id:
			return p
	return {}


static func has(s: GameState, id: String) -> bool:
	return not get_photo(s.photos, id).is_empty()


## 공개 업적으로 세는 사진 수(앞 세 장).
static func scored_count(s: GameState) -> int:
	return scored_in(s.photos)


static func scored_in(photos: Array) -> int:
	var n := 0
	for p: Dictionary in photos:
		if bool(def(str(p.get("id", ""))).get("scored", false)):
			n += 1
	return n


static func place_name(place: String) -> String:
	if place.begins_with("house:"):
		return str(Db.house(place.substr(6)).get("name", ""))
	if place == "bench":
		return "중앙공원 벤치"
	return str(Db.place(place).get("name", place))


## 한 장을 고정한다(이미 있으면 그대로). who는 사진 속 이름들(나 먼저).
static func add(s: GameState, id: String, place: String, who: Array, caption: String = "", t: int = -1) -> bool:
	if has(s, id) or not s.ended.is_empty():
		return false
	var d := def(id)
	var at := s.clock if t < 0 else t
	var rec := {"id": id, "t": at, "place": place, "place_name": place_name(place), "who": [s.name] + who,
		"age": Ending.age_at(at), "caption": caption if caption != "" else str(d.get("caption", "")), "name": str(d.get("name", ""))}
	s.photos = s.photos + [rec]
	var keep := s.clock
	s.clock = at   # 기록 날짜는 사진 날짜와 같게(옛 저장 복원은 지난 시각, 7편 테스트 중4)
	Life.record(s, "사진 · %s: %s" % [rec["name"], rec["caption"]])
	s.clock = keep
	return true


# ---------- 조건(Actions·Life가 부른다) ----------

## 식사·코스 하나를 마친 뒤: 직접 낸 끼니이고 첫 급여를 받은 뒤면 저녁 사진.
static func on_done(s: GameState, p: Dictionary) -> void:
	if has(s, "dinner") or s.shifts_total <= 0 or int(p.get("cost", 0)) <= 0:
		return
	var kind := str(p.get("kind", ""))
	if kind == "meal":
		add(s, "dinner", s.location, [])
	elif kind == "outing" and bool(Bond.course(str(p.get("course", ""))).get("meal", false)):
		var who: Array = []
		if str(p.get("with", "")) != "":
			who.append(str(Bond.person(str(p["with"])).get("name", "")))
		add(s, "dinner", "market_food", who)


## 계약 입주 뒤: 첫 유료 주거 계약이면 입주 사진(그 집).
static func on_contract(s: GameState) -> void:
	if not has(s, "home") and s.home.begins_with("house:"):
		add(s, "home", s.home, [])


## 30일 정산 직후: 이번 회차 양수 청구를 다 냈으면 납부 사진(정산 당시 장소). 나중에 갚은 것은 세지 않는다.
static func on_settle(s: GameState, charged: int, at: int) -> void:
	if charged > 0 and s.unpaid == 0 and not has(s, "calendar"):
		add(s, "calendar", s.location, [], "", at)


## 끝낼 때: 마지막 사진(종료 장소). 약속 친구가 있으면 둘, 없으면 혼자. 은퇴면 은퇴 이름·글.
static func take_last(s: GameState, reason: String = "natural") -> void:
	if has(s, "last"):
		return
	var d := def("last")
	var txt: Dictionary = d.get("retire", d) if reason == "retire" else d
	var mate := last_mate(s)
	var who: Array = [s.name]
	if mate != "":
		who.append(str(Bond.person(mate).get("name", mate)))
	var rec := {"id": "last", "t": s.clock, "place": s.location, "place_name": place_name(s.location), "who": who, "age": Life.age(s),
		"caption": str(txt.get("caption_pair" if mate != "" else "caption", d.get("caption", ""))), "name": str(txt.get("name", d.get("name", "")))}
	s.photos = s.photos + [rec]


## '함께한 약속' 기록일이 가장 늦은 사람 id(동률은 연락처 순서 앞), 없으면 "".
static func last_mate(s: GameState) -> String:
	var best := ""
	var bt := -1
	for p: Dictionary in Bond.people():
		var pid := str(p["id"])
		var e: Dictionary = s.bonds.get(pid, {})
		if e.has("promise") and int(e["promise"]) > bt:
			best = pid
			bt = int(e["promise"])
	return best


## 이번 행동으로 새로 찍힌 사진을 보상 줄로 붙인다(무대 반응·띠).
static func reward(s: GameState, n0: int, res: Dictionary) -> void:
	for i in range(n0, s.photos.size()):
		var ph: Dictionary = s.photos[i]
		if str(ph["id"]) == "last":
			continue
		if not res.has("rewards"):
			res["rewards"] = []
		(res["rewards"] as Array).append({"id": "photo", "photo": str(ph["id"]), "text": Ending.ui("photo_band").replace("{이름}", str(ph["name"]))})


## 7편 전 저장: 날짜와 조건이 입증되는 사진만. 첫 방 계약 시각과 지금 계약이 같은 집이면 입주 사진.
static func restore_old(s: GameState) -> void:
	if s.first_room >= 0 and not s.contract.is_empty() and int(s.contract.get("start", -1)) == s.first_room:
		add(s, "home", "house:" + str(s.contract["house"]), [], "", s.first_room)
	_restore_dinner(s)


## 장부로 입증되는 첫 급여 뒤 첫 유료 끼니(집밥·사 먹기·식사 코스, 동행이어도 내가 냈으면 인정).
static func _restore_dinner(s: GameState) -> void:
	if has(s, "dinner"):
		return
	var meals := {}   # 장부 글 → 장소
	for a: Dictionary in Db.file("activities")["list"]:
		if str(a.get("kind", "")) == "meal" and int(a.get("per_unit", 0)) > 0:
			var where: Array = a.get("places", [])
			meals[str(a["label"])] = str(where[0]) if not where.is_empty() else "home"
	for c: Dictionary in Bond.courses():
		if bool(c.get("meal", false)):
			meals[str(c["name"])] = "market_food:" + str(c["id"])
	var paid := -1
	for e: Dictionary in s.ledger:
		if paid < 0:
			if str(e.get("kind", "")) == "income" and int(e.get("amount", 0)) > 0:
				paid = int(e["t"])
			continue
		if int(e.get("amount", 0)) >= 0:
			continue
		var head := str(e.get("text", "")).get_slice(" · ", 0)
		if not meals.has(head):
			continue
		var place := str(meals[head])
		var who: Array = []
		if place.begins_with("market_food:"):
			var mate := _meal_mate(s, place.substr(12), int(e["t"]))
			if mate != "":
				who.append(str(Bond.person(mate).get("name", mate)))
			place = "market_food"
		elif place == "home":
			place = s.home if s.home != "" else s.location
		add(s, "dinner", place, who, "", int(e["t"]))
		return


## 그 끼니 코스를 같이 간 사람(휴일 기록에서 장부 시각 뒤 코스 길이 안).
static func _meal_mate(s: GameState, cid: String, t: int) -> String:
	var mins := int(Bond.course(cid).get("minutes", 0))
	for b: Dictionary in s.bond_log:
		if str(b.get("course", "")) == cid and int(b.get("t", -1)) >= t and int(b["t"]) <= t + mins + 60:
			return str(b.get("with", ""))
	return ""
