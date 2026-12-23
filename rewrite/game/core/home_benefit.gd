class_name HomeBenefit
## 집의 이점(06 주택 상세)과 정산의 반환 예정 보증금. 값은 rules.json·activities.json에서 읽는다.
## 이점: 집 잠(8시간)·집밥(30분)이 벤치 잠(bench_hours)·무료 급식(90분)보다 아끼는 시간.


static func saved_min() -> int:
	var bench := int(Db.rules()["sleep"]["bench_hours"]) * 60 + int(Db.activity("free_meal").get("minutes", 90))
	var home := int(Db.rules()["sleep"]["hours"]) * 60 + int(Db.activity("home_rice").get("minutes", 30))
	return maxi(0, bench - home)


static func text() -> String:
	var sleep_h := int(Db.rules()["sleep"]["hours"])
	var meal := int(Db.activity("home_rice").get("minutes", 30))
	return "집에서는 잠 %d시간, 집밥 %d분이면 돼. 벤치(잠 %d시간)와 무료 급식보다 %s 아껴." % [sleep_h, meal, int(Db.rules()["sleep"]["bench_hours"]), Fmt.dur(saved_min())]


## 계약 주택(house:*) 거주 중 근무 체력 소모 배율. 무료 숙소·벤치는 1.0.
static func work_hp_mult(s: GameState) -> float:
	if s.home.begins_with("house:"):
		return float(Db.rules()["home_work"]["hp_mult"])
	return 1.0


## 집 배율로 줄어드는 체력 퍼센트(35).
static func work_hp_cut_pct() -> int:
	return int(round((1.0 - float(Db.rules()["home_work"]["hp_mult"])) * 100.0))


## 정산 화면의 '집의 이점' 두 줄(SCREEN_PLAN 11). 계약 주택이면 감소 안내, 아니면 계약하면 감소 안내.
static func settle_lines(s: GameState) -> Array[String]:
	var cut := "근무 체력 소모 %d%% 감소" % work_hp_cut_pct()
	if not s.home.begins_with("house:"):
		cut = "계약하면 " + cut
	return ["잠 한 번과 한 끼 기준, 벤치보다 %s 절약" % Fmt.dur(saved_min()), cut]


## 반환 예정 보증금: 월세 보증금·전세금에서 미납과 아직 정산 안 된 월세를 뺀 값. 이미 낸 월세는 다시 빼지 않는다. 매매·무계약은 0.
static func refund(s: GameState) -> int:
	if s.contract.is_empty() or str(s.contract.get("type", "")) == "sale":
		return 0
	var owed := s.unpaid + Life.rent_due(s, s.last_settle, s.clock)
	return maxi(0, int(s.contract.get("deposit", 0)) - owed)
