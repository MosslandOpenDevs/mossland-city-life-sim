extends SceneTree
## 화면 없는 규칙 시험. 실행: 고도 --headless --path game -s res://tests/core_test.gd
## SCREEN_PLAN 4번 확인표와 저장·야간·무료 재기·정산을 검사한다. 시험은 core_cases_*.gd 묶음으로 나눠 둔다.

const CASES := [
	preload("res://tests/core_cases_flow.gd"),
	preload("res://tests/core_cases_home.gd"),
	preload("res://tests/core_cases_progress.gd"),
	preload("res://tests/core_cases_career.gd"),
	preload("res://tests/core_cases_simple.gd"),
	preload("res://tests/core_cases_money.gd"),
	preload("res://tests/core_cases_playtest.gd"),
	preload("res://tests/core_cases_invest.gd"),
	preload("res://tests/core_cases_followup.gd"),
	preload("res://tests/core_cases_shop.gd"),
	preload("res://tests/core_cases_bond.gd"),
	preload("res://tests/core_cases_shop2.gd"),
	preload("res://tests/core_cases_bond2.gd"),
	preload("res://tests/core_cases_life.gd"),
	preload("res://tests/core_cases_life2.gd"),
]


func _init() -> void:
	var passed := 0
	var failed := 0
	for c: GDScript in CASES:
		var t: Variant = c.new()
		t.run()
		passed += int(t.passed)
		failed += int(t.failed)
	print("시험 결과: 통과 %d / 실패 %d" % [passed, failed])
	quit(1 if failed > 0 else 0)
