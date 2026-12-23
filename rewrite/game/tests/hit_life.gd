extends RefCounted
## 단추 맞힘 시험의 7편 묶음(hit_test.gd가 부른다). 새 인생 → 시험용 빠른 길(글자 판 '건너뛰기'와 같은 일반 대기)로 마지막 날 →
## 띠 '! 마지막 날' → 기록 위 [앨범] [은퇴 검토] [마지막 날까지 보내기] → [앨범](사진 칸) → [은퇴 검토] → [계속 살기](그대로)
## → [마지막 날까지 보내기] → 확인 → [보내기] → 결말(마지막 사진·자연사 문구) → [성적표](총점·등급) → [앨범](사진) →
## [새 인생] → [앨범으로](돌아옴) → [새 인생] → 캐릭터 → [이 이름으로 시작] → 물려받는 것 0(시작금 그대로), 기록 [지난 인생] → 앨범(읽기 전용) → [기록으로].
## 이어서 은퇴 저장 실패 → '기록을 저장하지 못했어.' [다시 저장]만 → 다시 저장 → 결말, 지난 인생 둘.

const HitCareer = preload("res://tests/hit_career.gd")
const CliLife = preload("res://tools/cli_life.gd")

var t   ## hit_test 인스턴스
var hc


func run(test: Variant, tag: String) -> int:
	t = test
	hc = HitCareer.new()
	hc.t = test
	var n := 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(t.game.album_path()))
	t.game.start_life("somi")
	t.main.start_play()
	await t.settle()
	var s: GameState = t.game.state
	CliLife.skip(s, 1799)
	t.game.touch()
	t.main.start_play()
	await t.settle()
	t.ok(Ending.last_day(s), "%s: 빠른 길로 마지막 24시간 (%s)" % [tag, Fmt.when(s.clock)])
	var band := t.main.base.find_child("BandBtn", true, false) as Button
	var bt: String = "" if band == null else _texts(band)
	t.ok(bt.contains("마지막 날"), "%s: 띠에 '! 마지막 날' (%s)" % [tag, bt.strip_edges()])
	await hc._click_tab("BandBtn")
	t.ok(hc._is("InfoPage"), tag + ": 띠 → 기록")
	var page: Control = t.main.stack.back()
	for nm: String in ["RecAlbum", "RecRetire", "RecPass"]:
		t.ok(page.find_child(nm, true, false) != null, "%s: 기록 위 %s" % [tag, nm])
	n += await hc._check_page(tag + " 기록 마지막 날")
	await hc._press(t.main.stack.back(), "RecAlbum")
	t.ok(hc._is("AlbumPage"), tag + ": [앨범] → 앨범")
	page = t.main.stack.back()
	t.ok(page.find_child("Photo_dinner", true, false) != null and page.find_child("Photo_last", true, false) != null, tag + ": 사진 네 칸")
	n += await hc._check_page(tag + " 앨범 진행 중")
	t.main.pop(page)
	await t.settle()
	await hc._press(t.main.stack.back(), "RecRetire")
	t.ok(hc._is("RetireSheet"), tag + ": [은퇴 검토] → 은퇴 검토")
	t.ok(t.game.state.helper_seen.has("H31"), tag + ": 은퇴 해설 H31")
	n += await hc._check_page(tag + " 은퇴 검토")
	var c0: int = s.clock
	await hc._press(t.main.stack.back(), "RetireStay")
	t.ok(hc._is("InfoPage") and s.ended.is_empty() and s.clock == c0, tag + ": [계속 살기] 그대로")
	await hc._press(t.main.stack.back(), "RecPass")
	t.ok(hc._is("ConfirmSheet"), tag + ": [마지막 날까지 보내기] → 확인")
	var go := t.main.stack.back().find_child("Execute", true, false) as Button
	t.ok(go != null and go.text == Ending.ui("pass_go"), tag + ": 확인 단추 '보내기'")
	await hc._press(t.main.stack.back(), "Execute")
	await t.settle()
	await t.frames(4)
	s = t.game.state
	t.ok(str(s.ended.get("reason", "")) == "natural", tag + ": 자연사")
	t.ok(_base_is("EndingScreen"), tag + ": 결말 화면")
	var line := t.main.base.find_child("EndLine", true, false) as Label
	t.ok(line != null and line.text.contains("여든 번째 생일 아침"), tag + ": 자연사 문구")
	t.ok(t.game.past_lives().size() == 1, tag + ": 앨범 파일에 한 인생")
	n += await _check_base(tag + " 결말")
	await _press_base("EndReport")
	t.ok(hc._is("AlbumPage"), tag + ": [성적표] → 앨범(성적표)")
	page = t.main.stack.back()
	var tot := page.find_child("ReportTotal", true, false) as Label
	t.ok(tot != null and tot.text == "%.1f" % float(s.ended["avg"]), tag + ": 총점 %s" % ("" if tot == null else tot.text))
	t.ok(page.find_child("ReportGrade", true, false) != null, tag + ": 등급")
	n += await hc._check_page(tag + " 성적표")
	t.main.pop(page)
	await t.settle()
	await _press_base("EndAlbum")
	t.ok(hc._is("AlbumPage"), tag + ": [앨범] → 앨범(사진)")
	t.main.pop(t.main.stack.back())
	await t.settle()
	await _press_base("EndNewLife")
	t.ok(_base_is("CharSelectScreen"), tag + ": [새 인생] → 캐릭터 고르기")
	var back := t.main.base.find_child("SelectBack", true, false) as Button
	t.ok(back != null and back.text == Ending.ui("to_album"), tag + ": 뒤로 '앨범으로'")
	await _press_base("SelectBack")
	t.ok(_base_is("EndingScreen") and not t.game.state.ended.is_empty(), tag + ": 취소하면 결말·앨범으로")
	await _press_base("EndNewLife")
	await _press_base("Char_taeo")
	t.ok(hc._is("CharDetailSheet"), tag + ": 캐릭터 상세")
	var st := t.main.stack.back().find_child("Start", true, false) as Button
	t.ok(st != null and st.text == Ending.ui("start_here"), tag + ": [이 이름으로 시작]")
	await hc._press(t.main.stack.back(), "Start")
	await t.settle()
	if _base_is("IntroScreen"):   # 첫 인생 소개(설정에서 건너뛸 수 있다)
		t.main.start_play()
		await t.settle()
	s = t.game.state
	t.ok(_base_is("PlayScreen") and s.ended.is_empty() and s.char_id == "taeo", tag + ": 새 인생 시작")
	t.ok(s.cash == int(Db.character("taeo")["cash"]) and s.photos.is_empty() and s.shop_past.is_empty(), tag + ": 돈·사진·가게는 물려받지 않음")
	await hc._click_tab("BandBtn")
	await hc._press(t.main.stack.back(), "RecPast")
	t.ok(hc._is("InfoPage") and t.main.stack.back().find_child("PastLife_0", true, false) != null, tag + ": [지난 인생] 목록")
	await hc._press(t.main.stack.back(), "PastLife_0")
	t.ok(hc._is("AlbumPage"), tag + ": 지난 인생 앨범")
	page = t.main.stack.back()
	t.ok(page.find_child("AlbumLine", true, false) != null and (page.find_child("AlbumLine", true, false) as Label).text.contains("박소미"), tag + ": 지난 인생 결말 문구")
	n += await hc._check_page(tag + " 지난 인생")
	await hc._press(page, "AlbumToRecords")
	t.ok(hc._is("InfoPage"), tag + ": [기록으로] 돌아옴")
	t.main.close_all()
	await t.settle()
	# 저장 실패 → 다시 저장
	t.game.write_fail = true
	t.game.run({"t": "life", "op": "retire"})
	t.main.after_action(null)
	await t.settle()
	t.ok(t.game.end_failed and _base_is("EndingScreen") and t.main.base.find_child("EndRetry", true, false) != null, tag + ": 저장 실패면 [다시 저장]만")
	t.ok(t.main.base.find_child("EndNewLife", true, false) == null, tag + ": 실패 중엔 [새 인생] 없음")
	t.game.write_fail = false
	await _press_base("EndRetry")
	t.ok(not t.game.end_failed and t.main.base.find_child("EndNewLife", true, false) != null, tag + ": 다시 저장 → 결말")
	t.ok(t.game.past_lives().size() == 2, tag + ": 지난 인생 둘")
	t.ok(str(t.game.past_lives()[0].get("reason", "")) == "retire", tag + ": 최신 종료순")
	return n


func _base_is(kind: String) -> bool:
	return t.main.base != null and str(t.main.base.get_script().get_global_name()) == kind


func _press_base(name: String) -> void:
	await hc._press(t.main.base, name)
	await t.settle()


## 기본 화면(결말·캐릭터 고르기)의 단추: 화면 안·88 이상.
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
