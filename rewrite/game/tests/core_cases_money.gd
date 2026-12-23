extends "res://tests/core_case_base.gd"
## 시험 묶음 6: 3편 내 집·은행·차(ROADMAP 3편, data/bank.json·cars.json 시험값).
## 새 규칙: 목돈을 쓰면 매달 부담할 비용이 달라진다. 전세는 월세 0, 대출은 이자, 차는 유지비, 원금을 갚으면 이자가 준다.


func run() -> void:
	t_loan_limit()
	t_buy_with_loan_and_settle()
	t_repay()
	t_move_monthly_to_jeonse()
	t_move_out_of_owned()
	t_car()
	t_net_worth_and_save()
	t_unpaid_and_old_save()


func _rich(cash: int) -> GameState:
	var s := Life.new_state("somi")
	s.cash = cash
	return s


func t_loan_limit() -> void:
	var h03 := Db.house("h03")
	eq(Bank.loan_limit(h03), 25000000, "뜰안아파트 대출 한도 = 4,167만 x 60%, 만 원 아래 버림")
	eq(Bank.interest_30d(25000000), 1000000, "30일 이자 4%")
	eq(Bank.loan_limit(Db.house("h01")), 0, "매매가 없는 집은 대출 없음")
	var s := _rich(10000000)
	var p := Actions.preview(s, {"t": "contract", "house": "h03", "type": "sale", "loan": 999999999})
	eq(int(p["loan"]), 25000000, "한도를 넘게 빌릴 수 없음")
	ok(not p["ok"] and str(p["short"]).contains("부족"), "자기 돈 1,667만이 모자라면 흐림: " + str(p["short"]))
	ok(Actions.needs_confirm(s, {"t": "contract", "house": "h03", "type": "sale", "loan": 1}), "대출 계약은 확인창")


func t_buy_with_loan_and_settle() -> void:
	var s := _rich(20000000)
	var r := Actions.execute(s, {"t": "contract", "house": "h03", "type": "sale", "loan": 25000000})
	eq(s.cash, 20000000 - 16670000, "자기 돈만 현금에서 나감")
	eq(int(s.loan["principal"]), 25000000, "대출 원금 기록")
	eq(s.home, "house:h03", "산 집이 거처")
	var ids := PackedStringArray()
	for rw: Dictionary in r["rewards"]:
		ids.append(str(rw["id"]))
	ok(ids.has("contract") and ids.has("loan"), "첫 계약 + 대출 승인 반응: " + ",".join(ids))
	ok(s.helper_seen.has("H20"), "첫 대출 해설 H20")
	eq(HomeBenefit.refund(s), 0, "매매는 반환 보증금 없음")
	# 30일 정산: 4%가 한 번 붙는다(첫 정산까지 30일 전부)
	var c0 := s.cash
	Life.pass_boundaries(s, s.clock, s.next_settle)
	var st := s.pending_settlement
	eq(int(st["interest"]), 1000000, "30일 이자 100만 원 청구")
	eq(int(st["rent"]), 0, "매매는 월세 0")
	eq(c0 - s.cash, 1000000, "현금에서 이자만 나감")
	eq(float(s.loan["accrued"]), 0.0, "정산 뒤 쌓인 이자 0")


func t_repay() -> void:
	var s := _rich(30000000)
	Actions.execute(s, {"t": "contract", "house": "h03", "type": "sale", "loan": 25000000})
	s.clock += 15 * 1440   # 15일 뒤 원금 100만 갚기 → 앞 15일은 2,500만, 뒤 15일은 2,400만에 이자
	var c0 := s.cash
	Actions.execute(s, {"t": "bank", "op": "repay", "all": false})
	eq(c0 - s.cash, 1000000, "원금 100만 갚음")
	eq(int(s.loan["principal"]), 24000000, "남은 원금 2,400만")
	Life.pass_boundaries(s, s.clock, s.next_settle)
	eq(int(s.pending_settlement["interest"]), 500000 + 480000, "이자는 남은 원금에만: 50만 + 48만")
	s.cash = 30000000
	var full := Actions.preview(s, {"t": "bank", "op": "repay", "all": true})
	eq(int(full["cost"]), 24000000, "정산 직후 완납 = 원금만")
	var r := Actions.execute(s, {"t": "bank", "op": "repay", "all": true})
	ok(s.loan.is_empty() and str(r["rewards"]).contains("paid_off"), "완납하면 대출이 사라지고 완납 도장")
	ok(not Actions.preview(s, {"t": "bank", "op": "repay", "all": false})["ok"], "대출 없으면 갚기 흐림")


func t_move_monthly_to_jeonse() -> void:
	var s := _rich(12000000)
	Actions.execute(s, {"t": "contract", "house": "h01", "type": "monthly"})
	s.clock += 10 * 1440   # 10일 산 뒤 이사: 보증금 180만 - 미정산 월세 10만 = 170만 돌려받음
	var rel := Bank.release(s)
	eq(int(rel["value"]), 1700000, "돌려받을 돈 170만")
	var p := Actions.preview(s, {"t": "contract", "house": "h02", "type": "jeonse"})
	ok(p["ok"] and bool(p["moving"]), "이사 미리보기")
	var c0 := s.cash
	var r := Actions.execute(s, {"t": "contract", "house": "h02", "type": "jeonse"})
	eq(s.cash, c0 + 1700000 - 10830000, "170만 받고 전세금 1,083만 냄")
	eq(s.home, "house:h02", "햇살원룸으로 이사")
	ok(str(r["rewards"]).contains("house") and not str(r["rewards"]).contains("contract"), "두 번째 집은 새 집 반응(첫 방은 한 번만)")
	ok(s.helper_seen.has("H22"), "첫 이사 해설 H22")
	Life.pass_boundaries(s, s.clock, s.next_settle)
	eq(int(s.pending_settlement["rent"]), 0, "전세는 월세 0(옛 집 월세는 이사 때 정리)")
	eq(HomeBenefit.refund(s), 10830000, "전세금은 그대로 돌려받을 돈")
	var same := Actions.preview(s, {"t": "contract", "house": "h02", "type": "jeonse"})
	ok(not same["ok"] and str(same["short"]) == "지금 사는 집", "같은 집은 흐림")


func t_move_out_of_owned() -> void:
	var s := _rich(20000000)
	Actions.execute(s, {"t": "contract", "house": "h03", "type": "sale", "loan": 25000000})
	s.clock += 3 * 1440   # 3일 이자 = 2,500만 x 4% x 3/30 = 10만
	var rel := Bank.release(s)
	eq(int(rel["value"]), 41670000 - 833400 - 25000000 - 100000, "기준가 - 매도 수수료 2%(83만 3,400) - 원금 - 쌓인 이자")
	eq(int(rel["fee"]), 833400, "4,167만 원 즉시 매도 수수료 83만 3,400원")
	var c0 := s.cash
	Actions.execute(s, {"t": "contract", "house": "h01", "type": "monthly"})
	ok(s.loan.is_empty(), "집을 정리하면 대출도 끝")
	eq(s.cash, c0 + 16570000 - 833400 - 1800000, "정리 값 받고 보증금 냄")


func t_car() -> void:
	var s := _rich(1000000)
	var m0 := Travel.minutes("lodging", "cafe", s)
	var p := Actions.preview(s, {"t": "car", "op": "buy", "id": "mwoning"})
	ok(p["ok"] and Actions.needs_confirm(s, {"t": "car", "op": "buy", "id": "mwoning"}), "뭐닝 사기 가능, 확인창")
	var r := Actions.execute(s, {"t": "car", "op": "buy", "id": "mwoning"})
	eq(s.cash, 1000000 - 330000, "뭐닝 33만 원")
	ok(str(r["rewards"]).contains("car"), "차 구입 반응")
	eq(Travel.minutes("lodging", "cafe", s), int(ceil(m0 * 2.0 / 3.0)), "이동 %d분 → x2/3 올림" % m0)
	eq(Travel.minutes("lodging", "lodging", s), 0, "제자리는 0")
	ok(not Actions.preview(s, {"t": "car", "op": "buy", "id": "mwoning"})["ok"], "차는 한 대만")
	s.clock += 15 * 1440
	eq(Bank.car_sale_value(s), 270000 - 25000, "15일 쓰고 팔면 매입가 27만 - 유지비 2만 5천(30일 5만)")
	var c1 := s.cash
	Actions.execute(s, {"t": "car", "op": "sell"})
	ok(s.car.is_empty() and s.cash == c1 + 245000, "팔면 24만 5천 받고 차 없음")
	eq(Travel.minutes("lodging", "cafe", s), m0, "차가 없으면 원래 시간")
	# 유지비 정산 · 벤치면 운행 안 함
	var b := _rich(1000000)
	Actions.execute(b, {"t": "car", "op": "buy", "id": "mwoning"})
	Life.pass_boundaries(b, b.clock, b.next_settle)
	eq(int(b.pending_settlement["upkeep"]), 50000, "30일 유지비 5만 청구")
	b.home = "bench"
	var b2 := b.clone()
	b2.car = {}
	eq(Travel.minutes("park", "cafe", b), Travel.minutes("park", "cafe", b2), "벤치 생활이면 차를 몰지 않음")
	var nb := _rich(1000000)
	nb.home = "bench"
	ok(not Actions.preview(nb, {"t": "car", "op": "buy", "id": "mwoning"})["ok"], "벤치에서는 차를 못 삼")


func t_net_worth_and_save() -> void:
	var s := _rich(20000000)
	var n0 := Bank.net_worth(s)
	Actions.execute(s, {"t": "contract", "house": "h03", "type": "sale", "loan": 25000000})
	eq(Bank.net_worth(s), n0, "대출로 집을 사도 순자산은 그대로(기준가 = 매매가)")
	Actions.execute(s, {"t": "car", "op": "buy", "id": "mwoning"})
	eq(Bank.net_worth(s), n0 - 60000, "차를 사면 매입가 차이 6만만큼 준다")
	s.clock += 600
	var d := s.to_dict()
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(d)))
	eq(int(back.loan["principal"]), 25000000, "저장 뒤 대출 원금")
	eq(typeof(back.loan["since"]), TYPE_INT, "since는 정수로 복원")
	eq(Bank.net_worth(back), Bank.net_worth(s), "저장 뒤 순자산 같음")
	eq(Travel.minutes("lodging", "cafe", back), Travel.minutes("lodging", "cafe", s), "저장 뒤에도 차 이동")


func t_unpaid_and_old_save() -> void:
	# 정산 때 현금이 모자라면 미납으로 남고 다음 수입에서 먼저 낸다.
	var s := _rich(20000000)
	Actions.execute(s, {"t": "contract", "house": "h03", "type": "sale", "loan": 25000000})
	s.cash = 300000
	Life.pass_boundaries(s, s.clock, s.next_settle)
	eq(s.unpaid, 700000, "이자 100만 중 30만만 내고 70만 미납")
	eq(int(Bank.next_due(s)["unpaid"]), 700000, "다음 정산 예상에 미납 포함")
	# 옛 저장(3편 키 없음)은 대출·차 없이 열린다.
	var old := Life.new_state("taeo").to_dict()
	old.erase("loan")
	old.erase("car")
	old.erase("no_work_until")
	var o := GameState.from_dict(old)
	ok(o.loan.is_empty() and o.car.is_empty() and o.no_work_until == 0, "옛 저장은 대출·차 없음, 근무 금지 없음")
	eq(int(Bank.next_due(o)["total"]), 0, "옛 저장 다음 정산 0")
	# 1편 현금 매매 계약(price 없음)도 정리 값을 계산한다.
	var c := Life.new_state("somi")
	c.contract = {"house": "h03", "type": "sale", "start": c.clock, "deposit": 41670000, "rent_period": 0}
	c.home = "house:h03"
	eq(int(Bank.release(c)["value"]), 41670000 - 833400, "옛 매매 계약은 deposit을 집값으로(매도 수수료 뺌)")
