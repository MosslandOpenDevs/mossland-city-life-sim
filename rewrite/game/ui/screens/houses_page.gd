class_name HousesPage
extends Page
## 06 목표 주택 목록. [월세] [전세] [매매] · [지역] · [비용순]. 누르면 집 상세(HouseDetailPage).

var type := "monthly"
var zone := ""          ## "" = 전체
var by_cost := true
var chips: Dictionary = {}
var zone_btn: Button


func _init() -> void:
	super("주택 목록")
	var h := UiKit.hbox()
	for k: Array in [["monthly", "월세"], ["jeonse", "전세"], ["sale", "매매"]]:
		var b := UiKit.expand(UiKit.button(k[1], "plain", UiKit.BTN_H, UiKit.FS_SMALL)) as Button
		var key: String = k[0]
		b.pressed.connect(func() -> void:
			type = key
			refresh())
		chips[key] = b
		h.add_child(b)
	zone_btn = UiKit.expand(UiKit.button("", "plain", UiKit.BTN_H, UiKit.FS_SMALL)) as Button
	zone_btn.size_flags_stretch_ratio = 1.6
	zone_btn.autowrap_mode = TextServer.AUTOWRAP_OFF
	zone_btn.pressed.connect(_next_zone)
	h.add_child(zone_btn)
	var c := UiKit.expand(UiKit.button("비용순", "plain", UiKit.BTN_H, UiKit.FS_SMALL)) as Button
	c.autowrap_mode = TextServer.AUTOWRAP_OFF
	c.size_flags_stretch_ratio = 1.3
	c.pressed.connect(func() -> void:
		by_cost = not by_cost
		refresh())
	chips["cost"] = c
	h.add_child(c)
	top_bar.add_child(h)


func _next_zone() -> void:
	var ids: Array = [""]
	for d: Dictionary in Db.districts():
		ids.append(d["id"])
	zone = ids[(ids.find(zone) + 1) % ids.size()]
	refresh()


func refresh() -> void:
	for k: String in chips:
		var on: bool = by_cost if k == "cost" else type == k
		var st := UiKit.box(UiKit.ACCENT if on else UiKit.CARD, UiKit.ACCENT if on else UiKit.BORDER, UiKit.BW)
		var b: Button = chips[k]
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, UiKit.ON_ACCENT if on else UiKit.TEXT)
	zone_btn.text = "지역: " + ("전체" if zone == "" else Db.district_name(zone))
	rebuild_keep_scroll(_fill)


func _fill() -> void:
	var s := Game.state
	body.add_child(UiKit.label("지금 가진 돈 %s · %s" % [Fmt.won(s.cash), Goal.text(s)], UiKit.FS_SMALL, UiKit.SUB))
	var rows: Array = []
	for h: Dictionary in Db.houses():
		if h.get(_field()) == null:
			continue
		if zone != "" and h["zone"] != zone:
			continue
		rows.append(h)
	if by_cost:
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a[_field()]) < int(b[_field()]))
	for h: Dictionary in rows:
		body.add_child(_row(s, h))
	if rows.is_empty():
		body.add_child(UiKit.label("이 조건의 집이 없어.", UiKit.FS_BODY, UiKit.SUB))


func _field() -> String:
	return {"monthly": "deposit", "jeonse": "jeonse", "sale": "sale"}[type]


func _row(s: GameState, h: Dictionary) -> Button:
	var price := ""
	match type:
		"monthly":
			price = "보증금 %s · 월세 %s" % [Fmt.won(int(h["deposit"])), Fmt.won(int(h["rent"]))]
		"jeonse":
			price = "전세금 %s" % Fmt.won(int(h["jeonse"]))
		"sale":
			price = "매매 %s" % Fmt.won(int(h["sale"]))
	var mark := " · 거주 중" if str(s.contract.get("house", "")) == str(h["id"]) else ""
	var t := "%s · %s %d등급%s\n%s" % [h["name"], Db.district_name(str(h["zone"])), int(h["grade"]), mark, price]
	var b := UiKit.wrap(UiKit.button(t, "soft" if mark != "" else "plain", 110))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.name = "House_" + str(h["id"])
	var id: String = h["id"]
	b.pressed.connect(func() -> void: App.me.push(HouseDetailPage.new(id, type)))
	return b
