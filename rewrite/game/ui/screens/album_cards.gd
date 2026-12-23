class_name AlbumCards
## 7편 앨범 화면 조각(SCREEN_PLAN 26): 사진 칸(찍힌 사진·빈칸), 성적표(최종액·총점·등급·다섯 분야 원점수와 근거), 지난 가게.
## 끝난 인생의 묶음(rec, Ending.finish가 만든 값)이나 진행 중 상태의 사진만 그린다. 계산하지 않는다.


## 사진 네 칸(저녁·입주·납부·마지막 순, 두 칸씩 두 줄). ended면 빈칸 글이 '이번 인생에는 남기지 못한 사진'.
static func photos(body: VBoxContainer, shots: Array, ended: bool) -> Array:
	var cards: Array = []
	var grid := GridContainer.new()
	grid.name = "AlbumPhotos"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 24)
	for d: Dictionary in Album.defs():
		var ph := Album.get_photo(shots, str(d["id"]))
		var c := card(d, ph, ended, 300.0)
		grid.add_child(c)
		cards.append(c)
	body.add_child(grid)
	return cards


## 사진 한 장 카드: 그림 + 장면 이름 + (날짜·장소·나이) + 사진 밑 문구. 빈칸은 조건 글.
static func card(d: Dictionary, ph: Dictionary, ended: bool, px: float) -> VBoxContainer:
	var v := UiKit.vbox(6)
	v.name = "Photo_" + str(d["id"])
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pv := PhotoView.new(ph, px)
	pv.name = "PhotoView"
	v.add_child(pv)
	var nm := UiKit.label(str(d["name"]), UiKit.FS_SMALL, UiKit.TEXT)
	nm.add_theme_font_override("font", UiKit.bold())
	v.add_child(nm)
	if ph.is_empty():
		v.add_child(UiKit.label(Ending.ui("empty_done") if ended else str(d["need"]), UiKit.FS_SMALL, UiKit.SUB))
	else:
		v.add_child(UiKit.label("%s · %d세\n%s" % [Fmt.when(int(ph["t"])), int(ph.get("age", 20)), str(ph.get("place_name", ""))], UiKit.FS_SMALL, UiKit.SUB))
		v.add_child(UiKit.label(str(ph.get("caption", "")), UiKit.FS_SMALL, UiKit.TEXT))
	return v


## 성적표: 최종 순자산 · 총점 · 등급 · 다섯 분야(원점수, 근거). 숫자는 처음 볼 때 0부터 올라간다(연출을 끄면 끝 값).
static func report(body: VBoxContainer, rec: Dictionary, count_up: bool) -> Control:
	var c := UiKit.card(24)
	c.name = "AlbumReport"
	var v := UiKit.vbox(10)
	var title := UiKit.label(Ending.ui("report"), UiKit.FS_TITLE, UiKit.TEXT)
	v.add_child(title)
	var w: Dictionary = rec.get("worth", {})
	var fin := int(w.get("final", 0))
	var wr := UiKit.row(Ending.ui("final_worth"), Fmt.won(fin))
	wr.name = "ReportWorth"
	v.add_child(wr)
	if int(w.get("extra", 0)) > 0:
		v.add_child(UiKit.row(Ending.ui("worth_extra"), "-" + Fmt.won(int(w["extra"]))))
	var head := UiKit.hbox(16)
	var tot := UiKit.label("", UiKit.FS_REWARD, UiKit.MONEY, false)
	tot.name = "ReportTotal"
	tot.add_theme_font_override("font", UiKit.bold())
	head.add_child(tot)
	var gr := UiKit.label(str(rec.get("grade", "C")), UiKit.FS_REWARD, UiKit.MONEY, false)
	gr.name = "ReportGrade"
	gr.add_theme_font_override("font", UiKit.bold())
	head.add_child(UiKit.label(Ending.ui("total"), UiKit.FS_SMALL, UiKit.SUB, false))
	head.add_child(gr)
	head.move_child(tot, 1)
	v.add_child(head)
	var fields: Dictionary = rec.get("scores", {})
	var why: Dictionary = rec.get("why", {})
	var names: Dictionary = Ending.data()["ui"]["fields"]
	var nums: Array = []
	for k: String in ["asset", "happy", "honor", "network", "achieve"]:
		var row := UiKit.row(str(names[k]), "")
		row.name = "Report_" + k
		v.add_child(row)
		nums.append([row.get_child(1) as Label, float(fields.get(k, 0.0))])
		v.add_child(UiKit.label(str(why.get(k, "")), UiKit.FS_SMALL, UiKit.SUB))
	v.add_child(UiKit.label(Ending.ui("achieve_note"), UiKit.FS_SMALL, UiKit.SUB))   # 옛 저장의 측정 시작은 행복 근거 줄이 이미 말한다(7편 테스트 하11)
	c.add_child(v)
	body.add_child(c)
	var avg := float(rec.get("avg", 0.0))
	var sec := 0.9 if count_up else 0.0
	for n: Array in nums:
		var lb: Label = n[0]
		Motion.count(lb, "num", 0.0 if count_up else float(n[1]), float(n[1]), sec, func(x: float) -> void: lb.text = "%.1f점" % x)
	Motion.count(tot, "num", 0.0 if count_up else avg, avg, sec * 1.4, func(x: float) -> void: tot.text = "%.1f" % x)
	if count_up and Motion.moving():
		gr.modulate.a = 0.0
		var t := Motion.tween_for(gr, "stamp")
		t.tween_interval(sec * 1.4)
		t.tween_property(gr, "modulate:a", 1.0, 0.01)
		t.tween_callback(func() -> void: Motion.pop(gr, 1.35))
	return c


## 지난 가게(5편 기록 그대로) + 마지막까지 운영한 가게(종료 시점 통장·처분 예상가, '운영 중').
static func shops(body: VBoxContainer, rec: Dictionary) -> void:
	ShopPast.list_of(body, rec.get("shop_past", []))
	var now: Dictionary = rec.get("shop_now", {})
	if now.is_empty():
		return
	if (rec.get("shop_past", []) as Array).is_empty():
		body.add_child(UiKit.rule())
		body.add_child(UiKit.label(Ending.ui("shop_title"), UiKit.FS_SMALL, UiKit.SUB))
	var txt := Ending.ui("shop_now").replace("{가게}", str(now["name"])).replace("{개업}", Fmt.when(int(now["opened"]))) \
		.replace("{통장}", Fmt.won(int(now["balance"]))).replace("{처분}", Fmt.won(int(now["salvage"])))
	var r := UiKit.row(txt, Ending.ui("shop_open"))
	r.name = "AlbumShopNow"
	body.add_child(r)


## 페이지를 넘기듯 하나씩 들어온다(앨범 넘김). 연출을 끄면 바로 보인다.
static func flip_in(cards: Array) -> void:
	if not Motion.moving():
		return
	for i in cards.size():
		var c: Control = cards[i]
		c.modulate.a = 0.0
		c.pivot_offset = Vector2(0, 0)
		c.rotation = deg_to_rad(-6.0)
		var t := Motion.tween_for(c, "flip")
		t.tween_interval(0.12 * i)
		t.set_parallel(true)
		t.tween_property(c, "modulate:a", 1.0, 0.3)
		t.tween_property(c, "rotation", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
