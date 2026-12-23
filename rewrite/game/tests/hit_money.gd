extends RefCounted
## 단추 맞힘 시험의 3편 묶음(hit_test.gd가 부른다). 돈 탭 → 차 사기(확인) → 집 고르기 → 매매 집 상세 → [대출로 이사 조건](확인) → 이사
## → 돈 탭 원금 갚기(확인)·다 갚기·차 팔기를 실제 좌표로 누른다. 메인 누를 곳은 그대로 15 이하인지 본다.
## 페이지 안 단추 검사(화면 안·터치 높이·맨 위 칸)는 hit_career의 _check_page를 같이 쓴다.

const HitCareer = preload("res://tests/hit_career.gd")

var t   ## hit_test 인스턴스
var hc


func run(test: Variant, tag: String) -> int:
	t = test
	hc = HitCareer.new()
	hc.t = test
	var n := 0
	t.game.start_life("somi")
	t.main.start_play()
	await t.settle()
	var s: GameState = t.game.state
	s.cash = 20000000
	t.game.run({"t": "contract", "house": "h01", "type": "monthly"})
	t.main.after_action(null)
	await t.settle()
	await hc._click_tab("Tab_money")
	t.ok(hc._is("MoneyPage"), tag + ": 돈 탭 열림")
	n += await hc._check_page(tag + " 돈 탭(대출·차 없음)")
	await hc._press(t.main.stack.back(), "CarBuy")
	t.ok(hc._is("ConfirmSheet"), tag + ": [뭐닝 사기] → 확인창")
	n += await hc._check_page(tag + " 차 확인창")
	var seen := await _execute_and_watch()
	t.ok(Bank.has_car(t.game.state) and t.main.stack.is_empty(), tag + ": 차 구입 뒤 메인으로")
	t.ok(seen.has("StageCar") == Motion.moving(), tag + ": 차 반응은 연출이 켜졌을 때만 (%s)" % str(seen))
	n += await t._check_all(tag + " 차 산 뒤 메인")
	t.main.go_tab("money")
	await t.settle()
	await hc._press(t.main.stack.back(), "MoneyHouses")
	t.ok(hc._is("HousesPage"), tag + ": [집 고르기·이사] → 주택 목록")
	t.main.push(load("res://ui/screens/house_detail_page.gd").new("h03", "sale"))
	await t.settle()
	n += await hc._check_page(tag + " 매매 집 상세")
	t.ok(t.game.state.helper_seen.has("H19"), tag + ": 매매 상세를 보면 해설 H19")
	await hc._press(t.main.stack.back(), "LoanTerms")
	t.ok(hc._is("ConfirmSheet"), tag + ": [대출로 이사 조건] → 확인창")
	n += await hc._check_page(tag + " 대출 확인창")
	var seen2 := await _execute_and_watch()
	t.ok(Bank.has_loan(t.game.state) and t.game.state.home == "house:h03", tag + ": 대출로 뜰안아파트 이사")
	t.ok(seen2.has("PanelContainer") == Motion.moving(), tag + ": 대출 도장은 연출이 켜졌을 때만 (%s)" % str(seen2))
	n += await t._check_all(tag + " 대출 이사 뒤 메인")
	t.main.go_tab("money")
	await t.settle()
	n += await hc._check_page(tag + " 돈 탭(대출·차 있음)")
	await hc._press(t.main.stack.back(), "RepayPart")
	t.ok(hc._is("ConfirmSheet"), tag + ": [100만 원 갚기] → 확인창")
	await hc._press(t.main.stack.back(), "Execute")
	await t.settle()
	t.ok(int(t.game.state.loan.get("principal", 0)) == 24000000, tag + ": 원금 2,400만")
	t.main.go_tab("money")
	await t.settle()
	await hc._press(t.main.stack.back(), "CarSell")
	await hc._press(t.main.stack.back(), "Execute")
	await t.settle()
	t.ok(not Bank.has_car(t.game.state), tag + ": 차 팔기")
	t.main.go_tab("money")
	await t.settle()
	var all := t.main.stack.back().find_child("RepayAll", true, false) as Button
	t.ok(all != null and all.disabled, tag + ": 현금이 모자라면 [다 갚기] 흐림")
	t.main.close_all()
	await t.settle()
	return n


## 확인창 [계속]을 실제로 누르고, 연출이 끝나기 전에 무대 반응 층에 붙은 것의 종류를 모은 뒤 끝까지 기다린다.
func _execute_and_watch() -> Array:
	var b := t.main.stack.back().find_child("Execute", true, false) as Button
	await t._click(b.get_global_rect().get_center())
	await t.frames(2)
	var kinds: Array = []
	for c: Node in t.main.base.stage.fx.get_children():
		kinds.append("StageCar" if c is StageCar else c.get_class())
	await t.settle()
	return kinds
