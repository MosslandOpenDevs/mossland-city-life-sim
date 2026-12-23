extends "res://tests/core_case_base.gd"
## 시험 묶음 1: 첫날 흐름, 근무, 정산, 계약, 만료.


func run() -> void:
	t_somi_goal_meal_cafe()
	t_no_goal_first_pay()
	t_meal_cancel()
	t_work_cancel()
	t_reload_no_double_pay()
	t_night_shift_midnight()
	t_zero_everything_all_chars()
	t_rent_ten_days()
	t_contract_at_boundary()
	t_expiry_warning_and_bench()
	t_cafe_home_walk()
	t_late_job_next_day()
	t_settlement_totals()


# 1. 박소미 첫날(2026-12-21 단순화): 카페 근무 → 시장식당 사 먹기 → 귀가 집밥. 목표 줄 '첫 방까지 n만 원'.
func t_somi_goal_meal_cafe() -> void:
	var s := Life.new_state("somi")
	eq(s.cash, 550000, "소미 시작금 55만")
	eq(Goal.text(s), "첫 방까지 125만 원", "목표 한 줄은 첫 방까지 125만 원")
	eq(Goal.side(s), "30일 남음", "남은 기간 30일")
	var home := Actions.preview(s, {"t": "act", "id": "home_rice"})
	ok(home["ok"] and int(home["cost"]) == 3000 and int(home["busy"]) == 30, "집밥 3,000원·30분")
	var p := Actions.preview(s, {"t": "work", "id": "cafe"})
	eq(int(p["travel"]), 45, "숙소→카페 45분")
	eq(int(p["wait"]), 135, "자동 대기 2시간 15분")
	ok(not Actions.needs_confirm(s, {"t": "work", "id": "cafe"}), "일상 근무는 확인 없이 실행")
	var r := Actions.execute(s, {"t": "work", "id": "cafe"})
	eq(s.cash, 630000, "카페 근무 후 63만")
	eq(Goal.text(s), "첫 방까지 117만 원", "근무 뒤 117만 원")
	Actions.execute(s, {"t": "move", "to": "market_food"})
	eq(Fmt.hhmm(s.clock), "15:15", "시장식당 도착 15:15(같은 지구 15분)")
	var e := Actions.preview(s, {"t": "act", "id": "eat_out"})
	ok(e["ok"] and int(e["cost"]) == 5000 and int(e["busy"]) == 10, "사 먹기 5,000원·10분")
	Actions.execute(s, {"t": "act", "id": "eat_out"})
	eq(s.cash, 625000, "사 먹은 뒤 62만 5천")
	eq(Goal.text(s), "첫 방까지 117.5만 원", "소수 표시 117.5")
	Actions.execute(s, {"t": "home"})
	eq(Fmt.hhmm(s.clock), "16:10", "귀가 16:10")
	Actions.execute(s, {"t": "act", "id": "home_rice"})
	eq(s.cash, 622000, "집밥 3,000원")
	s.cash = 1800000
	eq(Goal.text(s), "첫 방 계약 가능", "목표 0이면 계약 가능, 계약 전에는 미완료")
	ok(not Goal.done(s), "계약 전 미완료")
	ok(r.get("first_pay", false), "첫 급여 표시")
	ok(float(s.abilities["화술"]) > 30.0, "화술 상승")
	eq(int(s.careers.get("서비스", 0)), 360, "서비스 경력 6시간")


# 2. 집을 정하지 않고 바로 일자리 선택
func t_no_goal_first_pay() -> void:
	var s := Life.new_state("somi")
	var r := Actions.execute(s, {"t": "work", "id": "cafe"})
	ok(not r.is_empty(), "목표 없이 근무 실행")
	eq(s.goal_house, "", "목표를 강제로 고르지 않음")
	eq(s.cash, 630000, "목표 없이 첫 수입 63만")


# 3. 식사 미리보기만 하고 실행 안 함
func t_meal_cancel() -> void:
	var s := Life.new_state("jihan")
	var before := JSON.stringify(s.to_dict())
	var p := Actions.preview(s, {"t": "act", "id": "home_rice"})
	eq(int(p["cost"]), 2400, "지한 살림꾼 집밥 2,400원")
	eq(JSON.stringify(s.to_dict()), before, "미리보기 뒤 상태 그대로")
	s.full = 100.0
	p = Actions.preview(s, {"t": "act", "id": "home_rice"})
	eq(Fmt.stat(p["full1"]) - Fmt.stat(p["full0"]), 0, "가득 찼으면 회복 0")


# 4. 근무 확인에서 취소
func t_work_cancel() -> void:
	var s := Life.new_state("taeo")
	var before := JSON.stringify(s.to_dict())
	for j: Dictionary in Db.jobs():
		Actions.preview(s, {"t": "work", "id": j["id"]})
		Actions.preview(s, {"t": "work", "id": j["id"], "skip": 1})
	Actions.preview(s, {"t": "move", "to": "dock"})
	Actions.preview(s, {"t": "contract", "house": "h01", "type": "monthly"})
	eq(JSON.stringify(s.to_dict()), before, "근무·이동·계약 미리보기 뒤 상태 그대로")


# 5. 급여 확인 후 닫고 다시 열기: 카페에서 재개, 급여 한 번
func t_reload_no_double_pay() -> void:
	var s := Life.new_state("somi")
	Actions.execute(s, {"t": "work", "id": "cafe"})
	var saved := JSON.stringify(s.to_dict())
	var s2 := GameState.from_dict(JSON.parse_string(saved))
	eq(s2.cash, s.cash, "다시 열어도 현금 같음")
	eq(s2.location, "cafe", "카페에서 재개")
	eq(s2.last_result.get("kind", ""), "work", "급여 결과가 남아 있음")
	var s3 := GameState.from_dict(JSON.parse_string(JSON.stringify(s2.to_dict())))
	eq(s3.cash, s.cash, "두 번 열어도 급여 한 번")
	var income := 0
	for e: Dictionary in s3.ledger:
		if e["kind"] == "income":
			income += int(e["amount"])
	eq(income, 8 * MAN, "장부의 급여 한 번")


# 6. 야간 알바로 자정 통과
func t_night_shift_midnight() -> void:
	var s := Life.new_state("geonu")
	s.clock += 12 * 60  # 18:00, 저녁을 먹은 상태
	s.full = 90.0
	var p := Actions.preview(s, {"t": "work", "id": "night_store"})
	eq(Fmt.when(int(p["work_start"])), "1일 차 20:00", "야간 시작 20:00")
	eq(Fmt.when(int(p["end"])), "2일 차 04:00", "야간 끝 다음 날 04:00")
	eq(s.cash, 5 * MAN, "근무 전 현금 그대로")
	var r := Actions.execute(s, {"t": "work", "id": "night_store"})
	ok(not r.is_empty(), "야간 근무 실행")
	eq(Fmt.day_of(s.clock), 2, "날짜만 바뀜")
	eq(s.cash, (5 + 12) * MAN, "끝난 뒤 12만 지급")
	eq(s.home, "lodging", "자정 넘어도 거처 그대로")


# 7. 거처·체력·현금·포만감이 모두 0: 무료 경로로 다음 수입까지 (8명 모두)
func t_zero_everything_all_chars() -> void:
	for c: Dictionary in Db.characters():
		var s := Life.new_state(c["id"])
		s.clock = s.lodging_until + 14 * 60   # 만료 날 20:00(벤치 잠 10시간 → 06:00 기상 → 급식 → 09:00 진열)
		Life.pass_boundaries(s, s.clock - 14 * 60 - 1, s.clock)
		s.pending_settlement = {}
		s.location = "park"
		s.hp = 0.0
		s.full = 0.0
		s.cash = 0
		eq(s.home, "bench", "%s 만료 후 거처 벤치" % c["name"])
		var spent := 0
		for step: Dictionary in [{"t": "act", "id": "sleep"}, {"t": "act", "id": "free_meal"}, {"t": "work", "id": "market_display"}]:
			var p := Actions.preview(s, step)
			spent += int(p.get("cost", 0))
			var r := Actions.execute(s, step)
			ok(not r.is_empty(), "%s 무료 경로 %s (%s)" % [c["name"], str(step.get("id")), str(p.get("reasons"))])
		eq(spent, 0, "%s 돈 안 씀" % c["name"])
		ok(s.cash > 0, "%s 다음 수입 도달" % c["name"])


# 8. 새봄 반지하 정확히 10일 거주하면 첫 청구 10만
func t_rent_ten_days() -> void:
	var s := Life.new_state("haewon")
	s.clock += 20 * 1440
	s.cash = 300 * MAN
	var r := Actions.execute(s, {"t": "contract", "house": "h01", "type": "monthly"})
	ok(not r.is_empty(), "20일 차에 새봄 반지하 계약")
	eq(s.cash, 120 * MAN, "보증금 180만 낸 뒤 120만")
	var c0 := s.cash
	Life.pass_boundaries(s, s.clock, s.clock + 10 * 1440)
	eq(int(s.pending_settlement.get("rent", -1)), 10 * MAN, "10일 거주 첫 청구 10만")
	eq(s.cash, c0 - 10 * MAN, "정산 뒤 현금")


# 9. 만료 경계에 새로 계약하면 직전 기간 청구 0원
func t_contract_at_boundary() -> void:
	var s := Life.new_state("taeo")
	s.cash = 400 * MAN
	var t := s.lodging_until
	Life.pass_boundaries(s, s.clock, t)
	s.clock = t
	eq(int(s.pending_settlement.get("rent", -1)), 0, "첫 정산 청구 0원(계약 없음)")
	Actions.execute(s, {"t": "contract", "house": "h01", "type": "monthly"})
	Life.pass_boundaries(s, s.clock, s.clock + 30 * 1440)
	eq(int(s.pending_settlement.get("rent", -1)), 30 * MAN, "다음 30일 청구 30만")


# 10. 만료를 넘는 행동은 미리 알리고, 넘으면 벤치가 거처
func t_expiry_warning_and_bench() -> void:
	var s := Life.new_state("somi")
	s.clock = s.lodging_until - 20
	var p := Actions.preview(s, {"t": "act", "id": "home_rice"})
	ok(p.has("expiry_warn") and Actions.needs_confirm(s, {"t": "act", "id": "home_rice"}), "만료 넘는 행동은 한 번 확인")
	Actions.execute(s, {"t": "act", "id": "home_rice"})
	eq(s.home, "bench", "만료 뒤 거처 벤치")
	ok(not s.pending_settlement.is_empty(), "첫 정산 보고서 생김")
	eq(PlaceMenu.bottom_actions(s).size(), 1, "숙소에 남으면 [벤치로] 한 칸")
	eq(Life.home_place(s), "park", "[집]은 중앙공원")


# 11. 카페에서 집으로 도보 45분 → 15:45 도착
func t_cafe_home_walk() -> void:
	var s := Life.new_state("somi")
	Actions.execute(s, {"t": "work", "id": "cafe"})
	var p := Actions.preview(s, {"t": "home"})
	eq(int(p["travel"]), 45, "귀가 편도 45분")
	Actions.execute(s, {"t": "home"})
	eq(Fmt.hhmm(s.clock), "15:45", "15:45 숙소 도착")
	ok(Life.at_home(s), "숙소 도착")
	eq(PlaceMenu.bottom_actions(s).size(), 3, "첫날 숙소 행동칸 3개(잠·쉬기·집밥)")


# 12. 늦은 공고는 다음 근무
func t_late_job_next_day() -> void:
	var s := Life.new_state("somi")
	s.clock += 5 * 60  # 11:00
	var p := Actions.preview(s, {"t": "work", "id": "cafe"})
	ok(not p["today"], "11시엔 오늘 카페 근무 늦음")
	eq(Fmt.when(int(p["work_start"])), "2일 차 09:00", "다음 근무 내일 09:00")


# 13. 정산 보고서의 번 돈·쓴 돈(첫날 아침 식사 포함)
func t_settlement_totals() -> void:
	var s := Life.new_state("somi")
	Actions.execute(s, {"t": "work", "id": "cafe"})
	Actions.execute(s, {"t": "act", "id": "eat_out"})
	Life.pass_boundaries(s, s.clock, s.lodging_until)
	eq(int(s.pending_settlement.get("earned", -1)), 8 * MAN, "정산 번 돈 8만")
	eq(int(s.pending_settlement.get("spent", -1)), 5000, "정산 쓴 돈 5,000원(사 먹기)")
