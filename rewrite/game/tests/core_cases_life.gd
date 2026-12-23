extends "res://tests/core_case_base.gd"
## 시험 묶음 14: 7편 한 인생(GAME_DESIGN '7 한 인생'·'7편 구현 보충', SCREEN_PLAN 26, data/ending.json 시험값).
## 끝 시각·나이 · 0분 은퇴 · 넘는 행동 막기 · 정각 행동 · 마지막 날 보내기(예고·60번째 정산·마지막 사진) · 끝난 뒤 읽기 전용 ·
## 쓰러짐 잘라내기 · 행복 시간 평균 · 자산 점수·등급 · 명예 · 사진 조건 · 옛 저장 · 5편 부족 안내 두 경우.

const DAY := 1440


func run() -> void:
	t_end_and_age()
	t_retire_zero()
	t_over_block()
	t_exact_end()
	t_pass_last_day()
	t_read_only()
	t_collapse_cut()
	t_happy_avg()
	t_scores()
	t_honor()
	t_photos()
	t_old_save()
	t_short_two()


func _new() -> GameState:
	var s := Life.new_state("somi")
	s.seed = 4242
	return s


## 시간을 경계 처리와 함께 옮긴다(정산 결과는 비운다).
func _adv_to(s: GameState, t1: int) -> void:
	var t0 := s.clock
	s.clock = t1
	Life.pass_boundaries(s, t0, t1)
	Ending.track(s)
	s.pending_settlement = {}


func t_end_and_age() -> void:
	var s := _new()
	eq(Ending.end_at(s), 2592360, "끝 시각 = 1,801일 06:00 (360 + 2,592,000분)")
	eq(Fmt.when(Ending.end_at(s)), "1801일 차 06:00", "끝 시각 글")
	eq(Ending.age_at(360), 20, "시작 20세")
	eq(Ending.age_at(360 + 30 * DAY - 1), 20, "30일 직전 20세")
	eq(Ending.age_at(360 + 30 * DAY), 21, "30일째 06시 21세")
	eq(Ending.age_at(Ending.end_at(s) - 1), 79, "끝 1분 전 79세")
	eq(Ending.age_at(Ending.end_at(s)), 80, "끝 시각 80세")
	ok(Ending.me_line(s).contains("1801일 차 06:00"), "내 정보 줄에 마지막 날")
	ok(not Ending.last_day(s), "첫날은 마지막 24시간이 아님")
	ok(s.life_id != "" and not s.hm.is_empty(), "새 인생 ID·행복 측정 시작")


func t_retire_zero() -> void:
	var s := _new()
	var t0 := s.clock
	var p := Actions.preview(s, {"t": "life", "op": "retire"})
	ok(bool(p["ok"]), "0분 은퇴 가능")
	eq(int(p["end"]), t0, "은퇴는 시간을 쓰지 않음")
	ok(Actions.needs_confirm(s, {"t": "life", "op": "retire"}), "은퇴는 확인을 거친다")
	var r := Actions.execute(s, {"t": "life", "op": "retire"})
	ok(bool(r.get("ended", false)), "은퇴 결과에 끝 표시")
	eq(str(s.ended.get("reason", "")), "retire", "사유 은퇴")
	eq(s.clock, t0, "은퇴 시각 그대로")
	eq(int(s.ended["age"]), 20, "20세 은퇴")
	eq(str(s.ended["line"]), "박소미, 20세에 은퇴했다.", "은퇴 문구")
	ok(not Album.get_photo(s.ended["photos"], "last").is_empty(), "은퇴해도 마지막 사진")
	eq(Album.scored_in(s.ended["photos"]), 0, "마지막 사진은 업적이 아님")
	ok(s.helper_seen.has("H32"), "H32 해설 기록")


func t_over_block() -> void:
	var s := _new()
	s.clock = Ending.end_at(s) - 30
	s.hm = {}
	Ending.track(s)
	var p := Actions.preview(s, {"t": "act", "id": "sleep"})
	ok(not bool(p["ok"]), "끝 시각을 넘는 잠은 막힘")
	ok(bool(p.get("over_end", false)), "넘는 행동 표시")
	eq(str(p.get("short", "")), Ending.ui("over_short"), "넘는 칸 짧은 이유")


func t_exact_end() -> void:
	var s := _new()
	_adv_to(s, Ending.end_at(s) - 60)
	var p := Actions.preview(s, {"t": "life", "op": "pass"})
	ok(bool(p["ok"]), "1시간 남았을 때 보내기 가능")
	eq(int(p["end"]), Ending.end_at(s), "보내기는 끝 시각 정각까지")
	var r := Actions.execute(s, {"t": "life", "op": "pass"})
	ok(bool(r.get("ended", false)), "정각에 끝나는 행동 뒤 자연사")
	eq(str(s.ended["reason"]), "natural", "사유 자연사")
	eq(int(s.ended["age"]), 80, "80세")
	eq(str(s.ended["line"]), "여든 번째 생일 아침, 박소미의 이야기가 끝났다.", "자연사 문구")


func t_pass_last_day() -> void:
	var s := _new()
	ok(not bool(Actions.preview(s, {"t": "life", "op": "pass"})["ok"]), "마지막 날이 아니면 보내기 막힘")
	var at := Ending.end_at(s) - DAY   # 1,800일 06:00
	_adv_to(s, Ending.end_at(s) - 43200 - 1)
	ok(not s.life_notes.has("d30"), "30일 전 1분 전엔 예고 없음")
	_adv_to(s, Ending.end_at(s) - 43200)
	ok(s.life_notes.has("d30"), "30일 전 정각 예고")
	_adv_to(s, at)
	ok(s.life_notes.has("d1"), "하루 전 예고")
	ok(Ending.last_day(s), "1,800일 06:00은 마지막 24시간")
	var r := Actions.execute(s, {"t": "life", "op": "pass"})
	ok(bool(r.get("ended", false)), "보내기 → 끝")
	eq(s.clock, Ending.end_at(s), "끝 시각")
	ok(s.ended.has("last_settle"), "끝 시각의 60번째 정산을 결과에 합침")
	eq(int((s.ended.get("last_settle", {}) as Dictionary).get("number", 0)), 60, "60번째 정산")
	ok(s.pending_settlement.is_empty(), "정산 창은 따로 뜨지 않음")
	ok(not Album.get_photo(s.ended["photos"], "last").is_empty(), "자연사 마지막 사진")


func t_read_only() -> void:
	var s := _new()
	Actions.execute(s, {"t": "life", "op": "retire"})
	var p := Actions.preview(s, {"t": "act", "id": "sleep"})
	ok(not bool(p["ok"]), "끝난 인생은 행동 막힘")
	var cash := s.cash
	var r := Actions.execute(s, {"t": "act", "id": "sleep"})
	eq(s.cash, cash, "끝난 뒤 실행해도 돈 그대로")
	ok(not bool(r.get("ok", true)) or r.is_empty() or s.clock == int(s.ended["t"]), "끝난 뒤 시간 그대로")
	var n := s.photos.size()
	Album.add(s, "dinner", "home", [s.name], "x", s.clock)
	eq(s.photos.size(), n, "끝난 뒤 사진 추가 안 됨")
	var before := s.ended.duplicate(true)
	Ending.finish(s, "natural", {"lines": []})
	eq(str(s.ended["reason"]), str(before["reason"]), "결말은 한 번만")


func t_collapse_cut() -> void:
	var s := _new()
	_adv_to(s, Ending.end_at(s) - 120)
	var res := {"lines": []}
	Ending.collapse_cut(s, res, s.clock)
	eq(s.clock, Ending.end_at(s), "끝 뒤에 깰 쓰러짐은 끝 시각에서 멈춤")
	ok(bool((res["collapse"] as Dictionary).get("end", false)), "쓰러짐 끝 표시")
	ok(Ending.due(s), "끝 시각 도래")


func t_happy_avg() -> void:
	var s := _new()
	s.happy = 80.0
	s.hm = {"from": 0, "t": 0, "v": 80.0, "sum": 0.0, "start": 80.0, "old": false}
	s.clock = 100
	s.happy = 40.0
	Ending.track(s)   # 0~100분 80
	s.clock = 200
	Ending.track(s)   # 100~200분 40
	eq(Ending.happy_avg(s), 60.0, "시간 평균 (80×100 + 40×100) / 200")
	var z := _new()
	z.hm = {"from": 5, "t": 5, "v": 70.0, "sum": 0.0, "start": 70.0, "old": false}
	eq(Ending.happy_avg(z), 70.0, "측정 0분이면 시작값")


func t_scores() -> void:
	eq(Ending.asset_score(-5), 0.0, "빚이면 자산 0")
	eq(Ending.asset_score(0), 0.0, "0원 0")
	eq(Ending.asset_score(100000000), 25.0, "1억 25")
	eq(Ending.asset_score(300000000), 37.5, "3억 37.5(비례)")
	eq(Ending.asset_score(500000000), 50.0, "5억 50")
	eq(Ending.asset_score(1500000000), 75.0, "15억 75")
	eq(Ending.asset_score(9000000000), 100.0, "50억 넘으면 100")
	eq(Ending.grade(80.0), "S", "80 S(codex 3e57fcf)")
	eq(Ending.grade(79.99), "A", "79.99 A")
	eq(Ending.grade(75.0), "A", "75 A")
	eq(Ending.grade(74.99), "B", "74.99 B")
	eq(Ending.grade(55.0), "B", "55 B")
	eq(Ending.grade(54.99), "C", "54.99 C")
	var s := _new()
	var sc := Ending.scores(s, 0)
	eq((sc["fields"] as Dictionary).size(), 5, "다섯 분야")
	ok(float(sc["fields"]["network"]) <= 100.0, "인맥 상한 100")


func t_honor() -> void:
	var s := _new()
	eq(int(Ending.honor(s)["score"]), 0, "아무것도 없으면 명예 0")
	s.scenes_seen = s.scenes_seen + ["first_reg_pay"]
	eq(int(Ending.honor(s)["score"]), 25, "첫 정규직 근무 25")
	s.career_log = s.career_log + [{"kind": "promote", "rank": 1, "career": ""}]
	eq(int(Ending.honor(s)["score"]), 50, "첫 승진 50")


func t_photos() -> void:
	var s := _new()
	s.cash = 2000000
	Actions.execute(s, {"t": "act", "id": "eat_out"})
	ok(not Album.has(s, "dinner"), "번 돈 없이 사 먹으면 저녁 사진 없음")
	var w := Actions.execute(s, {"t": "work", "id": "cafe"})
	ok(bool(w.get("ok", true)), "알바 한 번")
	var n0 := s.photos.size()
	var r := Actions.execute(s, {"t": "act", "id": "eat_out"})
	ok(Album.has(s, "dinner"), "번 뒤 사 먹으면 저녁 사진")
	eq(s.photos.size(), n0 + 1, "사진 한 장 추가")
	var has_reward := false
	for rw: Dictionary in r.get("rewards", []):
		if str(rw.get("id", "")) == "photo":
			has_reward = true
	ok(has_reward, "사진 보상 연출 표시")
	Actions.execute(s, {"t": "act", "id": "eat_out"})
	eq(s.photos.size(), n0 + 1, "같은 사진은 한 번만")


func t_old_save() -> void:
	var s := _new()
	var d := s.to_dict()
	d.erase("life_id")
	d.erase("hm")
	d.erase("photos")
	var o := GameState.from_dict(d)
	ok(o.life_id != "", "옛 저장에 인생 ID")
	ok(bool(o.hm.get("old", false)), "옛 저장 행복은 불러온 때부터")
	eq(int(o.hm["from"]), o.clock, "측정 시작 = 불러온 시각")


func t_short_two() -> void:
	ok(Shop.short_text({"short": 46000, "short_rain": 0}).contains(Shop.ui("next_ok_rain")), "비 오면 영업 가능")
	ok(Shop.short_text({"short": 46000, "short_rain": 20000}).contains("2만 원 부족"), "비 와도 부족")
	eq(Shop.short_text({"short": 0, "short_rain": 0}), "", "부족 없으면 빈 글")
	ok(Shop.short_text({"short": 46000, "short_rain": -1}).contains("4만 6,000원"), "공개 뒤 실제 비용 한 줄")
