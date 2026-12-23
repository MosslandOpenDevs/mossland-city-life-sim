class_name ShopPage
extends Page
## 5편 새 화면 하나: 내 회사 · 가게 장부(GAME_DESIGN 2026-12-22 '5 내 회사', ROADMAP 5편 '개업과 운영을 같은 장부에서').
## 가게가 없으면 세 후보(장면·시설비·통장 입금·보통날 순익) → [개업 보기 ›] → 확인창(시설비·통장 입금·남을 현금·다음 청구 부족액) → [개업 확정].
## 확정하면 같은 자리에 장면·통장·다음 마감 예상·이체([입금] [인출])·날짜별 장부·[폐업]을 둔다. 직접 근무·확장·방침은 후속.
## 계산은 Shop·ShopCalc 결과만 그린다. 게임 속 가상 가게·가상 돈이다.

static var _seen: Dictionary = {}   ## 인생 시드 -> 지난번에 본 장부 줄 수(새 마감이 생겼으면 열 때 한 번 반응)

var scene: ShopScene = null
var transfer: ShopTransfer = null
var _bal: Label = null
var _cash: Label = null


func _init() -> void:
	super(Shop.ui("title"))
	use_tab("money")
	var tag := UiKit.label(Shop.ui("tag"), UiKit.FS_SMALL, UiKit.SUB)
	tag.name = "ShopTag"
	top_bar.add_child(tag)


func refresh() -> void:
	if Game.state == null:
		return
	rebuild_keep_scroll(_fill)


func _fill() -> void:
	var s := Game.state
	if Shop.has(s):
		_mine(s)
	else:
		_choices(s)
	_juice_new(s)


# ---------- 가게가 없을 때: 세 후보 ----------

func _choices(s: GameState) -> void:
	scene = null
	_bal = null
	_cash = null
	ShopPast.recent(body, s)   # 폐업 뒤 맨 위에 최근 결과
	body.add_child(UiKit.label(Shop.ui("none"), UiKit.FS_BODY))
	body.add_child(UiKit.label(Shop.ui("rule"), UiKit.FS_SMALL, UiKit.SUB))
	for d: Dictionary in Shop.shops():
		var id := str(d["id"])
		var c := UiKit.card(20)
		var v := UiKit.vbox(10)
		var sc := ShopScene.new(id, 200)
		sc.empty = true
		v.add_child(sc)
		var t := UiKit.label("%s · %s" % [d["name"], d["props"]], UiKit.FS_NUM, UiKit.TEXT)
		t.add_theme_font_override("font", UiKit.bold())
		v.add_child(t)
		var n1 := Shop.day_numbers(d, 1)
		var n5 := Shop.day_numbers(d, int(Shop.cfg()["slow_every"]))
		var n5r := Shop.day_numbers(d, int(Shop.cfg()["slow_every"]), true)
		var rate := Shop.salvage_rate_of(d)
		v.add_child(UiKit.row("시설비", "%s\n폐업하면 %s(%d%%)" % [Fmt.won(int(d["fee"])), Fmt.won(Shop.salvage_of(int(d["fee"]), rate)), int(round(rate * 100))]))
		v.add_child(UiKit.row("통장에 넣을 돈", Fmt.won(int(d["deposit"]))))
		v.add_child(UiKit.row("보통날", "매출 %s · 비용 %s\n%s" % [Fmt.won(int(n1["sales"])), Fmt.won(int(n1["cost"])), Fmt.signed_won(int(n1["net"]))]))
		v.add_child(UiKit.row("5일마다 손님 적은 날", "%s\n비 오면(%s) %s" % [Fmt.signed_won(int(n5["net"])), ShopCalc.chance(), Fmt.signed_won(int(n5r["net"]))]))
		var spec := {"t": "shop", "op": "open", "id": id}
		var p := Actions.preview(s, spec)
		if not bool(p["ok"]) and str(p["short"]).ends_with("부족"):
			var need := int(d["fee"]) + int(d["deposit"]) - s.cash
			var wl := UiKit.label("! 합쳐서 %s 모자라" % Fmt.won(need), UiKit.FS_SMALL, UiKit.WARN)
			wl.name = "ShopNeed_" + id
			v.add_child(wl)
		var b := UiKit.button(Shop.ui("open_btn").replace("{가게}", str(d["short"])), "soft", UiKit.BTN_H)
		b.name = "ShopOpen_" + id
		b.disabled = not bool(p["ok"])
		if b.disabled:
			b.text = "%s · %s" % [d["short"], p["short"]]
			b.set_meta("text", b.text)
		b.pressed.connect(func() -> void: App.me.act(spec))
		v.add_child(b)
		c.add_child(v)
		body.add_child(c)
	ShopPast.list(body, s)


# ---------- 가게가 있을 때: 한 장부 ----------

func _mine(s: GameState) -> void:
	var d := Shop.mine(s)
	scene = ShopScene.new(str(d["id"]), 300)
	scene.name = "ShopScene"
	scene.off = Shop.off_now(s)   # 입금으로 부족이 풀렸으면 셔터를 올린다(지난 휴업 기록은 장부에 남음)
	body.add_child(scene)
	var st := UiKit.label(_status(s), UiKit.FS_SMALL, UiKit.WARN if Shop.off_now(s) else UiKit.SUB)
	st.name = "ShopStatus"
	body.add_child(st)
	var br := UiKit.row("가게 통장", Fmt.won(Shop.balance(s)))
	br.name = "ShopBalance"
	_bal = br.get_child(1) as Label
	_bal.add_theme_font_size_override("font_size", UiKit.FS_TITLE)
	_bal.add_theme_font_override("font", UiKit.bold())
	body.add_child(br)
	_next(s)
	body.add_child(UiKit.row("누계 영업 손익", Fmt.signed_won(Shop.total_net(s))))
	body.add_child(UiKit.row("폐업하면 받는 돈", "%s\n통장 + 시설 처분가 %s" % [Fmt.won(Shop.value(s)), Fmt.won(Shop.salvage(s))]))
	body.add_child(UiKit.rule())
	var cr := UiKit.row("개인 현금", Fmt.won(s.cash))
	cr.name = "ShopCash"
	_cash = cr.get_child(1) as Label
	body.add_child(cr)
	var keep := int(Shop.cfg()["money_step_big"])
	if transfer != null and is_instance_valid(transfer):
		keep = transfer.amount   # 다시 그려도 고른 금액은 그대로
	transfer = ShopTransfer.new(keep)
	body.add_child(transfer)
	body.add_child(UiKit.label("이체는 매출이 아니야. 가게 통장이 비면 그날은 쉬고, 생활비는 그대로 둬.", UiKit.FS_SMALL, UiKit.SUB))
	body.add_child(UiKit.rule())
	_ledger(s)
	body.add_child(UiKit.rule())
	var shut := UiKit.button("폐업 · 받을 돈 %s ›" % Fmt.won(Shop.value(s)), "plain", UiKit.BTN_H)
	shut.name = "ShopShut"
	shut.pressed.connect(func() -> void: App.me.act({"t": "shop", "op": "shut"}))
	body.add_child(shut)
	ShopPast.list(body, s)   # 재개업 뒤에도 장부 아래에서 지난 가게를 읽는다


func _status(s: GameState) -> String:
	if Shop.reopening(s):
		return Shop.ui("status_reopen")
	if bool(s.shop.get("off", false)):
		return Shop.ui("status_off")
	if not Shop.started(s):
		return Shop.ui("status_wait").replace("{때}", Fmt.when(int(s.shop["start"])))
	return "%s · %s" % [Shop.ui("status_open"), Shop.ui("rule")]


func _next(s: GameState) -> void:
	var nx := Shop.next_info(s)
	var box := UiKit.vbox(4)
	box.name = "ShopNext"
	box.add_child(UiKit.label(Shop.ui("next").replace("{때}", Fmt.when(int(nx["at"]))).replace("{날}", str(int(nx["day"]))), UiKit.FS_SMALL, UiKit.TEXT))
	if int(nx["short"]) > 0:
		var w := UiKit.label(Shop.short_text(nx), UiKit.FS_SMALL, UiKit.WARN)
		w.name = "ShopShort"
		box.add_child(w)
	else:
		var est := Shop.ui("next_est").replace("{손익}", Fmt.signed_won(int(nx["net"])))
		if bool(nx["slow"]):
			est += " · " + (Shop.ui("rain_day") if bool(nx["rain"]) else Shop.ui("next_slow"))
			if not bool(nx["known"]):   # 그날 06시 전에는 비 오는 경우 예상과 확률을 같이
				est += "\n" + Shop.ui("next_rain").replace("{확률}", ShopCalc.chance()).replace("{손익}", Fmt.signed_won(int(nx["net_rain"])))
		if bool(nx["then_slow"]):   # 그다음 날이 손님 적은 날이면 두 예상과 확률(비는 그날 06시에 공개)
			est += "\n" + Shop.ui("then_slow").replace("{날}", str(int(nx["then_day"]))).replace("{손익}", Fmt.signed_won(int(nx["then_net"]))) \
				+ " · " + Shop.ui("next_rain").replace("{확률}", ShopCalc.chance()).replace("{손익}", Fmt.signed_won(int(nx["then_rain"])))
		var el := UiKit.label(est, UiKit.FS_SMALL, UiKit.SUB)
		el.name = "ShopEst"
		box.add_child(el)
	body.add_child(box)


## 날짜별 장부: 최근 줄부터. 마감은 '6일 영업 · 매출 40만 · 비용 36만'과 손익, 휴업·이체·개업은 한 줄.
func _ledger(s: GameState) -> void:
	body.add_child(UiKit.row("장부", Shop.ui("ledger_col"), UiKit.SUB))   # 오른쪽 금액은 가게 통장 기준
	var box := UiKit.vbox(10)
	box.name = "ShopLedger"
	var n := 0
	var id := str(s.shop["id"])
	var opened := int(s.shop["opened"])
	for i in range(s.shop_log.size() - 1, -1, -1):
		var e: Dictionary = s.shop_log[i]
		if str(e["shop"]) != id or int(e["t"]) < opened:
			continue
		box.add_child(_line(e))
		n += 1
		if n >= 14:
			break
	if n == 0:
		box.add_child(UiKit.label(Shop.ui("empty_log"), UiKit.FS_BODY, UiKit.SUB))
	body.add_child(box)


func _line(e: Dictionary) -> Control:
	var when := Fmt.when(int(e["t"]))
	match str(e["kind"]):
		"close":
			var tag := " · 비 오는 날" if e.get("rain", false) else (" · 손님 적은 날" if e.get("slow", false) else "")
			return UiKit.row("%d일 영업%s\n매출 %s · 비용 %s" % [int(e["day"]), tag, Fmt.won(int(e["sales"])), Fmt.won(int(e["cost"]))],
				Fmt.signed_won(int(e["net"])), UiKit.MONEY if int(e["net"]) > 0 else UiKit.TEXT)
		"off":
			return UiKit.row("%d일 휴업\n%s" % [int(e["day"]), Shop.ui("holiday_log").replace("{부족}", Fmt.won(int(e["short"])))], "! 0원", UiKit.WARN)
		"in":
			return UiKit.row("%s\n%s" % [when, Shop.ui("in_line")], "+" + Fmt.won(int(e["amount"])))
		"out":
			return UiKit.row("%s\n%s" % [when, Shop.ui("out_line")], "-" + Fmt.won(int(e["amount"])))
		"open":
			return UiKit.row("%s\n%s" % [when, Shop.ui("open_line").replace("{시설}", Fmt.won(int(e.get("fee", 0))))], "+" + Fmt.won(int(e["amount"])))
	return UiKit.row(when, "")


# ---------- 반응 ----------

## 지난번에 본 뒤 생긴 마감이 있으면 열 때 한 번: 번 돈은 금색으로 튀고, 손해는 흔들리고, 휴업은 셔터가 내려온다.
func _juice_new(s: GameState) -> void:
	var n0 := int(_seen.get(s.seed, s.shop_log.size()))
	_seen[s.seed] = s.shop_log.size()
	if scene == null or n0 >= s.shop_log.size():
		return
	var net := 0
	var closes := 0
	var off := false
	for i in range(n0, s.shop_log.size()):
		var e: Dictionary = s.shop_log[i]
		if str(e["kind"]) == "close":
			net += int(e["net"])
			closes += 1
		elif str(e["kind"]) == "off":
			off = true
	if closes == 0 and not off:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if scene == null or not is_instance_valid(scene):
		return
	if off and Shop.off_now(s):
		scene.set_off(false)
		scene.juice_off()
	elif net < 0:
		scene.juice_loss()
	if closes > 0 and _bal != null and is_instance_valid(_bal):
		Motion.float_text(_bal, Fmt.signed_won(net), UiKit.MONEY if net > 0 else UiKit.TEXT, UiKit.FS_BODY)
		Motion.pop(_bal, 1.1 if net > 0 else 1.0)


## 개업·이체·폐업 뒤(App.run_action이 부른다): 이 화면에 머문 채 반응한다.
func react(r: Dictionary) -> void:
	if r.is_empty():
		return
	_seen[Game.state.seed] = Game.state.shop_log.size()
	if ["in", "out"].has(str(r.get("op", ""))):
		refresh()   # 이체는 확인창 없이 바로라 닫히며 다시 그려지는 일이 없다
	await get_tree().process_frame
	await get_tree().process_frame
	match str(r.get("op", "")):
		"open":
			if scene != null and is_instance_valid(scene):
				scene.juice_open()
		"in", "out":   # 무대 부호는 개인 현금 기준(인출 +, 입금 -). 이체는 번 돈이 아니라 금색을 쓰지 않는다
			if _cash != null and is_instance_valid(_cash):
				Motion.float_text(_cash, ("-" if str(r["op"]) == "in" else "+") + Fmt.won(int(r.get("amount", 0))), UiKit.TEXT, UiKit.FS_BODY)
			if _bal != null and is_instance_valid(_bal):
				Motion.pop(_bal, 1.05)
			var was_short := Shop.has(Game.state) and int(Shop.next_info(Game.state)["cost"]) > Shop.balance(Game.state) - int(r.get("amount", 0))
			if str(r["op"]) == "in" and was_short and Shop.reopening(Game.state) and scene != null and is_instance_valid(scene):
				scene.juice_reopen()   # 입금으로 부족이 풀리면 셔터가 올라간다
		"shut":   # 접은 뒤에는 목록 맨 위(최근 결과)부터 보인다
			scroll.scroll_vertical = 0
