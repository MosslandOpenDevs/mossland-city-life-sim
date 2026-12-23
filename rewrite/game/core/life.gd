class_name Life
## 인생 시작, 거처, 목표, 시간 경계(숙소 만료·30일 정산), 장부.

const DAY := 1440


static func new_state(char_id: String) -> GameState:
	var c := Db.character(char_id)
	var st: Dictionary = Db.rules()["start"]
	var s := GameState.new()
	s.char_id = char_id
	s.name = c.get("name", "")
	s.clock = int(st["clock_min"])
	s.hp = float(st["hp"])
	s.hp_max = float(st["hp_max"])
	s.full = float(st["full"])
	s.full_max = float(st["full_max"])
	s.happy = float(st["happy"])
	s.happy_max = float(st["happy_max"])
	s.cash = int(c.get("cash", 0))
	var base := float(Db.file("characters")["ability_note"]["base"])
	for a: String in Db.file("characters")["abilities"]:
		s.abilities[a] = base + float(c.get("bonus", {}).get(a, 0))
	s.location = "lodging"
	s.home = "lodging"
	s.visited = ["ondeul"]
	var free_days := int(Db.rule("free_lodging_days"))
	s.lodging_until = s.clock + free_days * DAY
	s.last_settle = s.clock
	s.next_settle = s.clock + int(Db.rule("settle_every_days")) * DAY
	s.seed = randi()
	s.last_wake = s.clock   # 1일 06시 기상으로 시작해 20시부터 잘 수 있다(DECISIONS 1~3편 테스트 7)
	Helper.note(s, "H1")
	Ending.init(s)   # 7편: 인생 ID와 행복 측정 시작점
	record(s, "%s 모스랜드 시티에 왔다. 새봄 임시 숙소는 %d일 동안 무료." % [Fmt.josa(s.name, "이/가"), free_days])
	return s


static func age(s: GameState) -> int:
	return Ending.age_at(s.clock)


static func life_days_left(s: GameState) -> int:
	var a: Dictionary = Db.rules()["age"]
	var total := (int(a["end"]) - int(a["start"])) * int(a["days_per_year"])
	var used := (s.clock - int(Db.rules()["start"]["clock_min"])) / DAY
	return total - used


static func home_place(s: GameState) -> String:
	if s.home == "bench":
		return "park"
	return s.home


static func at_home(s: GameState) -> bool:
	return s.location == home_place(s)


static func home_name(s: GameState) -> String:
	if s.home == "bench":
		return "중앙공원 벤치"
	return Db.place(s.home).get("name", "")


static func home_grade(s: GameState) -> int:
	if s.home.begins_with("house:"):
		return int(Db.house(s.home.substr(6)).get("grade", 1))
	return 1


static func home_special(s: GameState) -> String:
	if s.home.begins_with("house:"):
		return str(Db.house(s.home.substr(6)).get("special", ""))
	return ""


## 집 행동 효과 배율(등급 x 특화).
static func home_mult(s: GameState, kind: String) -> float:
	var g: Dictionary = Db.rules()["grade_mult"]
	var m := float(g.get(str(home_grade(s)), 1.0))
	if home_special(s) == kind:
		m *= float(g["special"])
	return m


static func lodging_days_left(s: GameState) -> int:
	if s.home != "lodging":
		return 0
	return maxi(0, int(ceil((s.lodging_until - s.clock) / float(DAY))))


# ---------- 목표 주택 ----------

static func contract_types(h: Dictionary) -> Array:
	var out: Array = []
	if h.get("deposit") != null:
		out.append("monthly")
	if h.get("jeonse") != null:
		out.append("jeonse")
	if h.get("sale") != null:
		out.append("sale")
	return out


static func need_for(h: Dictionary, type: String) -> int:
	match type:
		"monthly":
			return int(h["deposit"])
		"jeonse":
			return int(h["jeonse"])
		"sale":
			return int(h["sale"])
	return 0


static func type_name(type: String) -> String:
	return {"monthly": "월세", "jeonse": "전세", "sale": "매매"}.get(type, type)


## 30일마다 청구되는 월세(경제 B: 30일에 한 달치, 환산 없음).
static func rent_period(h: Dictionary) -> int:
	if h.get("rent") == null:
		return 0
	return int(h["rent"])


## 집 상세용: 월세와 첫 납부일 글. 계약하면 지금 정산일(무료 숙소 만료·30일 정산)에 산 기간만큼 청구된다.
static func rent_note(s: GameState, h: Dictionary) -> String:
	return "%s · %s에 산 기간만큼" % [Fmt.won(rent_period(h)), Fmt.when(s.next_settle)]


## 목표 집의 기본 계약(가장 싼 계약).
static func goal_type(h: Dictionary) -> String:
	var types := contract_types(h)
	var best := ""
	for t: String in types:
		if best == "" or need_for(h, t) < need_for(h, best):
			best = t
	return best


static func goal_info(s: GameState) -> Dictionary:
	if s.goal_house == "":
		return {}
	var h := Db.house(s.goal_house)
	if h.is_empty():
		return {}
	var t := goal_type(h)
	var need := need_for(h, t)
	return {"house": h, "type": t, "need": need, "deficit": maxi(0, need - s.cash), "ok": s.cash >= need}


# ---------- 장부와 기록 ----------

static func ledger(s: GameState, kind: String, amount: int, text: String) -> void:
	if amount == 0:
		return
	s.ledger.append({"t": s.clock, "kind": kind, "amount": amount, "text": text})


static func record(s: GameState, text: String) -> void:
	s.records.append({"t": s.clock, "text": text})


## 수입을 받는다. 못 낸 주거비가 있으면 먼저 갚는다.
static func receive(s: GameState, amount: int, text: String, kind: String = "income") -> void:
	s.cash += amount
	ledger(s, kind, amount, text)
	if s.unpaid > 0:
		var pay := mini(s.unpaid, s.cash)
		s.cash -= pay
		s.unpaid -= pay
		ledger(s, "rent", -pay, "밀린 주거비 납부")


static func spend(s: GameState, amount: int, text: String, kind: String = "expense") -> void:
	if amount <= 0:
		return
	s.cash -= amount
	ledger(s, kind, -amount, text)


# ---------- 시간 경계 ----------

static func rent_due(s: GameState, a: int, b: int) -> int:
	if s.contract.is_empty() or s.contract.get("type") != "monthly":
		return 0
	var from := maxi(a, int(s.contract["start"]))
	if b <= from:
		return 0
	var period := int(s.contract["rent_period"])
	var per := int(Db.rule("settle_every_days")) * DAY
	return int(round(period * float(b - from) / per))


## t0(제외)~t1(포함) 사이의 숙소 만료·가게 마감·정산을 시각 차례로 처리한다. 같은 시각이면 가게 마감이 정산보다 먼저다(GAME_DESIGN 7).
static func pass_boundaries(s: GameState, t0: int, t1: int) -> void:
	var guard := 0
	while guard < 1000:
		guard += 1
		var exp_t := s.lodging_until if s.home == "lodging" else -1
		var due_exp := exp_t > t0 and exp_t <= t1
		var due_set := s.next_settle > t0 and s.next_settle <= t1
		var shop_t := Shop.next_close_at(s)
		var due_shop := shop_t > t0 and shop_t <= t1
		var nt := Ending.next_notice(s)   # 7편: 끝 예고(30일 전·하루 전)는 같은 시각의 다른 경계보다 먼저 남긴다
		var note_t := int(nt.get("t", -1))
		if note_t >= 0 and note_t <= t0:   # 이미 지난 예고(시각을 직접 옮긴 경우)는 조용히 넘긴다
			s.life_notes = s.life_notes + [str(nt["id"])]
		elif note_t > t0 and note_t <= t1 and (not due_shop or note_t <= shop_t) and (not due_exp or note_t <= exp_t) and (not due_set or note_t <= s.next_settle):
			Ending.notice(s, nt)
		elif due_shop and (not due_exp or shop_t < exp_t) and (not due_set or shop_t <= s.next_settle):
			var keep := s.clock
			s.clock = shop_t
			Shop.close_one(s)   # 5편: 직전 영업일 마감(자리를 비워도 손익이 쌓인다)
			s.clock = keep
		elif due_exp and (not due_set or exp_t <= s.next_settle):
			_expire(s)
		elif due_set:
			_settle(s, s.next_settle)
		else:
			break


## 순자산을 이루는 몫(돈 탭 Bank.net_worth와 같은 식): 현금 · 집(정리 값) · 차 · 주식 · 가게(통장 + 처분가). 합이 net_worth.
static func worth_parts(s: GameState) -> Dictionary:
	var nw := Bank.net_worth(s)
	var car := Bank.car_sale_value(s)
	var stock := Market.value(s)
	var shop := Shop.value(s)
	return {"net_worth": nw, "w_cash": s.cash, "w_home": nw - s.cash - car - stock - shop, "w_car": car, "w_stock": stock, "w_shop": shop}


static func _expire(s: GameState) -> void:
	s.home = "bench"
	var keep := s.clock
	s.clock = s.lodging_until
	record(s, "무료 숙소 기간이 끝났다. 이제 중앙공원 벤치가 집이다.")
	s.clock = keep
	Helper.note(s, "H13")


## 쓰러짐(단순화 A2·균형 a0c3310, 시험값): 체력이 양수에서 0이 되면 다음 달력날 06시에 지금 거처에서 체력 30·행복 -10으로 깨고, 4시간(10시 전)은 근무를 시작할 수 없다.
## 포만은 지난 시간만큼 줄고(최저 0), 정산·만료는 그대로 지나간다. 벌금·몰수 없음. 기상 기록을 바꾼다.
static func collapse(s: GameState, res: Dictionary) -> void:
	var c: Dictionary = Db.rules()["collapse"]
	var wake := (int(floor(s.clock / float(DAY))) + 1) * DAY + int(c["wake_hour"]) * 60
	var t0 := s.clock
	if wake > Ending.end_at(s):   # 7편: 강제 경과도 끝 시각에서 멈춘다. 즉시 불이익(행복)은 그대로, 기상 회복은 없다
		Ending.collapse_cut(s, res, t0)
		return
	var decay := float(Db.rule("full_decay_per_hour")) * Traits.mult(s, "full_decay_mult") * (wake - t0) / 60.0
	s.full = maxf(0.0, s.full - decay)
	s.clock = wake
	pass_boundaries(s, t0, wake)
	Happy.advance(s, t0, wake)   # 6편: 깨는 06시까지의 행복 자연 감소가 먼저, 쓰러짐 −10은 그 뒤
	s.location = home_place(s)
	s.hp = float(c["hp"])
	s.happy = clampf(s.happy + float(c.get("happy", 0.0)), 0.0, s.happy_max)
	s.no_work_until = wake + int(c.get("no_work_hours", 0)) * 60
	s.last_wake = wake
	s.worked_since_rest = false
	var txt := str(Db.file("main_ui")["collapse"]).replace("{시각}", Fmt.hhmm(wake)).replace("{장소}", home_name(s))   # 띠는 짧게, 날짜는 시계와 상세 기록에(2026-12-22 결정)
	record(s, str(Db.file("main_ui")["collapse_record"]).replace("{날}", "%d일 차" % Fmt.day_of(wake)).replace("{시각}", Fmt.hhmm(wake)).replace("{장소}", home_name(s)))
	res["collapse"] = {"from": t0, "wake": wake, "text": txt}
	(res["lines"] as Array).append(txt)


static func _settle(s: GameState, at: int) -> void:
	var keep := s.clock
	s.clock = at
	var earned := 0
	var spent := 0
	var deposit := 0
	var big := {"shop_fee": 0, "shop_sale": 0, "shop_in": 0, "shop_out": 0}   # 5편: 시설비·처분대금(목돈)과 가게 이체(넣음·돌려받음)
	for e: Dictionary in s.ledger:
		var t := int(e["t"])
		if t < s.last_settle or t >= at:
			continue
		var amt := int(e["amount"])
		match str(e["kind"]):
			"income":
				earned += amt
			"deposit", "asset", "repay", "refund":
				deposit += -amt   # 목돈(보증금·집값·차값·원금 상환)과 돌려받은 돈은 생활비가 아니다
			"shop_fee", "shop_sale", "shop_in", "shop_out":
				big[str(e["kind"])] = int(big[str(e["kind"])]) + absi(amt)   # 번 돈·쓴 돈·순자산에 다시 더하지 않는다
			"rent", "interest", "upkeep", "stock":
				pass   # 주거비·이자·차 유지비는 따로 보이고, 주식 사고팔기는 생활비가 아니다(4편)
			_:
				spent += -amt
	var rent := rent_due(s, s.last_settle, at)
	var more := Bank.take_due(s, at)   # 3편: 대출 이자·차 유지비(같은 날에는 주거비를 먼저 낸다)
	var interest := int(more["interest"])
	var upkeep := int(more["upkeep"])
	var due := rent + interest + upkeep + s.unpaid
	var paid := mini(maxi(s.cash, 0), due)
	s.cash -= paid
	s.unpaid = due - paid
	var left := paid
	for part: Array in [["rent", rent, "30일 주거비 정산"], ["interest", interest, "30일 대출 이자"], ["upkeep", upkeep, "30일 차 유지비"]]:
		var pay := mini(left, int(part[1]))
		left -= pay
		if pay > 0:
			ledger(s, str(part[0]), -pay, str(part[2]))
	Album.on_settle(s, rent + interest + upkeep, at)   # 7편: 이번 회차 양수 청구를 그 자리에서 다 냈으면 '달력에 동그라미'
	var number := int(round((at - int(Db.rules()["start"]["clock_min"])) / float(int(Db.rule("settle_every_days")) * DAY)))
	s.pending_settlement = {"at": at, "from": s.last_settle, "number": number, "earned": earned, "spent": spent,
		"deposit": deposit, "rent": rent, "interest": interest, "upkeep": upkeep, "paid": paid, "unpaid": s.unpaid, "moved_in": not s.contract.is_empty(),
		"residence": home_name(s), "cash": s.cash}
	if not s.stocks.is_empty():   # 4편: 정산 시각 값으로 본 보유 평가액과 평가손익 한 줄(GAME_DESIGN 4 투자)
		(s.pending_settlement as Dictionary)["stock_value"] = Market.value(s)
		(s.pending_settlement as Dictionary)["stock_pl"] = Market.value(s) - Market.total_cost(s)
	if Shop.has(s) or not s.shop_log.is_empty():   # 5편: 이번 30일 가게 마감 손익(06시 마감분만)
		var w := Shop.window(s, s.last_settle + 1, at + 1)   # 지난 정산 시각의 마감은 지난 보고에 들어갔다
		if Shop.has(s) or int(w["days"]) + int(w["off"]) > 0:
			for k: String in ["net", "days", "off"]:
				(s.pending_settlement as Dictionary)["shop_" + k] = int(w[k])
			(s.pending_settlement as Dictionary)["shop_balance"] = Shop.balance(s)
			(s.pending_settlement as Dictionary)["shop_value"] = Shop.value(s)
			(s.pending_settlement as Dictionary)["shop_open"] = Shop.has(s)
	for k: String in big:
		if int(big[k]) > 0:
			(s.pending_settlement as Dictionary)["big_" + k] = int(big[k])
	s.last_settle = at   # 반환 예정 보증금은 정산을 마친 뒤 값으로 센다
	(s.pending_settlement as Dictionary)["refund"] = HomeBenefit.refund(s)
	(s.pending_settlement as Dictionary).merge(worth_parts(s))   # 정산 당시 순자산(돈 탭과 같은 시각·같은 식, 지난 보고는 이 값으로 고정)
	Helper.note(s, "H14")
	var extra := ""
	if interest > 0:
		extra += ", 대출 이자 %s" % Fmt.won(interest)
	if upkeep > 0:
		extra += ", 차 유지비 %s" % Fmt.won(upkeep)
	record(s, "%d번째 30일 정산: 주거비 %s%s, 남은 현금 %s." % [number, Fmt.won(rent), extra, Fmt.won(s.cash)])
	s.next_settle = at + int(Db.rule("settle_every_days")) * DAY
	s.clock = keep
