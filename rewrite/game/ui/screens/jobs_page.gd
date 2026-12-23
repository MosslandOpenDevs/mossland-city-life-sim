class_name JobsPage
extends Page
## [일] 탭(SCREEN_PLAN 07·14): 정규직 칸(2편) → 구인 목록 → 직장 기록. [지금 출발 가능] [보수순] [가까운 순] + [전체 공고 보기]. 누르면 바로 근무(숙소 만료를 넘길 때만 확인).
## 닫았다 열어도 필터와 스크롤을 지킨다(App이 이 장을 지우지 않고 숨긴다).

var now_only := true
var sort := ""          ## "", "pay", "near"
var place_filter := ""
var chips: Dictionary = {}


func _init() -> void:
	super("일")
	use_tab("work")
	var h := UiKit.hbox()
	for k: Array in [["now", "지금 출발 가능"], ["pay", "보수순"], ["near", "가까운 순"]]:
		var b := UiKit.expand(UiKit.button(k[1], "plain", UiKit.BTN_H, UiKit.FS_SMALL)) as Button
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		var key: String = k[0]
		b.pressed.connect(func() -> void:
			if key == "now":
				now_only = not now_only
			else:
				sort = "" if sort == key else key
			refresh())
		chips[key] = b
		h.add_child(b)
	top_bar.add_child(h)


func set_args(args: Dictionary) -> void:
	if args.get("all", false):
		place_filter = ""
		now_only = false
	elif args.has("place"):
		place_filter = str(args["place"])
		now_only = false
	elif args.has("open"):
		place_filter = ""
	if args.has("sort"):
		sort = str(args["sort"])
		now_only = true


func refresh() -> void:
	if place_filter != "" and Game.state != null and place_filter != Game.state.location:
		place_filter = ""   # 장소 필터는 그 장소에 있을 때만 지킨다(SCREEN_PLAN 1~3편 테스트 14)
	_paint_chips()
	rebuild_keep_scroll(_fill)
	if Career.tip_pending(Game.state):   # 안내 창 대신 [?] 해설 H15로 옮겼다(단순화 9)
		Career.mark_tip(Game.state)
		Helper.note(Game.state, "H15")
		Game.touch()


func _paint_chips() -> void:
	for k: String in chips:
		var on: bool = now_only if k == "now" else sort == k
		var b: Button = chips[k]
		var st := UiKit.box(UiKit.RAISED if on else UiKit.CARD, UiKit.TEXT if on else UiKit.BORDER, UiKit.BW)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, UiKit.TEXT)


func _fill() -> void:
	var s := Game.state
	if place_filter != "":
		body.add_child(UiKit.label("%s 공고만 보는 중" % Db.place(place_filter).get("name", ""), UiKit.FS_SMALL, UiKit.SUB))
	CareerCard.fill(body, s)
	var rows: Array = []
	for j: Dictionary in Db.jobs():
		if place_filter != "" and j["place"] != place_filter:
			continue
		var p := Actions.preview(s, {"t": "work", "id": j["id"]})
		if not p.has("work_start"):
			continue
		if now_only and not p["today"]:
			continue
		rows.append({"job": j, "p": p})
	match sort:
		"pay":
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["p"]["income"]) > int(b["p"]["income"]))
		"near":
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["p"]["travel"]) < int(b["p"]["travel"]))
		_:
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["p"]["work_start"]) < int(b["p"]["work_start"]))
	for r: Dictionary in rows:
		if bool(r["p"].get("locked", false)):
			Helper.note(s, "H10")
		body.add_child(_row(s, r["job"], r["p"]))
	if rows.is_empty():
		body.add_child(UiKit.label("지금 출발해서 오늘 일할 수 있는 공고가 없어.", UiKit.FS_BODY, UiKit.SUB))
	if now_only or place_filter != "":
		var all := UiKit.button("전체 공고 보기", "soft")
		all.name = "AllJobs"
		all.pressed.connect(func() -> void:
			now_only = false
			place_filter = ""
			refresh())
		body.add_child(all)
	_more(s)


## 공고 한 줄(SCREEN_PLAN 07): 날짜·시작과 끝·이동·자동 대기·근무 길이·보수·소모·단골 n/5. 못 하면 이유 한 줄로 흐리게.
## 누르면 바로 실행한다(확인창은 숙소 만료를 넘길 때만). [다음 회차]는 다음 시각을 보기만 한다.
func _row(s: GameState, j: Dictionary, p: Dictionary) -> Control:
	var st := int(p["work_start"])
	var day := "" if p["today"] else ("내일 " if Fmt.day_of(st) == Fmt.day_of(s.clock) + 1 else "%d일 차 " % Fmt.day_of(st))
	var prog := FirstMonth.progress_text(s, str(j["place"]))
	var head := "%s · %s" % [Db.place(str(j["place"])).get("name", ""), j["title"]]
	if prog != "":
		head += " · %s" % prog.get_slice(" ", prog.get_slice_count(" ") - 1)
	var t := "%s\n%s%s~%s · 이동 %s · 대기 %s\n%s · 체력 -%d" % [head, day, Fmt.hhmm(st), Fmt.hhmm(int(p["end"])), Fmt.dur(int(p["travel"])), Fmt.dur(int(p["wait"])),
		Fmt.won(int(p["income"])), int(round(WorkCalc.hp_cost(s, j)))]
	if not p.get("ok", false):
		t += "\n" + PreviewBase.why_line(p)
	elif bool(p.get("collapse_warn", false)):
		t += "\n! " + str(Db.file("main_ui")["collapse_warn"])   # 체력이 조금 모자라면 하고 나서 쓰러진다
	var b := UiKit.wrap(UiKit.button(t, "plain", 150))
	b.disabled = not p.get("ok", false)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiKit.with_icon(b, IconView.place(str(j["place"]), 56))
	b.name = "Job_" + str(j["id"])
	var id: String = j["id"]
	b.pressed.connect(func() -> void: App.me.act({"t": "work", "id": id}, self))
	return b


## 목록 아래: 직장 기록(2편).
func _more(s: GameState) -> void:
	CareerCard.log_rows(body, s)
