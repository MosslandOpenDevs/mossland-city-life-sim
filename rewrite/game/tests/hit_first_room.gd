extends RefCounted
## 단추 맞힘 시험의 첫 계약 묶음(hit_test.gd가 부른다, 1~3편 테스트 1번 막힘).
## 새 인생을 시작해 저장 주입 없이 규칙대로 돈을 모은 뒤(시뮬 전략 basic의 일상 행동, 계약만 빼고)
## 실제 좌표로 지도 → [주택 목록] → 주택 목록 → 집 상세 → [계약 조건 보기] → [취소] → 다시 → [계속]을 누르고
## 첫 열쇠가 한 번 뜨고 돈 탭이 열리는 데까지 간다. 끝으로 상단 현금이 10억 원까지 화면을 넘지 않는지 본다.

const HitCareer = preload("res://tests/hit_career.gd")
const Strat = preload("res://tools/cli_strategies.gd")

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
	var house := Strat.cheapest_monthly()
	var need := int(house["deposit"])
	Strat.setup("basic", t.game.state)
	var steps := 0
	while t.game.state.cash < need and steps < 600:
		var sp: Dictionary = Strat.next("basic", t.game.state)
		if sp.is_empty() or str(sp.get("t", "")) == "contract":
			break
		t.game.run(sp, true)
		t.game.state.pending_settlement = {}
		steps += 1
	t.game.touch()
	t.main.after_action(null)
	await t.settle()
	var s: GameState = t.game.state
	t.ok(s.cash >= need and s.contract.is_empty(), "%s: 규칙대로 보증금 %s를 모음 (%d번 행동, %s)" % [tag, Fmt.won(need), steps, Fmt.won(s.cash)])
	var money_tab := t.main.base.find_child("Tab_money", true, false) as Button
	t.ok(money_tab != null and money_tab.disabled and money_tab.get_node_or_null("LockMark") != null, tag + ": 첫 계약 전 돈 탭은 잠김(자물쇠)")
	await hc._click_tab("Tab_map")
	t.ok(hc._is("MovePage"), tag + ": 지도 탭 열림")
	var mh := t.main.stack.back().find_child("MapHouses", true, false) as Button
	t.ok(mh != null and mh.text == "주택 목록", tag + ": 지도 단추 문구 [주택 목록] (%s)" % ("" if mh == null else mh.text))
	await hc._press(t.main.stack.back(), "MapHouses")
	t.ok(hc._is("HousesPage"), tag + ": 지도 [주택 목록] → 주택 목록")
	n += await hc._check_page(tag + " 첫 계약 전 주택 목록")
	await hc._press(t.main.stack.back(), "House_" + str(house["id"]))
	t.ok(hc._is("HouseDetailPage"), tag + ": 집을 누르면 집 상세")
	var detail_text := _texts(t.main.stack.back())
	t.ok(detail_text.contains("자기 돈") and detail_text.contains("충분해"), tag + ": 상세에 자기 돈·충분해")
	await hc._press(t.main.stack.back(), "ContractTerms")
	t.ok(hc._is("ConfirmSheet"), tag + ": [계약 조건 보기] → 확인창")
	t.ok(_texts(t.main.stack.back()).contains("사라져"), tag + ": 확인창에 남은 무료 기간 소멸")
	var snap := JSON.stringify(s.to_dict())
	await hc._press(t.main.stack.back(), "Cancel")
	t.ok(JSON.stringify(t.game.state.to_dict()) == snap, tag + ": [취소]하면 상태 그대로")
	if not hc._is("HouseDetailPage"):
		t.main.push(load("res://ui/screens/house_detail_page.gd").new(str(house["id"]), "monthly"))
		await t.settle()
	await hc._press(t.main.stack.back(), "ContractTerms")
	var b := t.main.stack.back().find_child("Execute", true, false) as Button
	await t._click(b.get_global_rect().get_center())
	await t.frames(2)
	await t.settle()
	s = t.game.state
	t.ok(not s.contract.is_empty() and s.home == "house:" + str(house["id"]), tag + ": 화면에서 첫 계약")
	t.ok(str(s.records).count("내 열쇠의 주인") == 1, tag + ": 첫 열쇠 기록 한 번")
	t.ok(str(s.ledger.back()["text"]).ends_with("보증금"), tag + ": 장부에 보증금 (%s)" % str(s.ledger.back()["text"]))
	t.ok(t.main.stack.is_empty(), tag + ": 계약 뒤 메인으로")
	money_tab = t.main.base.find_child("Tab_money", true, false) as Button
	t.ok(money_tab != null and not money_tab.disabled and (money_tab.get_node_or_null("LockMark") == null or money_tab.get_node("LockMark").has_meta("leaving")), tag + ": 첫 계약 뒤 돈 탭 열림, 자물쇠 풀림")
	await hc._click_tab("Tab_money")
	t.ok(hc._is("MoneyPage"), tag + ": 돈 탭 눌러 열림")
	t.main.close_all()
	await t.settle()
	await _wide_cash(tag)
	return n


## 상단 현금 칸이 큰 금액에서도 화면 폭을 넘지 않고 [?]가 화면 안에 있는지(1~3편 테스트 2).
func _wide_cash(tag: String) -> void:
	var s: GameState = t.game.state
	for c: int in [999999, 4123000, 10956944, 120000000, 1000000000]:
		s.cash = c
		t.game.touch()
		await t.settle()
		var help := t.main.base.find_child("HelpBtn", true, false) as Control
		var cash := t.main.base.find_child("CashLabel", true, false) as Label
		var vw: float = t.root.get_visible_rect().size.x
		t.ok(help.get_global_rect().end.x <= vw + 0.5, "%s: 현금 %s에서 [?]가 화면 안 (%.0f/%.0f)" % [tag, cash.text, help.get_global_rect().end.x, vw])
		var font: Font = cash.get_theme_font("font")
		var w := font.get_string_size(cash.text, HORIZONTAL_ALIGNMENT_LEFT, -1, cash.get_theme_font_size("font_size")).x
		t.ok(w <= cash.size.x + 1.0, "%s: 현금 글 '%s'이 칸 안 (%.0f/%.0f)" % [tag, cash.text, w, cash.size.x])
		var goal := t.main.base.find_child("Goal", true, false) as Control
		t.ok(goal.get_global_rect().end.x <= vw + 0.5, "%s: 목표 줄이 화면 안" % tag)


## 장 안의 보이는 글을 모두 이어 붙인다.
func _texts(n: Node) -> String:
	var out := PackedStringArray()
	for c: Node in n.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	for c: Node in n.find_children("*", "Button", true, false):
		out.append((c as Button).text)
	return " ".join(out)
