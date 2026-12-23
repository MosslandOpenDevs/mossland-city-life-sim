extends "res://tests/core_case_base.gd"
## 시험 묶음: 2026-12-21 단순화(GAME_DESIGN A1·A2·식사 3종·B1~B4, SCREEN_PLAN 10·12, HELPER_SCRIPT).


func run() -> void:
	t_sleep_gap()
	t_bench_sleep()
	t_rest()
	t_meals()
	t_travel_free()
	t_collapse()
	t_events()
	t_helper()
	t_goal()
	t_rewards()
	t_tabs_cells()
	t_confirm_rule()
	t_old_save()


func t_sleep_gap() -> void:
	var s := Life.new_state("somi")
	var p := Actions.preview(s, {"t": "act", "id": "sleep"})
	ok(not p["ok"] and str(p["short"]) == "20:00부터", "새 인생은 06시 기상으로 시작해 20시부터 잠: " + str(p["short"]))
	s.clock += 14 * 60 - 1
	ok(not Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "첫날 19:59 잠 막힘")
	s.clock += 1
	ok(Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "첫날 20:00 잠 허용")
	s = Life.new_state("somi")
	s.last_wake = -1000000
	p = Actions.preview(s, {"t": "act", "id": "sleep"})
	ok(p["ok"], "잔 기록이 없으면 바로 잘 수 있음")
	eq(int(p["busy"]), 480, "잠 8시간")
	s.hp = 30.0
	Actions.execute(s, {"t": "act", "id": "sleep"})
	eq(Fmt.hhmm(s.clock), "14:00", "14시 기상")
	ok(absf(s.hp - 70.0) < 0.01, "잠 +40 (%.1f)" % s.hp)
	eq(s.last_wake, s.clock, "기상 기록")
	s.clock = s.last_wake + 14 * 60 - 1
	p = Actions.preview(s, {"t": "act", "id": "sleep"})
	ok(not p["ok"] and str(p["short"]).ends_with("부터"), "14시간 1분 전 막힘: " + str(p["short"]))
	s.clock += 1
	ok(Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "14시간 정각 허용")
	var j := Life.new_state("jihan")
	j.last_wake = -1000000
	j.hp = 10.0
	Actions.execute(j, {"t": "act", "id": "sleep"})
	ok(absf(j.hp - 40.0) < 0.01, "지한 잠꾸러기 +30 (%.1f)" % j.hp)
	var before := s.last_wake
	s.hp = 20.0
	Actions.execute(s, {"t": "act", "id": "rest"})
	eq(s.last_wake, before, "쉬기는 기상 기준을 바꾸지 않음")


func t_bench_sleep() -> void:
	var s := Life.new_state("somi")
	s.home = "bench"
	s.location = "park"
	s.last_wake = -1000000
	s.hp = 10.0
	var h0 := s.happy
	Actions.execute(s, {"t": "act", "id": "sleep"})
	ok(absf(s.hp - 40.0) < 0.01, "벤치 잠은 40으로 깬다(균형 a0c3310)")
	ok(absf(s.happy - (h0 - 5.0)) < 0.01, "벤치 행복 -5")
	ok(not Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "벤치도 14시간 간격")
	var j := Life.new_state("jihan")
	j.home = "bench"
	j.location = "park"
	j.last_wake = -1000000
	j.hp = 60.0
	Actions.execute(j, {"t": "act", "id": "sleep"})
	ok(absf(j.hp - 60.0) < 0.01, "이미 높으면 그대로")
	var k := Life.new_state("jihan")
	k.home = "bench"
	k.location = "park"
	k.last_wake = -1000000
	k.hp = 0.0
	var r := Actions.execute(k, {"t": "act", "id": "sleep"})
	ok(absf(k.hp - 35.0) < 0.01 and not r.has("collapse"), "지한 벤치 max(35, 40x0.75)=35, 체력 0에서 시작해도 다시 쓰러지지 않음: %s" % k.hp)
	eq(int(r["t"]) - int(r["start"]), 600, "벤치 잠은 10시간")


func t_rest() -> void:
	var s := Life.new_state("somi")
	s.last_wake = -1000000
	s.hp = 30.0
	var p := Actions.preview(s, {"t": "act", "id": "rest"})
	ok(not p["ok"] and str(p["short"]) == "체력이 충분해", "잘 수 있을 때 체력 30이면 쉬기 흐림: " + str(p["short"]))
	s.hp = 29.0
	Actions.execute(s, {"t": "act", "id": "rest"})
	ok(absf(s.hp - 30.0) < 0.01, "29 → 30까지만")
	s.hp = 10.0
	Actions.execute(s, {"t": "act", "id": "rest"})
	ok(absf(s.hp - 15.0) < 0.01, "숙소 쉬기 +5")
	var g := Life.new_state("somi")
	g.last_wake = g.clock
	g.hp = 60.0
	var gp := Actions.preview(g, {"t": "act", "id": "rest"})
	ok(gp["ok"], "잠 간격 중이면 체력 30 이상이어도 쉴 수 있음")
	var f0 := g.full
	Actions.execute(g, {"t": "act", "id": "rest"})
	ok(absf(g.hp - 60.0) < 0.01 and g.full < f0, "회복 0, 포만은 정상 소모")
	s.home = "bench"
	s.location = "park"
	s.hp = 10.0
	Actions.execute(s, {"t": "act", "id": "rest"})
	ok(absf(s.hp - 13.0) < 0.01, "벤치 쉬기 +3")
	var n := Life.new_state("narae")
	n.hp = 10.0
	n.worked_since_rest = true
	Actions.execute(n, {"t": "act", "id": "rest"})
	ok(absf(n.hp - 12.5) < 0.01, "나래 근무 뒤 첫 쉬기 절반 (%.1f)" % n.hp)
	n.hp = 10.0
	Actions.execute(n, {"t": "act", "id": "rest"})
	ok(absf(n.hp - 15.0) < 0.01, "두 번째부터 그대로")


func t_meals() -> void:
	var s := Life.new_state("somi")
	ok(not Actions.preview(s, {"t": "act", "id": "eat_out"})["ok"], "숙소에서는 사 먹기 불가")
	for pl: String in ["moonlight", "market_food", "cafe"]:
		s.location = pl
		var p := Actions.preview(s, {"t": "act", "id": "eat_out"})
		ok(p["ok"] and int(p["cost"]) == 5000 and int(p["full1"]) - int(p["full0"]) >= 49, "%s 사 먹기" % pl)
	s.location = "park"
	var f := Actions.preview(s, {"t": "act", "id": "free_meal"})
	ok(f["ok"] and int(f["cost"]) == 0 and int(f["busy"]) == 90, "무료 급식 0원 90분")
	s.home = "bench"
	ok(not Actions.preview(s, {"t": "act", "id": "home_rice"})["ok"], "벤치는 집밥 없음")
	var poor := Life.new_state("geonu")
	poor.cash = 2000
	var hp := Actions.preview(poor, {"t": "act", "id": "home_rice"})
	ok(not hp["ok"] and str(hp["short"]) == "돈 부족", "집밥 값이 모자라면 돈 부족")
	poor.full = 0.0
	poor.location = "park"
	ok(Actions.preview(poor, {"t": "act", "id": "free_meal"})["ok"], "포만 0에서도 식사")
	ok(Db.activity("grocery").is_empty() and Db.activity("nap").is_empty() and Db.activity("wait").is_empty(), "장보기·낮잠·기다리기 행동 없음")


func t_travel_free() -> void:
	var s := Life.new_state("somi")
	eq(Travel.minutes("lodging", "park"), 15, "숙소→공원 15분")
	eq(Travel.minutes("park", "market"), 30, "공원→시장 30분")
	eq(Travel.minutes("lodging", "cafe"), 45, "인접 지구 45분")
	var p := Actions.preview(s, {"t": "move", "to": "dock"})
	ok(int(p["cost"]) == 0 and is_equal_approx(float(p["hp_raw"]), s.hp), "이동 0원·체력 0")
	Actions.execute(s, {"t": "move", "to": "cafe"})
	ok(s.helper_seen.has("H17"), "첫 인접 지구 이동 해설 H17")


func t_collapse() -> void:
	var s := Life.new_state("somi")
	s.location = "cafe"
	var cost := WorkCalc.hp_cost(s, Db.job("cafe"))
	s.hp = cost
	var p := Actions.preview(s, {"t": "work", "id": "cafe"})
	ok(p["ok"], "끝에 정확히 0이면 할 수 있음")
	var c0 := s.cash
	var r := Actions.execute(s, {"t": "work", "id": "cafe"})
	eq(s.cash - c0, 80000, "끝낸 일은 급여를 받음")
	ok(r.has("collapse"), "쓰러짐 기록")
	eq(Fmt.when(s.clock), "2일 차 06:00", "다음 날 06시")
	eq(s.location, "lodging", "거처에서 깸")
	ok(absf(s.hp - 30.0) < 0.01, "체력 30")
	ok(absf(s.happy - 60.0) < 0.01, "행복 -10: %s" % s.happy)
	eq(s.no_work_until, s.clock + 240, "기상 후 4시간 근무 금지")
	var wp := Actions.preview(s, {"t": "work", "id": "market_display"})
	ok(not wp["ok"] and str(wp["short"]) == "10:00부터", "10시 전 근무 흐림: " + str(wp.get("short", "")))
	var w2 := s.clone()
	ok(w2.no_work_until == s.no_work_until, "다시 불러도 근무 금지 유지")
	eq(s.last_wake, s.clock, "기상 기록 갱신")
	ok(s.full >= 0.0, "포만은 0 이상")
	s.hp = cost - 1.0
	s.location = "cafe"
	ok(not Actions.preview(s, {"t": "work", "id": "cafe"})["ok"], "끝에 음수면 시작 전에 막힘")
	var b := Life.new_state("taeo")
	b.clock = b.lodging_until - 60
	b.location = "dock"
	b.hp = WorkCalc.hp_cost(b, Db.job("dock"))
	b.full = 100.0
	Actions.execute(b, {"t": "work", "id": "dock"})
	eq(b.home, "bench", "만료를 지나 쓰러지면 벤치")
	eq(b.location, "park", "무주택은 공원에서 깸")


func t_events() -> void:
	var counts := {"normal": 0, "praise": 0, "rush": 0}
	for n in range(1, 10001):
		counts[WorkEvent.roll(12345, n)] += 1
	ok(absi(int(counts["normal"]) - 8000) < 250 and absi(int(counts["praise"]) - 1000) < 150 and absi(int(counts["rush"]) - 1000) < 150, "1만 회 분포 80/10/10: %s" % str(counts))
	eq(WorkEvent.roll(7, 3), WorkEvent.roll(7, 3), "같은 시드·순번은 같은 결과")
	var s := Life.new_state("somi")
	var r := Actions.execute(s, {"t": "work", "id": "cafe"})
	ok(not r.has("event"), "첫 유급 근무는 사건 없음")
	var seen := {}
	for i in 40:
		var t := Life.new_state("somi")
		t.seed = i
		t.shifts_total = 1
		t.place_counts = {"cafe": 1}
		t.location = "cafe"
		var cash0 := t.cash
		var clock0 := t.clock
		var hp_p := Actions.preview(t, {"t": "work", "id": "cafe"})
		var rr := Actions.execute(t, {"t": "work", "id": "cafe"})
		seen[str((rr.get("event", {}) as Dictionary).get("id", "normal"))] = true
		ok(t.cash - cash0 == 80000 and t.clock == int(hp_p["end"]) and absf(t.hp - float(hp_p["hp1"])) < 0.01, "사건이 있어도 돈·시간·체력 같음")
		if clock0 < 0:
			break
	ok(seen.size() >= 2, "여러 시드에서 사건이 나옴: %s" % str(seen.keys()))


func t_helper() -> void:
	var s := Life.new_state("somi")
	ok(Helper.has_dot(s), "첫 메인 [?] 점(H1)")
	var d := Helper.pick(s)
	eq(d["id"], "H1", "처음 누르면 H1")
	eq(d["who"], "김새봄", "해설자 김새봄")
	ok(not Helper.has_dot(s), "읽으면 점 없음")
	eq(Helper.pick(s)["id"], "H1", "더 없으면 마지막 주제 반복")
	s.full = 20.0
	ok(Helper.has_dot(s), "배고픔 위험이 생기면 점")
	eq(Helper.pick(s)["id"], "H2", "위험이 먼저")
	Actions.execute(s, {"t": "act", "id": "home_rice"})
	Actions.execute(s, {"t": "work", "id": "cafe"})
	ok(s.helper_seen.has("H8") and s.helper_seen.has("H5") and s.helper_seen.has("H7"), "첫 급여·자동 대기·첫 일터 사건")
	var first := str(Helper.pick(s)["id"])
	ok(["H5", "H7", "H8"].has(first), "최근 사건부터: " + first)
	var last_id := ""
	var last_o := -1
	for e: Dictionary in s.helper_seen.map(func(id: String) -> Dictionary: return {"id": id, "o": s.helper_seen.find(id)}):
		if ["H5", "H7", "H8"].has(str(e["id"])) and int(e["o"]) > last_o:
			last_o = int(e["o"])
			last_id = str(e["id"])
	eq(first, last_id, "같은 때면 마지막에 생긴 것부터(2026-12-22 결정)")
	ok(Helper.line("H18") != "" and (Helper.data()["lines"] as Dictionary).size() == 18 + (Helper.data()["trial_lines"]["value"] as Array).size() + (Helper.data()["design_lines"]["value"] as Array).size(), "대본 18줄 + 3편 임시 대사 + 4편 기획 대사")
	var t := Life.new_state("somi")
	t.clock = t.lodging_until - 2 * Life.DAY
	eq(Helper.pick(t)["id"], "H12", "숙소 3일 이하면 H12가 맨 앞")


func t_goal() -> void:
	var s := Life.new_state("somi")
	s.cash = 1175000
	eq(Goal.text(s), "첫 방까지 62.5만 원", "62.5")
	s.cash = 1799997
	eq(Goal.text(s), "첫 방까지 0.0003만 원", "원 단위 소수")
	ok(absf(Goal.ratio(s) - 1799997.0 / 1800000.0) < 1e-6, "막대 비율")
	s.cash = 3000000
	eq(Goal.ratio(s), 1.0, "막대 최대 1")
	eq(Goal.text(s), "첫 방 계약 가능", "돈이 모이면 '첫 방 계약 가능'")
	var r := Actions.execute(s, {"t": "contract", "house": "h17", "type": "monthly"})
	ok(Goal.done(s) and Goal.text(s) == "첫 정규직", "어느 유료 집이든 첫 계약이면 완료, 다음 목표는 첫 정규직: " + Goal.text(s))
	ok(str(r["rewards"]).contains("내 열쇠의 주인"), "계약 보상 장면")
	ok(str(s.records).contains("내 열쇠의 주인"), "기록에 남음")


func t_rewards() -> void:
	var s := Life.new_state("somi")
	var r1 := Actions.execute(s, {"t": "work", "id": "cafe"})
	var ids1: Array = (r1["rewards"] as Array).map(func(x: Dictionary) -> String: return str(x["id"]))
	eq(ids1, ["first_job", "first_pay"], "첫 일자리·첫 급여")
	for i in 4:
		s.hp = 100.0
		s.full = 100.0
		s.clock += Life.DAY
		s.clock = int(floor(s.clock / float(Life.DAY))) * Life.DAY + 7 * 60
		s.location = "cafe"
		var r := Actions.execute(s, {"t": "work", "id": "cafe"})
		var ids: Array = (r["rewards"] as Array).map(func(x: Dictionary) -> String: return str(x["id"]))
		if i == 1:
			eq(ids, ["revisit"], "3회 다시 찾는 직원")
		if i == 3:
			eq(ids, ["regular"], "5회 단골")
	eq(FirstMonth.count(s, "cafe"), 5, "카페 5회")
	eq(FirstMonth.progress_text(s, "cafe"), "", "5에서 표시 멈춤")
	s.location = "cafe"
	eq(int(Actions.preview(s, {"t": "work", "id": "cafe"})["income"]), 83000, "6회부터 +3,000원")


func t_tabs_cells() -> void:
	var s := Life.new_state("somi")
	ok(PlaceMenu.tab_open(s, "now") and PlaceMenu.tab_open(s, "map") and PlaceMenu.tab_open(s, "work"), "첫날 3탭")
	ok(not PlaceMenu.tab_open(s, "money") and not PlaceMenu.tab_open(s, "people"), "돈·사람 잠김")
	var cells := PlaceMenu.bottom_actions(s)
	eq(cells.map(func(c: Dictionary) -> String: return str(c["label"])), ["잠 8시간", "시간 보내기", "집밥"], "첫날 행동칸 3개(체력 충분 + 잠 간격 = 시간 보내기)")
	ok(cells[1]["ok"] and str(cells[1]["sub"]) == "1시간 · 포만 감소", "시간 보내기는 포만 감소")
	ok(not cells[0]["ok"] and str(cells[0]["why"]) == "20:00부터", "첫날 잠은 20시부터: " + str(cells[0]["why"]))
	s.regulars = {"cafe": 1}
	ok(PlaceMenu.tab_open(s, "people"), "첫 단골에 사람 탭")
	s.location = "cafe"
	cells = PlaceMenu.bottom_actions(s)
	eq(cells.map(func(c: Dictionary) -> String: return str(c["label"])), ["근무", "사 먹기", "집으로"], "밖: 현장 + 집으로")
	eq(str(cells[2]["sub"]), "45분", "집으로 45분")
	s.location = "lodging"
	s.contract = {"house": "h01"}
	s.home = "house:h01"
	s.location = "house:h01"
	ok(PlaceMenu.tab_open(s, "money"), "첫 계약에 돈 탭")
	eq(PlaceMenu.bottom_actions(s).size(), 6, "2편 공부·운동에 6편(첫 단골) 취미까지 6칸(SCREEN_PLAN 행동칸 6편 6칸)")
	s.full = 20.0
	eq(str(PlaceMenu.band(s)["kind"]), "warn", "배고프면 띠 경고")


func t_confirm_rule() -> void:
	var s := Life.new_state("somi")
	ok(not Actions.needs_confirm(s, {"t": "act", "id": "home_rice"}), "식사는 바로")
	ok(not Actions.needs_confirm(s, {"t": "move", "to": "park"}), "이동은 바로")
	ok(Actions.needs_confirm(s, {"t": "contract", "house": "h01", "type": "monthly"}), "계약은 확인")
	ok(Actions.needs_confirm(s, {"t": "career", "op": "quit"}), "퇴사는 확인")
	ok(not Actions.needs_confirm(s, {"t": "career", "op": "promote"}), "승진은 바로")
	s.clock = s.lodging_until - 20
	ok(Actions.needs_confirm(s, {"t": "act", "id": "home_rice"}), "만료를 넘기면 확인")


func t_old_save() -> void:
	var s := Life.new_state("somi")
	var d := s.to_dict()
	d.erase("seed")
	d.erase("first_room")
	d.erase("helper_seen")
	d["groceries"] = 4
	d["last_nap"] = 100
	d["month_goal"] = {"kind": "room"}
	d["contract"] = {"house": "h01", "type": "monthly", "start": 9000, "deposit": 1800000, "rent_period": 300000}
	var s2 := GameState.from_dict(JSON.parse_string(JSON.stringify(d)))
	ok(s2 != null and s2.seed != 0, "옛 저장: 시드 정함")
	eq(GameState.from_dict(JSON.parse_string(JSON.stringify(d))).seed, s2.seed, "다시 열어도 같은 시드")
	eq(s2.first_room, 9000, "계약이 있으면 첫 방 기록 복원")
	ok(s2.helper_seen.is_empty(), "해설 기록은 빈 값")
	ok(not s2.to_dict().has("groceries") and not s2.to_dict().has("last_nap"), "재료·낮잠 키는 버림")
