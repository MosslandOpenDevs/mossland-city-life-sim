extends "res://tests/core_case_base.gd"
## 시험 묶음 4: 계약 주택 근무 체력 감소, 정산 집의 이점, 만료 뒤 재기 시작 조건.


func run() -> void:
	t_home_work_hp()
	t_settle_perks()
	t_after_expiry_start()


func _somi_at(home: String) -> GameState:
	var s := Life.new_state("somi")
	s.home = home
	s.location = "cafe"
	return s


# 24. 계약 주택(house:*)이면 특성 적용 후 근무 체력 소모 x0.65. 무료 숙소·벤치는 그대로. 미리보기와 실행이 같다.
func t_home_work_hp() -> void:
	var cafe := Db.job("cafe")
	var base := float(cafe["hp"]) * Traits.mult(_somi_at("lodging"), "work_hp_mult", WorkCalc.tags(cafe))
	var lodge := _somi_at("lodging")
	var bench := _somi_at("bench")
	var house := _somi_at("house:h01")
	ok(is_equal_approx(WorkCalc.hp_cost(lodge, cafe), base), "무료 숙소는 그대로 %.2f" % WorkCalc.hp_cost(lodge, cafe))
	ok(is_equal_approx(WorkCalc.hp_cost(bench, cafe), base), "벤치는 그대로")
	ok(is_equal_approx(WorkCalc.hp_cost(house, cafe), base * 0.65), "계약 주택은 x0.65: %.2f" % WorkCalc.hp_cost(house, cafe))
	ok(is_equal_approx(HomeBenefit.work_hp_mult(house), 0.65) and HomeBenefit.work_hp_cut_pct() == 35, "배율 0.65 = 35% 감소")
	# 같은 위치(카페)에서 일할 때 도보 소모는 0이라 근무 소모만 비교한다.
	var pl := Actions.preview(lodge, {"t": "work", "id": "cafe"})
	var ph := Actions.preview(house, {"t": "work", "id": "cafe"})
	ok(float(pl["hp0"]) - float(pl["hp_raw"]) - base < 0.001, "무료 숙소 미리보기 체력 변화")
	ok(absf((float(ph["hp0"]) - float(ph["hp_raw"])) - base * 0.65) < 0.001, "주택 미리보기 체력 변화 x0.65")
	var want := float(ph["hp1"])
	Actions.execute(house, {"t": "work", "id": "cafe"})
	ok(absf(house.hp - want) < 0.001, "실행 뒤 체력 = 미리보기 끝 체력 (%.2f)" % house.hp)
	# 급여·성장·경력은 그대로
	eq(int(pl["income"]), int(ph["income"]), "급여 그대로")
	ok(is_equal_approx(float((pl["grow"] as Dictionary).values()[0]), float((ph["grow"] as Dictionary).values()[0])), "성장 그대로")
	# 이동 체력(도보)은 줄이지 않는다: 숙소가 아닌 집에서 걸어가 일하면 도보분은 그대로
	var far := Life.new_state("somi")
	far.home = "house:h01"
	var pf := Actions.preview(far, {"t": "work", "id": "cafe"})
	ok(absf((float(pf["hp0"]) - float(pf["hp_raw"])) - base * 0.65) < 0.001, "이동은 체력 0, 근무 소모만 x0.65")


# 25. 정산 '집의 이점' 두 줄: 계약 주택은 감소 안내, 무주택·무료 숙소는 계약하면 감소
func t_settle_perks() -> void:
	var house := _somi_at("house:h01")
	var lines := HomeBenefit.settle_lines(house)
	eq(lines.size(), 2, "두 줄")
	eq(lines[0], "잠 한 번과 한 끼 기준, 벤치보다 3시간 절약", "절약 시간 줄(벤치 잠 10시간)")
	eq(lines[1], "근무 체력 소모 35% 감소", "계약 주택 줄")
	eq(HomeBenefit.settle_lines(_somi_at("bench"))[1], "계약하면 근무 체력 소모 35% 감소", "벤치 줄")
	eq(HomeBenefit.settle_lines(_somi_at("lodging"))[1], "계약하면 근무 체력 소모 35% 감소", "무료 숙소 줄")


# 28. 만료 뒤 재기 시작 조건(시뮬 --scenario after_expiry): 31일 06시 벤치, 현금·체력·포만감 0
func t_after_expiry_start() -> void:
	var sc := preload("res://tools/cli_scenario.gd")
	var s := Life.new_state("somi")
	sc.apply("after_expiry", s)
	eq(Fmt.when(s.clock), "31일 차 06:00", "31일 06시")
	eq(s.location, "park", "중앙공원")
	eq(s.home, "bench", "벤치")
	ok(s.cash == 0 and s.hp == 0.0 and s.full == 0.0, "현금·체력·포만감 0")
	ok(s.contract.is_empty() and s.careers.is_empty() and s.job_counts.is_empty(), "무계약·무경력")
	eq(s.happy, 70.0, "행복도는 시작 기본값")
	ok(Actions.preview(s, {"t": "act", "id": "free_meal"})["ok"], "현금 0·체력 0에서도 무료 급식")
	ok(Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "벤치 잠")
