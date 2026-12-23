class_name Bank
## 3편 내 집·은행·차: 대출 이자와 차 유지비가 시간에 따라 쌓이고 30일 정산에서 함께 나간다.
## 새 규칙 하나(ROADMAP 3편): 목돈을 쓰면 매달 부담할 비용이 달라진다(전세는 월세 0, 대출은 이자, 차는 유지비, 원금을 갚으면 이자가 준다).
## 모두 게임 속 가상 돈이다. 화면과 떨어진 계산만 한다. 수치는 data/bank.json·cars.json(시험값).
##   s.loan = {"house", "principal"(원), "accrued"(원, 실수), "since"(분)}   비면 대출 없음
##   s.car  = {"id", "accrued"(원, 실수), "since"(분), "bought"(분)}       비면 차 없음

const DAY := 1440


static func cfg() -> Dictionary:
	return Db.file("bank")["loan"]


static func cfg_root() -> Dictionary:
	return Db.file("bank")


static func period_min() -> int:
	return int(Db.rule("settle_every_days")) * DAY


# ---------- 대출 ----------

## 대출 상한: 매매가와 기준가 중 낮은 값의 60%, 1만 원 아래는 버린다(매매가 = 기준가).
static func loan_limit(h: Dictionary) -> int:
	if h.get("sale") == null:
		return 0
	var unit := int(cfg()["unit"])
	return int(floor(int(h["sale"]) * float(cfg()["ltv"]) / unit)) * unit


## 원금 p를 30일 빌릴 때 이자.
static func interest_30d(p: int) -> int:
	return int(round(p * float(cfg()["rate_30d"])))


static func has_loan(s: GameState) -> bool:
	return not s.loan.is_empty() and int(s.loan.get("principal", 0)) > 0


## t까지 쌓인 대출 이자(아직 안 낸 것, 원).
static func interest_at(s: GameState, t: int) -> float:
	if s.loan.is_empty():
		return 0.0
	var dt := maxi(0, t - int(s.loan["since"]))
	return float(s.loan.get("accrued", 0.0)) + int(s.loan["principal"]) * float(cfg()["rate_30d"]) * dt / period_min()


## 원금이 바뀌기 전에 이자를 t까지 쌓아 둔다(남은 원금에만 이자가 붙게).
static func _accrue_loan(s: GameState, t: int) -> void:
	if s.loan.is_empty():
		return
	var l := s.loan.duplicate()
	l["accrued"] = interest_at(s, t)
	l["since"] = t
	s.loan = l


# ---------- 차 ----------

static func car_data(id: String) -> Dictionary:
	for c: Dictionary in Db.file("cars")["list"]:
		if str(c["id"]) == id:
			return c
	return {}


static func cars() -> Array:
	return Db.file("cars")["list"]


static func has_car(s: GameState) -> bool:
	return not s.car.is_empty()


## 차를 몰 수 있나: 차가 있고 벤치 생활이 아니다.
static func drives(s: GameState) -> bool:
	return has_car(s) and s.home != "bench"


## 이동 분에 차를 반영한다(총분 x 2/3 올림).
static func car_minutes(s: GameState, m: int) -> int:
	if m <= 0 or s == null or not drives(s):
		return m
	var t: Dictionary = Db.file("cars")["travel"]
	return int(ceil(m * float(t["num"]) / float(t["den"])))


static func upkeep_at(s: GameState, t: int) -> float:
	if s.car.is_empty():
		return 0.0
	var dt := maxi(0, t - int(s.car["since"]))
	return float(s.car.get("accrued", 0.0)) + int(car_data(str(s.car["id"])).get("upkeep", 0)) * float(dt) / period_min()


## 차를 팔면 받는 돈: NPC 매입가에서 이번 기간 쓴 유지비를 뺀다.
static func car_sale_value(s: GameState) -> int:
	if s.car.is_empty():
		return 0
	return maxi(0, int(car_data(str(s.car["id"]))["buyback"]) - int(round(upkeep_at(s, s.clock))))


# ---------- 지금 집 정리(이사·매각) ----------

## 지금 계약을 정리하면 손에 들어오는 돈과 남는 빚.
## 월세·전세: 보증금 - 미납 - 아직 정산 안 된 월세. 매매: 기준가 - 매도 수수료(2%) - 대출 원금 - 쌓인 이자 - 미납.
static func release(s: GameState) -> Dictionary:
	var owed := s.unpaid
	var asset := 0
	var fee := 0
	if not s.contract.is_empty():
		if str(s.contract.get("type", "")) == "sale":
			asset = int(s.contract.get("price", s.contract.get("deposit", 0)))
			fee = sell_fee(asset)
			owed += fee + int(s.loan.get("principal", 0)) + int(round(interest_at(s, s.clock)))
		else:
			asset = int(s.contract.get("deposit", 0))
			owed += Life.rent_due(s, s.last_settle, s.clock)
	return {"value": maxi(0, asset - owed), "owed_left": maxi(0, owed - asset), "asset": asset, "owed": owed, "fee": fee}


## 자가 자진 매도 수수료(매도가의 rate, 원 미만 버림).
static func sell_fee(price: int) -> int:
	return int(floor(price * float(cfg_root()["sell_fee"]["rate"])))


## 계약을 정리한다(이사 직전). 돌려받는 돈을 현금으로, 남는 빚은 미납으로. 대출은 끝난다.
static func close_home(s: GameState) -> int:
	if s.contract.is_empty():
		return 0
	var r := release(s)
	var h := Db.house(str(s.contract["house"]))
	var sale := str(s.contract.get("type", "")) == "sale"
	s.unpaid = int(r["owed_left"])
	s.loan = {}
	s.contract = {}
	if int(r["value"]) > 0:
		Life.receive(s, int(r["value"]), "%s %s" % [h.get("name", ""), "매각 정산" if sale else "보증금 반환"], "refund")
	return int(r["value"])


# ---------- 정산 ----------

## 정산 시각 at까지 쌓인 이자·유지비를 꺼내고(반올림) 쌓인 값을 비운다.
static func take_due(s: GameState, at: int) -> Dictionary:
	var interest := int(round(interest_at(s, at)))
	var upkeep := int(round(upkeep_at(s, at)))
	if not s.loan.is_empty():
		var l := s.loan.duplicate()
		l["accrued"] = 0.0
		l["since"] = at
		s.loan = l
	if not s.car.is_empty():
		var c := s.car.duplicate()
		c["accrued"] = 0.0
		c["since"] = at
		s.car = c
	return {"interest": interest, "upkeep": upkeep}


## 다음 정산 예상: 월세 + 이자 + 차 유지비 + 미납.
static func next_due(s: GameState) -> Dictionary:
	var at := s.next_settle
	var rent := Life.rent_due(s, s.last_settle, at)
	var interest := int(round(interest_at(s, at)))
	var upkeep := int(round(upkeep_at(s, at)))
	return {"rent": rent, "interest": interest, "upkeep": upkeep, "unpaid": s.unpaid, "total": rent + interest + upkeep + s.unpaid}


## 순자산: 현금 + 집 정리 값 - 남는 빚 + 차 처분가(이번 기간 유지비 뺀 값) + 주식 평가액(4편, 지금 값). 미래 지출은 빼지 않는다.
static func net_worth(s: GameState) -> int:
	var r := release(s)
	return s.cash + int(r["value"]) - int(r["owed_left"]) + int(r["fee"]) + car_sale_value(s) + Market.value(s) + Shop.value(s)   # 5편 가게: 사업 잔액 + 처분가. 보유 중 평가액은 수수료를 빼지 않는다
