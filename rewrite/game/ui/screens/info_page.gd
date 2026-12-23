class_name InfoPage
extends Page
## 읽기만 하는 장: 장소 설명, 기록, 플레이 방법, 대화, 대화 상대 고르기. (내 정보는 나, 지갑은 돈 탭, 연락처·기록은 사람 탭)
## 시간과 돈을 쓰지 않는다.

var kind: String
var args: Dictionary


func _init(p_kind: String, p_args: Dictionary = {}) -> void:
	kind = p_kind
	args = p_args
	super({"place": "장소", "records": "기록", "howto": "플레이 방법", "talk": "대화", "people_here": "대화 상대", "past_lives": "지난 인생"}.get(kind, kind))


func refresh() -> void:
	UiKit.clear(body)
	match kind:
		"place":
			_place()
		"records":
			_records()
		"howto":
			for ln: String in Db.text("howto"):   # 점과 글을 나눠 줄바꿈된 둘째 줄도 들여 쓴다(1~3편 테스트 37)
				var row := UiKit.hbox(8)
				row.add_child(UiKit.label("·"))
				var tx := UiKit.label(ln)
				tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(tx)
				body.add_child(row)
		"talk":
			_talk()
		"past_lives":
			_past_lives()
		"people_here":
			for pid: String in PlaceMenu.people_here(Game.state):
				var nm: String = Db.person(pid).get("name", pid)
				var b := UiKit.button("%s 대화" % Fmt.josa(nm, "과/와"), "plain")
				b.pressed.connect(func() -> void:
					App.me.pop(self)
					App.me.open("talk", {"person": pid}))
				body.add_child(b)


## 장소 설명(장소 이름을 누르면): 이름 · 구역과 쓰임 · 설명 · 지금 거처 여부 · 여기 있는 사람 · 현장 행동.
func _place() -> void:
	var s := Game.state
	var pl := Db.place(s.location)
	var zone := str(pl.get("zone", ""))
	body.add_child(UiKit.label(str(pl.get("name", "")), UiKit.FS_TITLE, UiKit.TEXT))
	var use := ""
	for d: Dictionary in Db.districts():
		if d["id"] == zone:
			use = " · " + str(d["use"])
	body.add_child(UiKit.row("구역", Db.district_name(zone) + use))
	if Life.at_home(s):
		body.add_child(UiKit.row("지금 거처", Life.home_name(s)))
	body.add_child(UiKit.label(str(pl.get("desc", "")), UiKit.FS_BODY))
	var names: Array = []
	for pid: String in PlaceMenu.people_here(s):
		names.append(str(Db.person(pid).get("full_name", Db.person(pid).get("name", pid))))
	if not names.is_empty():
		body.add_child(UiKit.row("여기 있는 사람", ", ".join(PackedStringArray(names))))


## 기록(띠를 누르면): 위에 [앨범] [지난 인생] [은퇴 검토](마지막 24시간엔 [마지막 날까지 보내기]), 아래 최근 기록부터(SCREEN_PLAN 26).
func _records() -> void:
	_life_buttons()
	var recs: Array = Game.state.records
	for i in range(recs.size() - 1, maxi(-1, recs.size() - 41), -1):
		var r: Dictionary = recs[i]
		body.add_child(UiKit.label("%s  %s" % [Fmt.when(int(r["t"])), str(r["text"])], UiKit.FS_SMALL))


func _talk() -> void:
	var pid := str(args.get("person", ""))
	var p := Db.person(pid)
	var line := Actions.talk(Game.state, pid)
	Game.touch()
	body.add_child(UiKit.label(str(p.get("full_name", p.get("name", ""))), UiKit.FS_TITLE, UiKit.TEXT))
	body.add_child(UiKit.label(str(p.get("about", "")), UiKit.FS_SMALL, UiKit.SUB))
	body.add_child(UiKit.label(line, UiKit.FS_BODY))


## 7편 기록 위 단추 줄. 끝난 인생이면 없다.
func _life_buttons() -> void:
	var s := Game.state
	if not s.ended.is_empty():
		return
	body.add_child(UiKit.label(Ending.me_line(s), UiKit.FS_SMALL, UiKit.SUB))
	if Ending.last_day(s):
		var pb := UiKit.button(Ending.ui("pass"), "soft", UiKit.BTN_H)
		pb.name = "RecPass"
		pb.pressed.connect(func() -> void: App.me.act({"t": "life", "op": "pass"}))
		body.add_child(pb)
	var row := UiKit.hbox(12)
	var items := [["RecAlbum", Ending.ui("album"), func() -> void: App.me.open("album")]]
	if not Game.past_lives().is_empty():
		items.append(["RecPast", Ending.ui("past"), func() -> void: App.me.open("past_lives")])
	items.append(["RecRetire", Ending.ui("retire"), func() -> void: App.me.act({"t": "life", "op": "retire"})])
	for it: Array in items:
		var b := UiKit.expand(UiKit.button(str(it[1]), "plain", UiKit.BTN_H)) as Button
		b.name = str(it[0])
		b.pressed.connect(it[2])
		row.add_child(b)
	body.add_child(row)
	body.add_child(UiKit.rule())


## 지난 인생: 최신 종료순. 누르면 그 인생의 앨범(닫으면 여기로).
func _past_lives() -> void:
	var lives := Game.past_lives()
	if lives.is_empty():
		body.add_child(UiKit.label(Ending.ui("past_none"), UiKit.FS_BODY, UiKit.SUB))
		return
	var why: Dictionary = Ending.data()["ui"]["reason"]
	for i in lives.size():
		var e: Dictionary = lives[i]
		var txt := Ending.ui("life_row").replace("{번}", str(lives.size() - i)).replace("{이름}", str(e.get("name", ""))) \
			.replace("{때}", Fmt.when(int(e.get("t", 0)))).replace("{사유}", str(why.get(str(e.get("reason", "")), ""))) \
			.replace("{등급}", str(e.get("grade", ""))).replace("{총점}", "%.1f" % float(e.get("avg", 0.0)))
		var b := UiKit.button(txt, "plain", 120)
		b.name = "PastLife_%d" % i
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var rec := e
		b.pressed.connect(func() -> void: App.me.open("past_album", {"rec": rec}))
		body.add_child(b)
