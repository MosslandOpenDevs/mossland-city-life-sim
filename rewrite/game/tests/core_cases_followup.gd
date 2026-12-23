extends "res://tests/core_case_base.gd"
## 시험 묶음 9: 1~3편 후속 결정 3건(DECISIONS 2026-12-21, 3c32582).
## 계약 집 잠 간격 10시간·그 외 14시간 [시험값], 상주 인물은 밤·정산 직전에도 그대로(숨김은 재생·정산 화면 몫).


func run() -> void:
	t_house_gap()
	t_lodging_gap()
	t_move_keeps_wake()
	t_people_at_night()


func _house(s: GameState) -> void:
	s.contract = {"house": "h01", "type": "monthly", "start": s.clock, "deposit": 1800000, "rent_period": 300000}
	s.home = "house:h01"
	s.location = "house:h01"


func t_house_gap() -> void:
	var s := Life.new_state("somi")
	_house(s)
	s.last_wake = s.clock
	s.clock = s.last_wake + 10 * 60 - 1
	ok(not Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "계약 집 기상 후 9시간 59분 잠 막힘")
	s.clock += 1
	ok(Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "계약 집 기상 후 10시간 정각 잠 허용")


func t_lodging_gap() -> void:
	var s := Life.new_state("somi")
	s.last_wake = s.clock
	s.clock = s.last_wake + 10 * 60
	ok(not Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "무료 숙소는 10시간으로는 아직")
	s.clock = s.last_wake + 14 * 60
	ok(Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "무료 숙소 14시간 정각 허용")
	var b := Life.new_state("somi")
	b.home = "bench"
	b.location = "park"
	b.last_wake = b.clock
	b.clock = b.last_wake + 13 * 60
	ok(not Actions.preview(b, {"t": "act", "id": "sleep"})["ok"], "벤치는 14시간 간격 그대로")


## 이사 직후: 기상 시각은 그대로, 간격만 새 거처 기준.
func t_move_keeps_wake() -> void:
	var s := Life.new_state("somi")
	s.cash = 5000000
	s.last_wake = s.clock
	s.clock += 11 * 60
	var w := s.last_wake
	ok(not Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "숙소에서 11시간은 막힘")
	_house(s)
	eq(s.last_wake, w, "이사해도 기상 기록 유지")
	ok(Actions.preview(s, {"t": "act", "id": "sleep"})["ok"], "계약 집으로 옮긴 직후 11시간이면 허용")


func t_people_at_night() -> void:
	var s := Life.new_state("somi")
	var day := PlaceMenu.people_here(s)
	s.clock = 23 * 60
	eq(PlaceMenu.people_here(s), day, "숙소 상주 인물은 밤에도 그대로")
	s.clock = s.next_settle - 30
	eq(PlaceMenu.people_here(s), day, "정산 직전에도 그대로")
