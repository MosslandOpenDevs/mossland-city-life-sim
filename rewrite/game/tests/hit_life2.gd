extends RefCounted
## 단추 맞힘 시험의 7편 마무리 묶음(hit_test.gd가 HitLife 뒤에 부른다, notes/playtest-chapter-7.md).
## 1,800일 밤 머리띠 시계가 칸 안에 다 보임 → 일 탭 전체 공고의 '! 마지막 날 넘음' 이유 줄 → 은퇴 검토(미반영 0원 줄 없음, 해설 이름 줄 나눔)
## → 은퇴 → 제목 화면 [이어하기] 글이 화면 폭 안 → 결말에서 전환 직후 이동 없는 첫 누름 → 캐릭터 고르기 '남는 것' 한 줄
## → 둘째 인생은 안내 없이 메인 → 기록 [앨범] → [지난 인생 보기] → 지난 인생 목록.

const HitCareer = preload("res://tests/hit_career.gd")
const CliLife = preload("res://tools/cli_life.gd")

var t
var hc


func run(test: Variant, tag: String) -> int:
	t = test
	hc = HitCareer.new()
	hc.t = test
	tag += " 7편 마무리"
	var n := 0
	t.game.start_life("somi")
	var s: GameState = t.game.state
	CliLife.skip(s, 1799)
	s.clock = Ending.end_at(s) - 480   # 1,800일 22:00
	t.game.touch()
	t.main.start_play()
	await t.settle()
	var tl := t.main.base.find_child("TimeLabel", true, false) as Label
	var fs := tl.get_theme_font_size("font_size")
	var w := tl.get_theme_font("font").get_string_size(tl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	t.ok(tl.text.ends_with(Fmt.hhmm(s.clock)) and tl.text.begins_with(str(Fmt.day_of(s.clock))), "%s: 시계 글 '%s'" % [tag, tl.text])
	t.ok(w <= tl.size.x + 0.5, "%s: 시계가 칸 안에 다 보임 (글 %.0f / 칸 %.0f, 글자 %d)" % [tag, w, tl.size.x, fs])
	t.ok(fs >= UiKit.FS_SMALL, "%s: 시계 글자 %d ≥ %d" % [tag, fs, UiKit.FS_SMALL])
	print("  [%s] 시계 '%s' 글자 %d · 글 %.0f / 칸 %.0f" % [tag, tl.text, fs, w, tl.size.x])
	await hc._click_tab("Tab_work")
	var page: Control = t.main.stack.back()
	if page.find_child("AllJobs", true, false) != null:
		await hc._press(page, "AllJobs")
	var over := 0
	for b: Button in t._buttons(t.main.stack.back()):
		if str(b.name).begins_with("Job_") and b.text.contains("! " + Ending.ui("over_short")):
			over += 1
			t.ok(b.disabled, "%s: 넘는 공고는 흐림 (%s)" % [tag, b.name])
	t.ok(over > 0, "%s: 일 탭에 '! 마지막 날 넘음' 이유 줄 %d개" % [tag, over])
	t.main.close_all()
	await t.settle()
	await hc._click_tab("BandBtn")
	await hc._press(t.main.stack.back(), "RecRetire")
	page = t.main.stack.back()
	t.ok(hc._is("RetireSheet"), tag + ": 은퇴 검토")
	var txt := _texts(page)
	if int(Ending.worth(s)["extra"]) == 0:
		t.ok(not txt.contains(Ending.ui("worth_extra")), tag + ": 미반영 0원이면 줄 없음")
	t.ok(txt.contains(Ending.ui("retire_text")), tag + ": 은퇴 안내 새 문구")
	var h := page.find_child("RetireHelper", true, false) as Label
	t.ok(h != null and h.text.begins_with(Helper.who() + "\n"), tag + ": 해설 이름과 문장 사이 줄 나눔")
	n += await hc._check_page(tag + " 은퇴 검토")
	await hc._press(page, "RetireGo")
	await t.settle()
	t.ok(_base_is("EndingScreen") and str(s.ended.get("reason", "")) == "retire", tag + ": 은퇴 → 결말")
	var last := Album.get_photo(s.ended.get("photos", []), "last")
	t.ok(str(last.get("name", "")) == str(Album.def("last")["retire"]["name"]), tag + ": 은퇴 사진 이름 '%s'" % str(last.get("name", "")))
	# 제목 화면: 끝난 인생의 [이어하기]
	t.main.show_base(load("res://ui/screens/title_screen.gd").new())
	await t.settle()
	var c := t.main.base.find_child("Continue", true, false) as Button
	var vr: Rect2 = t.root.get_visible_rect()
	t.ok(c != null and vr.encloses(c.get_global_rect()), "%s: [이어하기]가 화면 폭 안 (%s)" % [tag, "" if c == null else str(c.get_global_rect())])
	t.ok(c != null and not c.text.contains(str(s.ended.get("line", "?"))), tag + ": [이어하기]에 긴 결말 문장 없음")
	var logo := t.main.base.find_child("Logo", true, false) as Control
	t.ok(logo != null and vr.encloses(logo.get_global_rect()), tag + ": 로고가 밀리지 않음")
	await _press_base("Continue")
	t.ok(_base_is("EndingScreen"), tag + ": 이어하기 → 결말")
	# 전환 직후 이동 없는 첫 누름(웹 터치에서 첫 누름을 삼킨다는 신고 확인)
	var nl := t.main.base.find_child("EndNewLife", true, false) as Button
	await _raw_tap(nl.get_global_rect().get_center())
	await t.settle()
	t.ok(_base_is("CharSelectScreen"), tag + ": 결말 직후 이동 없는 첫 누름도 [새 인생]")
	n += await _check_base(tag + " 캐릭터 고르기")
	await _press_base("Char_narae")
	t.ok(t.main.stack.back().find_child("CarryLine", true, false) != null, tag + ": 시작 창에 '남는 것' 한 줄")
	await hc._press(t.main.stack.back(), "Start")
	await t.settle()
	t.ok(_base_is("PlayScreen"), tag + ": 둘째 인생부터 시작 안내 없이 메인")
	await hc._click_tab("BandBtn")
	await hc._press(t.main.stack.back(), "RecAlbum")
	page = t.main.stack.back()
	t.ok(page.find_child("AlbumPast", true, false) != null, tag + ": 새 인생 앨범에 [지난 인생 보기]")
	await hc._press(page, "AlbumPast")
	t.ok(hc._is("InfoPage") and t.main.stack.back().find_child("PastLife_0", true, false) != null, tag + ": [지난 인생 보기] → 지난 인생 목록")
	t.main.close_all()
	await t.settle()
	await hc._click_tab("NameBtn")
	t.ok(not _texts(t.main.stack.back()).contains("나이"), tag + ": 내 정보에 나이 줄 겹침 없음")
	t.main.close_all()
	await t.settle()
	return n


## 이동 신호 없이 누르고 뗀다(웹 자동 누름·터치 흉내).
func _raw_tap(pos: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = pos
		e.global_position = pos
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		e.pressed = down
		t.root.push_input(e, true)
		await t.frames(1)


func _base_is(kind: String) -> bool:
	return t.main.base != null and str(t.main.base.get_script().get_global_name()) == kind


func _press_base(name: String) -> void:
	await hc._press(t.main.base, name)
	await t.settle()


func _check_base(tag: String) -> int:
	var n := 0
	for b: Button in t._buttons(t.main.base):
		var r: Rect2 = b.get_global_rect()
		t.ok(t.root.get_visible_rect().has_point(r.get_center()), "%s: [%s] 화면 안" % [tag, b.text])
		t.ok(r.size.y >= 88.0, "%s: [%s] 터치 높이 %.0f" % [tag, b.text, r.size.y])
		n += 1
	return n


func _texts(n: Node) -> String:
	var out := ""
	if n is Label:
		out += (n as Label).text + "\n"
	elif n is Button:
		out += (n as Button).text + "\n"
	for c: Node in n.get_children():
		out += _texts(c)
	return out
