extends RefCounted
## 단추 맞힘 시험의 5편 묶음(hit_test.gd가 부른다). 새 인생에서 시뮬 전략 career의 일상 행동으로 첫 방과 노점 개업비를 모은 뒤
## 실제 좌표로 돈 탭 → [내 회사] → [토스트 노점 개업 보기](확인) → [취소](개업 취소) → 다시 [개업 확정] → 장부 화면에 머묾
## → 규칙대로 하루를 보내 첫 마감 → [+10만]×9 → [인출] 100만 → 다음 마감 휴업 → [-10만]×2 · [+10만]×5 → [입금] 51만 → 다음 마감 영업 재개
## → [폐업](확인: 통장·처분가·시설 손실·가게 전체 결과) → 받은 돈 = 통장 + 처분가 → 맨 위 최근 결과 + 세 후보 + 지난 가게.
## 2026-12-22 QA 후속: 후보 비용·비 오면, 개업 확인 '순자산 감소', 장부 열 '가게 통장 변동', 입금 뒤 남을 현금 한 줄, 입금으로 부족이 풀리면
## '다음 마감에 다시 열어'(셔터 올림), 닫히는 확인창은 누름을 받지 않음(연출 켠 시험).

const HitCareer = preload("res://tests/hit_career.gd")
const Strat = preload("res://tools/cli_strategies.gd")
const FEE := 4200000

var t   ## hit_test 인스턴스
var hc


func run(test: Variant, tag: String) -> int:
	t = test
	hc = HitCareer.new()
	hc.t = test
	var n := 0
	t.game.start_life("narae")
	t.main.start_play()
	await t.settle()
	_earn(func(s: GameState) -> bool: return s.contract.is_empty() or s.cash < FEE + int(Bank.next_due(s)["total"]) + 300000)
	var s: GameState = t.game.state
	t.ok(not s.contract.is_empty() and s.cash >= FEE, "%s: 새 인생에서 규칙대로 첫 방 + 노점 개업비 (%s, %s)" % [tag, Fmt.won(s.cash), Fmt.when(s.clock)])
	await _to_shop()
	t.ok(hc._is("ShopPage"), tag + ": 돈 탭 [내 회사] → 가게 화면")
	var txt := _texts(t.main.stack.back())
	t.ok(txt.contains("게임 속 가상 가게") and txt.contains("토스트 노점") and txt.contains("동네 카페") and txt.contains("작은 빵집"), tag + ": 세 후보와 가상 표시")
	t.ok(txt.contains("비용 36만 원") and txt.contains("비 오면(20%) -8만 원") and txt.contains("폐업하면 240만 원(80%)"), tag + ": 후보에 비용·비 오는 날·처분가")
	n += await hc._check_page(tag + " 가게 후보")
	await hc._press(t.main.stack.back(), "ShopOpen_toast")
	t.ok(hc._is("ConfirmSheet"), tag + ": [개업 보기] → 확인창")
	txt = _texts(t.main.stack.back())
	t.ok(txt.contains("시설비") and txt.contains("남을 개인 현금") and txt.contains("다음 청구 부족액") and txt.contains("개업 확정"), tag + ": 확인창 시설비·남을 현금·다음 청구 부족액·[개업 확정]")
	t.ok(txt.contains("60만 원 감소"), tag + ": 확인창 '순자산 60만 원 감소(시설 손실)'")
	n += await hc._check_page(tag + " 개업 확인창")
	if t.motion:   # 닫히는(내려가는) 확인창은 연출이 끝날 때까지 아래 화면 누름을 먹지 않는다(5편 테스트 하1)
		var sheet: Control = t.main.stack.back()
		t.main.pop()
		var dim: Control = sheet.get("dim")
		t.ok(sheet.has_meta("closing") and dim.mouse_filter == Control.MOUSE_FILTER_IGNORE and sheet.mouse_filter == Control.MOUSE_FILTER_IGNORE, tag + ": 닫히는 확인창은 누름을 받지 않음")
		await t.settle()
		await hc._press(t.main.stack.back(), "ShopOpen_toast")
	var cash0: int = t.game.state.cash
	await hc._press(t.main.stack.back(), "Cancel")
	t.ok(hc._is("ShopPage") and not Shop.has(t.game.state) and t.game.state.cash == cash0, tag + ": [취소]하면 그대로")
	await hc._press(t.main.stack.back(), "ShopOpen_toast")
	await hc._press(t.main.stack.back(), "Execute")
	s = t.game.state
	t.ok(hc._is("ShopPage") and Shop.has(s), tag + ": [개업 확정] → 같은 화면이 장부로")
	t.ok(s.cash == cash0 - FEE and Shop.balance(s) == 1200000, tag + ": 개인 현금 -420만, 가게 통장 120만")
	t.ok(s.helper_seen.has("H26"), tag + ": 개업 해설 H26")
	t.ok(t.main.stack.back().find_child("ShopLedger", true, false) != null and t.main.stack.back().find_child("ShopScene", true, false) != null, tag + ": 장면과 장부")
	n += await hc._check_page(tag + " 가게 장부")
	# 하루를 보내 첫 마감
	await _until_close()
	await _to_shop()
	s = t.game.state
	t.ok(int(s.shop["done"]) >= 1 and s.helper_seen.has("H27"), tag + ": 첫 마감과 해설 H27 (%d번)" % int(s.shop["done"]))
	t.ok(_texts(t.main.stack.back()).contains("일 영업"), tag + ": 장부에 'N일 영업'")
	txt = _texts(t.main.stack.back())
	t.ok(txt.contains("가게 통장 변동") and txt.contains("개업 · 처음 넣은 돈"), tag + ": 장부 열 이름 '가게 통장 변동'과 개업 줄")
	var after := t.main.stack.back().find_child("ShopAfter", true, false) as Label
	t.ok(after != null and after.text.contains("입금 뒤 개인 현금"), tag + ": 입금 뒤 남을 현금 한 줄 (%s)" % ("" if after == null else after.text))
	# 100만 꺼내서 휴업 만들기
	for i in 9:
		await hc._press(t.main.stack.back(), "AmtPlus10")
	var al := t.main.stack.back().find_child("AmountLabel", true, false) as Label
	t.ok(al != null and al.text == "100만 원", tag + ": [+10만] 아홉 번 → 100만 원 (%s)" % ("" if al == null else al.text))
	var bal0 := Shop.balance(t.game.state)
	var c1: int = t.game.state.cash
	var nw0 := Bank.net_worth(t.game.state)
	await hc._press(t.main.stack.back(), "ShopOut")
	t.ok(hc._is("ShopPage") and Shop.balance(t.game.state) == bal0 - 1000000, tag + ": [인출] 확인 없이 바로, 통장 -100만")
	t.ok(t.game.state.cash >= c1 and Bank.net_worth(t.game.state) == nw0, tag + ": 이체 전후 순자산 차이 0원")
	n += await hc._check_page(tag + " 인출 뒤 장부")
	if Shop.balance(t.game.state) >= int(Shop.next_info(t.game.state)["cost"]):
		var more := Shop.balance(t.game.state) - int(Shop.next_info(t.game.state)["cost"]) + 10000
		t.game.run({"t": "shop", "op": "out", "amount": more})   # 손님 적은 날 등으로 아직 남으면 조금 더 꺼낸다
	await _until_close()
	await _to_shop()
	s = t.game.state
	t.ok(str((s.shop_log.back() as Dictionary)["kind"]) == "off" and s.helper_seen.has("H28"), tag + ": 통장이 모자라 휴업, 해설 H28")
	txt = _texts(t.main.stack.back())
	t.ok(txt.contains("! 휴업 중") and t.main.stack.back().find_child("ShopShort", true, false) != null, tag + ": '! 휴업 중'과 부족액")
	for i in 2:
		await hc._press(t.main.stack.back(), "AmtMinus10")   # 새로 연 장부는 10만에서 시작, 끝(1만)에 닿으면 멈춘다
	for i in 5:
		await hc._press(t.main.stack.back(), "AmtPlus10")
	al = t.main.stack.back().find_child("AmountLabel", true, false) as Label
	t.ok(al != null and al.text == "51만 원", tag + ": [-10만]은 1만에서 멈추고 [+10만] 다섯 번 → 51만 원 (%s)" % ("" if al == null else al.text))
	var bal1 := Shop.balance(t.game.state)
	await hc._press(t.main.stack.back(), "ShopIn")
	t.ok(Shop.balance(t.game.state) == bal1 + 510000, tag + ": [입금] 51만")
	await t.settle()
	if Shop.reopening(t.game.state):
		txt = _texts(t.main.stack.back())
		var sc: Control = t.main.stack.back().find_child("ShopScene", true, false)
		t.ok(txt.contains("다음 마감에 다시 열어") and not txt.contains("! 휴업 중") and sc != null and not bool(sc.get("off")), tag + ": 입금으로 부족이 풀리면 바로 '다음 마감에 다시 열어', 셔터 올림")
		t.ok(txt.contains("휴업"), tag + ": 지난 휴업 기록은 장부에 남음")
	else:
		t.ok(false, tag + ": 51만 입금 뒤에도 부족(시험 흐름 확인 필요)")
	await _until_close()
	await _to_shop()
	t.ok(str((t.game.state.shop_log.back() as Dictionary)["kind"]) == "close", tag + ": 입금 뒤 다음 마감에 영업 재개")
	# 폐업
	var get := Shop.value(t.game.state)
	var c2: int = t.game.state.cash
	await hc._press(t.main.stack.back(), "ShopShut")
	t.ok(hc._is("ConfirmSheet"), tag + ": [폐업] → 확인창")
	txt = _texts(t.main.stack.back())
	t.ok(txt.contains("시설 처분가") and txt.contains("시설 손실") and txt.contains("받는 돈") and txt.contains("가게 전체 결과"), tag + ": 폐업 확인 통장·처분가·시설 손실·전체 결과")
	await hc._press(t.main.stack.back(), "Execute")
	t.ok(not Shop.has(t.game.state) and t.game.state.cash + t.game.state.unpaid >= c2 + get - 1 and t.game.state.cash <= c2 + get, tag + ": 폐업 → 개인 현금 +%s" % Fmt.won(get))
	t.ok(hc._is("ShopPage") and t.main.stack.back().find_child("ShopOpen_toast", true, false) != null, tag + ": 다시 세 후보")
	await t.settle()
	var pg: Control = t.main.stack.back()
	t.ok(pg.find_child("ShopRecent", true, false) != null and pg.find_child("ShopPastList", true, false) != null and t.game.state.shop_past.size() == 1, tag + ": 맨 위 최근 결과와 지난 가게")
	t.ok(int((pg.get("scroll") as ScrollContainer).scroll_vertical) == 0, tag + ": 폐업 뒤 맨 위부터")
	t.main.close_all()
	await t.settle()
	return n


func _to_shop() -> void:
	t.game.touch()
	t.main.after_action(null)
	await t.settle()
	t.main.close_all()
	await t.settle()
	await hc._click_tab("Tab_money")
	await hc._press(t.main.stack.back(), "Shop")


## 마감(영업·휴업) 한 줄이 새로 생길 때까지 시뮬 전략 career의 일상 행동을 한다.
func _until_close() -> void:
	var n0: int = t.game.state.shop_log.size()
	var steps := 0
	while steps < 60:
		var grew := false
		for i in range(n0, t.game.state.shop_log.size()):
			grew = grew or ["close", "off"].has(str((t.game.state.shop_log[i] as Dictionary)["kind"]))
		if grew:
			break
		_step()
		steps += 1


func _step() -> void:
	var sp: Dictionary = Strat.next("career", t.game.state)
	if sp.is_empty() or ["contract", "stock", "shop", "bank", "car"].has(str(sp.get("t", ""))):
		sp = Strat.fallback(t.game.state, false)
	if sp.is_empty() or t.game.run(sp, true).is_empty():
		t.game.run(Strat.fallback(t.game.state, false), true)
	t.game.state.pending_settlement = {}


## 시뮬 전략 career의 일상 행동(가장 싼 월세 계약 포함)을 more가 참인 동안 한다.
func _earn(more: Callable) -> void:
	Strat.setup("career", t.game.state)
	var steps := 0
	while more.call(t.game.state) and steps < 3000:
		var sp: Dictionary = Strat.next("career", t.game.state)
		if sp.is_empty():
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
