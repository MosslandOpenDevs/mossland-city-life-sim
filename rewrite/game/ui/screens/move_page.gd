class_name MovePage
extends Page
## [지도] 탭(SCREEN_PLAN 06·10·14). 첫 항목 귀가(무주택은 벤치, 거처 안이면 위치만) · 현재 위치 · [주택 목록] · 가까운 곳 · 8개 지구(누르면 펼침). 장소를 누르면 바로 이동,
## 확인창 아래에 "가서 바로 하기" 단추(그 장소 행동, 이동 포함 시간)를 붙인다.

var open_zone := ""


func _init() -> void:
	super("지도")
	use_tab("map")


func refresh() -> void:
	rebuild_keep_scroll(_fill)


func _fill() -> void:
	var s := Game.state
	var here := Db.place(s.location)
	if Life.at_home(s):
		body.add_child(UiKit.label("지금 거처 · %s" % Life.home_name(s), UiKit.FS_BODY, UiKit.SUB))
	else:
		var go := ActivityCalc.move_preview(s, Life.home_place(s))
		var hb := UiKit.wrap(UiKit.button("%s · %s" % [Life.home_name(s), Fmt.dur(int(go.get("travel", 0)))], "soft", UiKit.BTN_H))
		hb.name = "MapHome"
		hb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		hb.pressed.connect(func() -> void: App.me.act({"t": "home"}, self))
		body.add_child(hb)
	body.add_child(UiKit.label("현재 위치 · %s %s" % [Db.district_name(str(here.get("zone", ""))), here.get("name", "")], UiKit.FS_BODY, UiKit.SUB))
	# 06 주택: 첫 계약 전에도 지도 → 주택 목록 → 집 상세에서 계약한다(돈 탭은 첫 계약 뒤에 열린다).
	var hs := UiKit.wrap(UiKit.button("주택 목록", "soft", UiKit.BTN_H))   # 지도 단추 문구(3c32582): 첫 터치로 열리는 목록과 이름을 맞춘다
	hs.name = "MapHouses"
	hs.alignment = HORIZONTAL_ALIGNMENT_LEFT
	hs.pressed.connect(func() -> void: App.me.open("houses"))
	body.add_child(hs)
	body.add_child(UiKit.label("가까운 곳", UiKit.FS_SMALL, UiKit.SUB))
	var near: Array = []
	for p: Dictionary in Db.places():
		if p["id"] == s.location:
			continue
		var m := Travel.minutes(s.location, p["id"], s)
		if m <= 30:
			near.append([m, p])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in near:
		body.add_child(_place_btn(s, e[1]))
	body.add_child(UiKit.label("8개 지구 · 중앙공원", UiKit.FS_SMALL, UiKit.SUB))
	var zones: Array = [{"id": "park", "name": "중앙공원", "use": "공용 출발점"}]
	zones.append_array(Db.districts())
	for z: Dictionary in zones:
		var zid: String = z["id"]
		var mins := Bank.car_minutes(s, Travel.zone_minutes(str(here.get("zone", "")), zid))   # 장소 칸과 같은 셈(차 2/3)
		var zb := UiKit.button("%s · %s   %s %s" % [z["name"], z["use"], "지금 있는 곳" if mins == 0 else Fmt.dur(mins), "▲" if open_zone == zid else "▼"], "soft" if open_zone == zid else "plain", UiKit.BTN_H)
		UiKit.wrap(zb)
		zb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		zb.pressed.connect(func() -> void:
			open_zone = "" if open_zone == zid else zid
			refresh())
		body.add_child(zb)
		if open_zone == zid:
			for p: Dictionary in Db.places():
				if p["zone"] == zid:
					body.add_child(_place_btn(s, p))
			if s.home.begins_with("house:") and Db.place(s.home)["zone"] == zid:
				body.add_child(_place_btn(s, Db.place(s.home)))


func _place_btn(s: GameState, p: Dictionary) -> Button:
	var m := Travel.minutes(s.location, p["id"], s)
	var home_mark := " · 내 거처" if p["id"] == Life.home_place(s) else ""
	# 장소 이름(본문 34)이 먼저, 설명·걸리는 시간(보조 26)이 아래 줄. 둘 다 칸 안 여백 선에서 시작한다(2026-12-21 UI 검토).
	var b := UiKit.button("%s%s" % [p["name"], home_mark], "plain", 104)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.sub_line(b, "%s · %s" % [p.get("desc", ""), Fmt.dur(m) if m > 0 else "여기"])
	var sub := b.get_node("Sub") as Label
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sub.offset_left = (b.get_theme_stylebox("normal") as StyleBoxFlat).content_margin_left
	sub.clip_text = true
	b.name = "Place_" + str(p["id"])
	var pid: String = p["id"]
	b.pressed.connect(func() -> void: _choose(pid))
	return b


## 목적지를 누르면 바로 간다(무료·체력 0, 단순화 A2). 숙소 만료를 넘길 때만 묻는다.
func _choose(pid: String) -> void:
	App.me.act({"t": "move", "to": pid}, self)
