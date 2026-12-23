class_name AlbumPage
extends Page
## 7편 앨범(SCREEN_PLAN 26, ROADMAP 7편 새 화면 하나: 업적과 결말을 앨범에 통합).
##   진행 중: 기록 → [앨범]. 지금 인생의 사진 네 칸(빈칸은 아직 남은 조건)과 지난 가게.
##   끝난 인생: 결말 한 줄 · 성적표(최종액·총점·등급·분야별 근거) · 사진 네 칸 · 지난 가게.
##   지난 인생 열람(past): 같은 내용, 아래에는 [기록으로]만(닫으면 기록으로 돌아온다).
## 읽기만 한다. 시간과 돈을 쓰지 않는다.

var rec: Dictionary = {}    ## 끝난 인생 묶음. 비면 진행 중인 지금 인생
var past := false
var focus := ""             ## "report"면 성적표부터, "photos"면 사진부터 보인다
var _shown := false


func _init(p_rec: Dictionary = {}, p_past: bool = false, p_focus: String = "") -> void:
	rec = p_rec
	past = p_past
	focus = p_focus
	super(Ending.ui("past") if past else Ending.ui("album"))
	if past:
		var f := make_foot()
		var back := UiKit.button(Ending.ui("to_records"), "plain", UiKit.BTN_H)
		back.name = "AlbumToRecords"
		back.pressed.connect(func() -> void: App.me.pop(self))
		f.add_child(back)


func refresh() -> void:
	UiKit.clear(body)
	var first := not _shown
	_shown = true
	if rec.is_empty():
		_current(first)
	else:
		_ended(first)


func _current(first: bool) -> void:
	var s := Game.state
	body.add_child(UiKit.label("%s · %s" % [s.name, Ending.me_line(s)], UiKit.FS_SMALL, UiKit.SUB))
	body.add_child(UiKit.label("공개 업적(사진) %d / 3" % Album.scored_count(s), UiKit.FS_NUM, UiKit.TEXT))
	var cards := AlbumCards.photos(body, s.photos, false)
	if first:
		AlbumCards.flip_in(cards)
	AlbumCards.shops(body, {"shop_past": s.shop_past})
	if not Game.past_lives().is_empty():   # 새 인생의 빈 앨범에서도 지난 인생 사진으로 바로(7편 테스트 하13)
		var b := UiKit.button(Ending.ui("past_more"), "plain", UiKit.BTN_H)
		b.name = "AlbumPast"
		b.pressed.connect(func() -> void: App.me.open("past_lives"))
		body.add_child(b)


func _ended(first: bool) -> void:
	var line := UiKit.label(str(rec.get("line", "")), UiKit.FS_TITLE, UiKit.TEXT)
	line.name = "AlbumLine"
	body.add_child(line)
	var why: Dictionary = Ending.data()["ui"]["reason"]
	body.add_child(UiKit.label("%s · %s · %d세" % [Fmt.when(int(rec.get("t", 0))), str(why.get(str(rec.get("reason", "")), "")), int(rec.get("age", 0))], UiKit.FS_SMALL, UiKit.SUB))
	var rep := AlbumCards.report(body, rec, first and focus != "photos")
	var ls: Dictionary = rec.get("last_settle", {})
	if not ls.is_empty():
		body.add_child(UiKit.row(Ending.ui("last_settle"), "%d번째 · 주거비 %s · 남은 현금 %s" % [int(ls.get("number", 0)), Fmt.won(int(ls.get("rent", 0))), Fmt.won(int(ls.get("cash", 0)))]))
	body.add_child(UiKit.rule())
	var ph := UiKit.label(Ending.ui("album"), UiKit.FS_TITLE, UiKit.TEXT)
	ph.name = "AlbumPhotosTitle"
	body.add_child(ph)
	var cards := AlbumCards.photos(body, rec.get("photos", []), true)
	if first:
		AlbumCards.flip_in(cards)
	AlbumCards.shops(body, rec)
	if first and focus == "photos":
		_scroll_to(ph)
	elif first and focus == "report":
		_scroll_to(rep)


func _scroll_to(c: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(c) and is_instance_valid(scroll):
		scroll.scroll_vertical = int(c.position.y)
