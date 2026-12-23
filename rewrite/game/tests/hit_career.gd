extends RefCounted
## 단추 맞힘 시험의 2편 묶음(hit_test.gd가 부른다). 일 탭 점(첫 안내는 [?] 해설로) → 정규직 공고 → 상세 → 지원 확인 → 입사 → 직장 앞 메인 → 출근·승진(바로)·퇴사(확인)를 실제 좌표로 누른다.
## 창 안 단추는 화면 안에 보이게 스크롤한 뒤, 자기 자리의 맨 위 칸이 자기이고 터치 높이가 88 이상이어야 한다.

var t   ## hit_test 인스턴스


func run(test: Variant, tag: String) -> int:
	t = test
	var n := 0
	t.game.start_life("somi")
	t.main.start_play()
	await t.settle()
	var s: GameState = t.game.state
	s.contract = {"house": "h17", "type": "monthly", "start": s.clock, "deposit": 1680000, "rent_period": 280000}
	s.home = "house:h17"
	s.careers["서비스"] = 60 * 60
	t.game.touch()
	await t.settle()
	t.ok(str((t.main.base.find_child("Tab_work", true, false) as Button).text).ends_with("•"), tag + ": 일 탭에 점")
	await _click_tab("Tab_work")
	t.ok(_is("JobsPage") and t.game.state.helper_seen.has("H15"), tag + ": 처음 열면 안내 창 없이 [?]에 H15")
	t.ok(not (t.main.base.find_child("Tab_work", true, false) as Button).text.ends_with("•"), tag + ": 읽으면 점이 사라짐")
	n += await _check_page(tag + " 일 탭 무직")
	await _press(t.main.stack.back(), "CareerFind")
	t.ok(_is("CareerPage"), tag + ": [정규직 찾기] → 정규직 공고")
	n += await _check_page(tag + " 정규직 공고")
	await _press(t.main.stack.back(), "Career_hotel")
	t.ok(_is("CareerDetailSheet"), tag + ": 진로 행 → 상세 창")
	n += await _check_page(tag + " 진로 상세")
	await _press(t.main.stack.back(), "CareerApply")
	await t.settle()
	t.ok(not _is("ConfirmSheet"), tag + ": 무직일 때 [지원하기]는 확인창 없이 바로")
	t.ok(Career.employed(t.game.state) and Career.current_title(t.game.state) == "호텔 프런트 직원", tag + ": 입사 완료")
	t.ok(str(t.game.state.last_result.get("title", "")).contains("입사"), tag + ": 지원 결과 제목")
	n += await t._check_all(tag + " 입사 직후")
	t.game.state.hp = 100.0
	t.game.state.full = 80.0
	t.game.run({"t": "move", "to": "hotel"})
	await t.settle()
	n += await t._check_all(tag + " 직장 앞")
	t.main.go_tab("work")
	await t.settle()
	n += await _check_page(tag + " 일 탭 재직")
	var c0: int = t.game.state.cash
	await _press(t.main.stack.back(), "CareerWork")
	await t.settle()
	t.ok(not _is("ConfirmSheet") and t.game.state.cash > c0, tag + ": [출근]은 확인창 없이 바로 근무")
	t.main.close_all()
	await t.settle()
	t.game.state.abilities["화술"] = 50.0
	t.game.state.careers["서비스"] = 480 * 60
	t.game.touch()
	await t.settle()
	t.ok(str((t.main.base.find_child("Tab_work", true, false) as Button).text).ends_with("1"), tag + ": 승진 가능하면 일 탭에 숫자 1")
	t.main.go_tab("work")
	await t.settle()
	await _press(t.main.stack.back(), "CareerPromote")
	await t.settle()
	t.ok(Career.rank(t.game.state) == 1, tag + ": 승진은 확인창 없이 완료")
	t.main.go_tab("work")
	await t.settle()
	await _press(t.main.stack.back(), "CareerQuit")
	n += await _check_page(tag + " 퇴사 확인창")
	await _press(t.main.stack.back(), "Execute")
	await t.settle()
	t.ok(not Career.employed(t.game.state) and not t.game.state.careers.is_empty(), tag + ": 퇴사해도 경력 남음")
	n += await t._check_all(tag + " 퇴사 뒤")
	# '나' 설정 [연출 끄기]: 누르면 켜지고 한 번 더 누르면 꺼진다(시험 뒤 원래대로)
	t.main.open("me")
	await t.settle()
	n += await _check_page(tag + " 나 화면")
	var was := Motion.user_reduced()
	await _press(t.main.stack.back(), "MeMotion")
	t.ok(Motion.user_reduced() != was and Motion.reduced == (not was), tag + ": [연출 끄기]를 누르면 바뀜")
	await _press(t.main.stack.back(), "MeMotion")
	t.ok(Motion.user_reduced() == was, tag + ": 한 번 더 누르면 원래대로")
	t.main.close_all()
	await t.settle()
	return n


func _click_tab(name: String) -> void:
	var b := t.main.base.find_child(name, true, false) as Button
	await t._click(b.get_global_rect().get_center())
	await t.settle()


## 맨 위 장에서 이름으로 단추를 찾아 실제로 누른다.
func _press(page: Node, name: String) -> void:
	var b: Button = null
	for x: Button in t._buttons(page):
		if str(x.name) == name:
			b = x
	t.ok(b != null, "단추 %s 있음" % name)
	if b == null:
		return
	var sc: ScrollContainer = t._scroll_of(b)
	if sc != null:
		sc.ensure_control_visible(b)
		await t.frames(2)
	await t._click(b.get_global_rect().get_center())
	await t.settle()


## 맨 위 장의 보이는 단추를 모두: 화면 안, 터치 높이 88 이상, 자기 자리의 맨 위 칸이 자기.
func _check_page(tag: String) -> int:
	var page: Control = t.main.stack.back()
	var n := 0
	for b: Button in t._buttons(page):
		if b.mouse_filter == Control.MOUSE_FILTER_IGNORE:   # 잠긴 탭(빈자리)
			continue
		var sc: ScrollContainer = t._scroll_of(b)
		if sc != null:
			sc.ensure_control_visible(b)
			await t.frames(2)
		var pos := b.get_global_rect().get_center()
		t.ok(t.root.get_visible_rect().has_point(pos), "%s: [%s] 화면 안" % [tag, b.text.replace("\n", " ")])
		t.ok(b.get_global_rect().size.y >= 88.0, "%s: [%s] 터치 높이 %.0f" % [tag, b.text.replace("\n", " "), b.get_global_rect().size.y])
		var top: Control = await t._hover(pos)
		t.ok(top == b or (top != null and b.is_ancestor_of(top)), "%s: [%s] 맨 위 칸이 단추 (덮은 칸: %s)" % [tag, b.text.replace("\n", " "), "" if top == null else str(top.get_path())])
		n += 1
	t.ok(n >= 1, "%s: 단추 %d개" % [tag, n])
	return n


## 맨 위 장의 종류(클래스 이름 글). 화면 클래스를 직접 쓰면 자동 불러오기(Game)보다 먼저 컴파일돼 오류가 난다.
func _is(kind: String) -> bool:
	return not t.main.stack.is_empty() and str(t.main.stack.back().get_script().get_global_name()) == kind
