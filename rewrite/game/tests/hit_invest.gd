extends RefCounted
## 단추 맞힘 시험의 4편 묶음(hit_test.gd가 부른다). 새 인생에서 규칙대로 벌어 첫 방을 계약한 뒤(시뮬 전략 basic의 일상 행동)
## 실제 좌표로 돈 탭 → [모스증권] → 종목 고르기 → [+1] → [사기](확인) → [계속] → 증권 화면에 머문 채 보유 내역
## → [팔기](확인) → 그사이 시세가 바뀌면 체결 대신 새 총액(!) → 다시 [N원에 팔기] → 새 값으로 팔림.
## 값은 게임 시간(06·18시)으로만 바뀐다. 확인창 사이 변화는 상태 시각을 한 회차 옮겨 흉내 낸다. 페이지 안 단추 검사는 hit_career의 _check_page를 같이 쓴다.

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
	var id := "nongdam"
	_earn(func(s: GameState) -> bool: return s.contract.is_empty() and s.cash < int(Strat.cheapest_monthly()["deposit"]))
	t.game.run({"t": "contract", "house": str(Strat.cheapest_monthly()["id"]), "type": "monthly"}, true)
	_earn(func(s: GameState) -> bool: return s.cash < Market.price(t.game.state, id) * 3)
	t.game.touch()
	t.main.after_action(null)
	await t.settle()
	var s: GameState = t.game.state
	t.ok(not s.contract.is_empty() and s.cash >= Market.price(t.game.state, id) * 3, "%s: 새 인생에서 규칙대로 첫 방 + 농담 3주 값 (%s)" % [tag, Fmt.won(s.cash)])
	await hc._click_tab("Tab_money")
	t.ok(hc._is("MoneyPage"), tag + ": 돈 탭 열림")
	await hc._press(t.main.stack.back(), "Stocks")
	t.ok(hc._is("StocksPage"), tag + ": [모스증권] → 증권 화면")
	t.ok(t.game.state.helper_seen.has("H23"), tag + ": 증권 첫 열람 해설 H23")
	var txt := _texts(t.main.stack.back())
	t.ok(txt.contains("가상 투자 학습용 · 손실 가능 · 투자 조언 아님") and txt.contains("투자 조언이 아니야") and txt.contains("기준 · 다음"), tag + ": 학습용·조언 아님·게임 기준 시각 표시")
	t.ok(not txt.contains("다음 갱신까지") and not txt.contains("실제 시각"), tag + ": 초 단위 카운트다운·현실 시각 없음")
	n += await hc._check_page(tag + " 증권 화면")
	await hc._press(t.main.stack.back(), "Pick_" + id)
	t.ok(_texts(t.main.stack.back()).contains(Fmt.won(Market.price(t.game.state, id))), tag + ": 농담을 고르면 지금 값")
	await hc._press(t.main.stack.back(), "QtyPlus1")
	await hc._press(t.main.stack.back(), "QtyPlus1")
	var lbl := t.main.stack.back().find_child("QtyLabel", true, false) as Label
	t.ok(lbl != null and lbl.text == "3주", tag + ": [+1] 두 번 → 3주 (%s)" % ("" if lbl == null else lbl.text))
	var cash0: int = t.game.state.cash
	var unit := Market.price(t.game.state, id)
	await hc._press(t.main.stack.back(), "StockBuy")
	t.ok(hc._is("ConfirmSheet"), tag + ": [사기] → 확인창")
	t.ok(_texts(t.main.stack.back()).contains("%s에 사기" % Fmt.won(unit * 3)), tag + ": 확인 단추 'N원에 사기'")
	n += await hc._check_page(tag + " 주식 확인창")
	await hc._press(t.main.stack.back(), "Execute")
	await t.settle()
	t.ok(hc._is("StocksPage"), tag + ": 사고 나서도 증권 화면에 머문다")
	t.ok(Market.held(t.game.state, id) == 3 and t.game.state.cash == cash0 - unit * 3, tag + ": 3주 = %s" % Fmt.won(unit * 3))
	t.ok(t.main.stack.back().find_child("Holdings", true, false) != null, tag + ": 보유 내역이 같은 화면에")
	n += await hc._check_page(tag + " 보유 뒤 증권 화면")
	await hc._press(t.main.stack.back(), "StockSell")
	t.ok(hc._is("ConfirmSheet"), tag + ": [팔기] → 확인창")
	var c_keep: int = t.game.state.clock
	t.game.state.clock = Market.tick_clock(Market.tick(t.game.state) + 1)   # 확인창이 열린 사이 시세가 바뀐 경우(흉내)
	var unit2 := Market.price(t.game.state, id)
	await hc._press(t.main.stack.back(), "Execute")
	t.ok(hc._is("ConfirmSheet") and t.main.stack.back().find_child("StaleNote", true, false) != null, tag + ": 값이 바뀌면 체결 대신 '! 새 총액 확인'")
	t.ok(Market.held(t.game.state, id) == 3, tag + ": 아직 안 팔림")
	t.ok(_texts(t.main.stack.back()).contains(Fmt.won(unit2 * 3)), tag + ": 새 총액 %s" % Fmt.won(unit2 * 3))
	var cash1: int = t.game.state.cash
	await hc._press(t.main.stack.back(), "Execute")
	await t.settle()
	t.ok(Market.held(t.game.state, id) == 0 and t.game.state.cash == cash1 + unit2 * 3, tag + ": 새 값으로 3주 팔림")
	t.ok(hc._is("StocksPage"), tag + ": 팔고 나서도 증권 화면")
	t.ok(_texts(t.main.stack.back()).contains("팔았어"), tag + ": 최근 거래에 '팔았어'")
	t.game.state.clock = c_keep
	t.main.close_all()
	await t.settle()
	return n


## 시뮬 전략 basic의 일상 행동(계약 빼고)을 more가 참인 동안 한다.
func _earn(more: Callable) -> void:
	Strat.setup("basic", t.game.state)
	var steps := 0
	while more.call(t.game.state) and steps < 900:
		var sp: Dictionary = Strat.next("basic", t.game.state)
		if sp.is_empty() or str(sp.get("t", "")) == "contract":
			sp = Strat.fallback(t.game.state, false)
			if sp.is_empty():
				break
		t.game.run(sp, true)
		t.game.state.pending_settlement = {}
		steps += 1


func _texts(n: Node) -> String:
	var out := ""
	if n is Label:
		out += (n as Label).text + "\n"
	elif n is Button:
		out += (n as Button).text + "\n"
	for c: Node in n.get_children():
		out += _texts(c)
	return out
