extends RefCounted
## 단추 맞힘 시험의 6편 묶음(hit_test.gd가 부른다). 새 인생에서 시뮬 전략 basic의 일상 행동으로 골목 카페만 다섯 번 일해 첫 단골이 된 뒤
## 실제 좌표로 잠긴 사람 탭이 열림 → [사람] → 연락처 윤서 '단골 일터 사람' → [안부 묻기](바로, 첫 답장·친구) → [윤서와](시장 국밥) → 확인 → [취소] 그대로
## → 다시 [윤서와] → [출발] → 같은 화면에 머묾, 함께한 약속·행복 +4·국밥 5,000원 → [혼자](사진 산책) → 확인 → [출발] → 관계는 그대로, 행복 +3.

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
	var tab := t.main.base.find_child("Tab_people", true, false) as Button
	t.ok(tab != null and tab.disabled, tag + ": 새 인생에서 사람 탭은 잠김")
	_earn_regular()
	var s: GameState = t.game.state
	t.ok(s.regulars.has("cafe") and Bond.open(s), "%s: 규칙대로 카페 단골 (%s)" % [tag, Fmt.when(s.clock)])
	t.game.touch()
	t.main.after_action(null)
	await t.settle()
	tab = t.main.base.find_child("Tab_people", true, false) as Button
	t.ok(tab != null and not tab.disabled, tag + ": 첫 단골에 사람 탭 열림")
	await hc._click_tab("Tab_people")
	t.ok(hc._is("PeoplePage"), tag + ": [사람] → 연락처")
	var page: Control = t.main.stack.back()
	var txt := _texts(page)
	t.ok(txt.contains("서윤서 · " + Bond.stage_name("regular")) and txt.contains("휴일") and txt.contains("행복"), tag + ": 연락처에 윤서(단골 일터 사람)·휴일 코스·행복")
	t.ok(t.game.state.helper_seen.has("H29"), tag + ": 안부 길잡이 H29")
	t.ok(page.find_child("BondScene", true, false) != null, tag + ": 장면")
	var mc := page.find_child("BondCash", true, false) as Label
	var mh := page.find_child("BondHp", true, false) as Label
	t.ok(mc != null and mc.text.contains(Fmt.won(t.game.state.cash)) and mh != null and mh.text.contains("체력"), tag + ": 머리줄 아래 현금·체력")
	var ch := page.find_child("ContactsHint", true, false) as Label
	t.ok(ch != null and ch.text == Bond.ui("more_hint"), tag + ": 일부만 열리면 남은 연락처 한 줄")
	t.ok(page.find_child("BondWith_gukbap_yunseo", true, false) == null, tag + ": 안부 전에는 [윤서와] 없음")
	n += await hc._check_page(tag + " 연락처 처음")
	var c0: int = t.game.state.cash
	var t0: int = t.game.state.clock
	await hc._press(t.main.stack.back(), "BondAsk_yunseo")
	t.ok(hc._is("PeoplePage"), tag + ": [안부 묻기]는 확인 없이 같은 화면")
	s = t.game.state
	t.ok(Bond.is_friend(s, "yunseo") and s.cash == c0 and s.clock == t0, tag + ": 친구가 됨, 시간·돈 0")
	await t.frames(3)
	await t.settle()   # 연출을 켠 판에서도 말풍선이 뜰 때까지
	page = t.main.stack.back()
	var bl := page.find_child("BondLine", true, false) as Label
	t.ok(bl != null and bl.text == str(Bond.person("yunseo")["reply"]), tag + ": 장면 말풍선에 첫 답장 (%s)" % ("" if bl == null else bl.text))
	t.ok(_texts(page).contains("서윤서 · " + Bond.stage_name("friend")), tag + ": 단계가 친구로")
	t.ok(page.find_child("BondAsk_yunseo", true, false) == null, tag + ": [안부 묻기]는 한 번만")
	n += await hc._check_page(tag + " 연락처 친구")
	await hc._press(t.main.stack.back(), "BondWith_gukbap_yunseo")
	t.ok(hc._is("ConfirmSheet"), tag + ": [윤서와] → 확인창")
	txt = _texts(t.main.stack.back())
	t.ok(txt.contains("돌아오는 시각") and txt.contains("총비용") and txt.contains("코스 행복") and txt.contains("행복 순변화") and txt.contains("각자 부담") and txt.contains(Bond.ui("go")), tag + ": 확인 복귀 시각·총비용·상태·각자 부담·[출발]")
	n += await hc._check_page(tag + " 국밥 확인")
	await hc._press(t.main.stack.back(), "Cancel")
	s = t.game.state
	t.ok(hc._is("PeoplePage") and s.cash == c0 and s.clock == t0 and not Bond.has_promise(s, "yunseo"), tag + ": [취소]하면 그대로")
	var h0: float = s.happy
	var loc: String = s.location
	await hc._press(t.main.stack.back(), "BondWith_gukbap_yunseo")
	await hc._press(t.main.stack.back(), "Execute")
	s = t.game.state
	t.ok(hc._is("PeoplePage") or hc._is("SettlementPage"), tag + ": [출발] → 같은 화면에 머묾")
	t.ok(Bond.has_promise(s, "yunseo") and s.cash == c0 - 5000 and s.location == loc, tag + ": 함께한 약속, 국밥 5,000원, 원위치 (%s)" % Fmt.won(s.cash))
	t.ok(int((s.bond_log.back() as Dictionary)["happy"]) == Fmt.stat(s.happy) - Fmt.stat(h0), tag + ": 휴일 기록 행복 = 실제 순변화 (%d → %d)" % [int(h0), int(s.happy)])
	var mc2 := t.main.stack.back().find_child("BondCash", true, false) as Label
	t.ok(not hc._is("PeoplePage") or (mc2 != null and mc2.text.contains(Fmt.won(s.cash))), tag + ": 다녀온 뒤 현금 줄 갱신")
	t.ok(s.helper_seen.has("H30"), tag + ": 첫 약속 해설 H30")
	if hc._is("SettlementPage"):
		t.main.pop()
		await t.settle()
	await t.frames(3)
	await t.settle()   # 연출을 켠 판에서도 말풍선이 뜰 때까지
	page = t.main.stack.back()
	t.ok(_texts(page).contains("서윤서 · " + Bond.stage_name("promise")), tag + ": 단계가 함께한 약속으로")
	bl = page.find_child("BondLine", true, false) as Label
	t.ok(bl != null and bl.text == str(Bond.person("yunseo")["done_with"]), tag + ": 장면 말풍선에 첫 동행 대사")
	n += await hc._check_page(tag + " 연락처 약속 뒤")
	h0 = s.happy
	var n_log: int = s.bond_log.size()
	await hc._press(t.main.stack.back(), "BondSolo_photo")
	t.ok(hc._is("ConfirmSheet"), tag + ": [혼자] → 확인창")
	await hc._press(t.main.stack.back(), "Execute")
	s = t.game.state
	t.ok(s.bond_log.size() == n_log + 1 and int(Bond.entry(s, "yunseo")["times"]) == 1, tag + ": 혼자 산책은 기록만, 관계 그대로")
	t.ok(int((s.bond_log.back() as Dictionary)["happy"]) == Fmt.stat(s.happy) - Fmt.stat(h0), tag + ": 사진 산책 기록 = 실제 순변화")
	if hc._is("SettlementPage"):
		t.main.pop()
		await t.settle()
	t.main.close_all()
	await t.settle()
	await hc._press(t.main.base, "NameBtn")
	t.ok(hc._is("MePage") and _texts(t.main.stack.back()).contains("인맥"), tag + ": 나에 행복·인맥")
	t.main.close_all()
	await t.settle()
	return n


## 시뮬 전략 basic의 일상 행동을 하되 일은 골목 카페 공고만(카페 단골이 될 때까지).
func _earn_regular() -> void:
	Strat.setup("basic", t.game.state)
	var steps := 0
	while not t.game.state.regulars.has("cafe") and steps < 600:
		Strat.allowed_jobs = ["cafe", "cafe_eve"]
		var sp: Dictionary = Strat.next("basic", t.game.state)
		if sp.is_empty():
			sp = Strat.fallback(t.game.state, false)
		if sp.is_empty() or t.game.run(sp, true).is_empty():
			break
		t.game.state.pending_settlement = {}
		steps += 1
	Strat.allowed_jobs = []


func _texts(n: Node) -> String:
	var out := ""
	if n is Label:
		out += (n as Label).text + "\n"
	elif n is Button:
		out += (n as Button).text + "\n"
	for c: Node in n.get_children():
		out += _texts(c)
	return out
