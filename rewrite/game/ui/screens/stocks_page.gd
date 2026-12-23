class_name StocksPage
extends Page
## 4편 새 화면 하나: 모스증권(SCREEN_PLAN 18 · GAME_DESIGN 4 투자). 주문과 보유 내역을 한 화면에 둔다.
## 위(고정): 종목 세 칸 · '가상 투자 학습용 · 손실 가능 · 투자 조언 아님' · '게임 12일 18시 기준 · 다음 13일 06시'.
## 본문: 고른 종목의 지금 값·전일 대비·최근 14회 그래프·뉴스(그 갱신 등락) → 내 보유 → 주문(StockOrder) → 보유 내역 → 최근 거래.
## 값은 게임 시간(06·18시)으로만 바뀌므로 화면이 열려 있는 동안에는 바뀌지 않는다. 카운트다운·번쩍임·시세 알림·거래 보상 없음.
## 계산은 Market·StockCalc 결과만 그린다. 게임 속 가상 회사와 가상 돈이다. 오름·내림 색은 이 화면의 숫자와 선에만 쓴다.

static var last_pick := "naenom"   ## 다시 열어도 고른 종목을 지킨다

var pick := ""
var chips: Dictionary = {}
var order: StockOrder = null
var chart: PriceChart = null
var _price: Label
var _basis: Label


func _init() -> void:
	super(Market.ui("title"))
	use_tab("money")
	pick = last_pick if not Market.stock(last_pick).is_empty() else str(Market.stocks()[0]["id"])
	var h := UiKit.hbox(8)
	for st: Dictionary in Market.stocks():
		var b := UiKit.expand(UiKit.button(str(st["name"]), "plain", UiKit.BTN_H, UiKit.FS_SMALL)) as Button
		b.name = "Pick_" + str(st["id"])
		var key := str(st["id"])
		b.pressed.connect(func() -> void: choose(key))
		chips[key] = b
		h.add_child(b)
	top_bar.add_child(h)
	var tag := UiKit.label(Market.ui("tag"), UiKit.FS_SMALL, UiKit.SUB)
	tag.name = "StockTag"
	top_bar.add_child(tag)
	_basis = UiKit.label("", UiKit.FS_SMALL, UiKit.SUB)
	_basis.name = "StockBasis"
	top_bar.add_child(_basis)


func choose(id: String) -> void:
	if id == pick:
		return
	pick = id
	last_pick = id
	refresh()


func refresh() -> void:
	var s := Game.state
	if s == null:
		return
	Helper.note(s, "H23")
	for k: String in chips:
		var on := k == pick
		var st := UiKit.box(UiKit.RAISED if on else UiKit.CARD, UiKit.TEXT if on else UiKit.BORDER, UiKit.BW + (1 if on else 0))
		var b: Button = chips[k]
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.text = ("› " if on else "") + str(Market.stock(k)["name"])
	_basis.text = Market.basis_text(s)
	rebuild_keep_scroll(_fill)


func _fill() -> void:
	var s := Game.state
	var st := Market.stock(pick)
	var unit := Market.price(s, pick)
	var ch := Market.change(s, pick)
	body.add_child(UiKit.label("%s · %s · %s" % [st["name"], st["sector"], st["where"]], UiKit.FS_SMALL, UiKit.SUB))
	var pr := UiKit.hbox(12)
	_price = UiKit.label(Fmt.won(unit), UiKit.FS_BIG, UiKit.TEXT, false)
	_price.name = "StockPrice"
	_price.add_theme_font_override("font", UiKit.bold())
	pr.add_child(_price)
	var cl := UiKit.label("%s %s %s" % [Market.change_label(s), Market.arrow(ch), Market.pct_text(ch)], UiKit.FS_SMALL, _dir_color(signf(ch)), false)
	cl.name = "StockChange"
	cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cl.size_flags_vertical = Control.SIZE_FILL
	pr.add_child(cl)
	body.add_child(pr)
	chart = PriceChart.new()
	chart.name = "PriceChart"
	chart.avg_cost = float(Market.cost(s, pick)) / Market.held(s, pick) if Market.held(s, pick) > 0 else 0.0
	chart.min_span = float(Market.cfg()["chart_min_span"])
	chart.set_values(Market.history(s, pick), false)
	body.add_child(chart)
	body.add_child(UiKit.label(Market.ui("chart_cap_avg" if chart.avg_cost > 0.0 else "chart_cap").replace("{n}", str(int(Market.cfg()["chart_ticks"]))), UiKit.FS_SMALL, UiKit.SUB))
	_news(s)
	body.add_child(UiKit.rule())
	_mine(s)
	var keep := 1
	if order != null and is_instance_valid(order) and order.id == pick:
		keep = order.qty   # 다시 그려도 고른 수량은 그대로
	order = StockOrder.new(pick, keep)
	body.add_child(order)
	body.add_child(UiKit.rule())
	_holdings(s)
	body.add_child(UiKit.rule())
	_trades(s)
	body.add_child(UiKit.label(Market.ui("advice"), UiKit.FS_SMALL, UiKit.SUB))


func _dir_color(d: float) -> Color:
	return UiKit.tone("rise") if d > 0.0 else (UiKit.tone("fall") if d < 0.0 else UiKit.SUB)


## 이 종목의 가장 최근 뉴스와 그 뉴스가 반영된 갱신의 등락(뉴스가 값을 설명하게, 테스트 4편 3).
func _news(s: GameState) -> void:
	var nw := Market.news(s, pick)
	if nw.is_empty():
		return
	var k := int(nw["tick"])
	var box := UiKit.vbox(4)
	box.name = "StockNews"
	box.add_child(UiKit.label(Market.ui("news").replace("{날}", str(Market.tick_day(k))).replace("{시}", "%02d" % Market.tick_hour(k)).replace("{글}", str(nw["text"])), UiKit.FS_SMALL, UiKit.TEXT))
	var mv := float(nw["move"])
	box.add_child(UiKit.label(Market.ui("news_move").replace("{표}", Market.arrow(mv)).replace("{율}", Market.pct_text(mv)), UiKit.FS_SMALL, _dir_color(mv)))
	body.add_child(box)


## 고른 종목의 내 보유. 없으면 한 줄.
func _mine(s: GameState) -> void:
	var q := Market.held(s, pick)
	if q <= 0:
		body.add_child(UiKit.row("내 보유", "0주"))
		return
	var pl := Market.pl(s, pick)
	body.add_child(UiKit.row("내 보유", "%d주 · 평균 %s" % [q, Fmt.won(int(round(float(Market.cost(s, pick)) / q)))]))
	var plr := UiKit.row("평가손익", "%s %s" % [Market.arrow(pl), Fmt.signed_won(pl)], _dir_color(pl))
	plr.name = "MinePL"
	body.add_child(plr)
	body.add_child(UiKit.label(Market.ui("pl_note"), UiKit.FS_SMALL, UiKit.SUB))


## 보유 내역 전체(종목마다 수량 · 평가액 · 평가손익)와 합계. 숫자마다 이름을 붙인다(테스트 4편 5).
func _holdings(s: GameState) -> void:
	body.add_child(UiKit.label("보유 내역", UiKit.FS_SMALL, UiKit.SUB))
	if s.stocks.is_empty():
		body.add_child(UiKit.label(Market.ui("no_hold"), UiKit.FS_BODY, UiKit.SUB))
		return
	var box := UiKit.vbox(8)
	box.name = "Holdings"
	for st: Dictionary in Market.stocks():
		var id := str(st["id"])
		var q := Market.held(s, id)
		if q <= 0:
			continue
		box.add_child(_hold_row("%s %d주" % [st["name"], q], q * Market.price(s, id), Market.pl(s, id)))
	box.add_child(_hold_row("합계", Market.value(s), Market.value(s) - Market.total_cost(s)))
	body.add_child(box)


func _hold_row(title: String, val: int, pl: int) -> Control:
	return UiKit.row(title, "평가 %s\n손익 %s %s" % [Fmt.won(val), Market.arrow(pl), Fmt.signed_won(pl)], _dir_color(pl))


func _trades(s: GameState) -> void:
	body.add_child(UiKit.label("최근 거래", UiKit.FS_SMALL, UiKit.SUB))
	var n := 0
	for i in range(s.ledger.size() - 1, -1, -1):
		var e: Dictionary = s.ledger[i]
		if str(e["kind"]) != "stock":
			continue
		body.add_child(UiKit.row("%s\n%s" % [Fmt.when(int(e["t"])), e["text"]], Fmt.signed_won(int(e["amount"]))))
		n += 1
		if n >= 8:
			break
	if n == 0:
		body.add_child(UiKit.label(Market.ui("no_trade"), UiKit.FS_BODY, UiKit.SUB))


## 사고판 뒤(App.run_action이 부른다): 이 화면에 머문 채 보유 내역 위에 수량만 한 번 떠오른다(번쩍임·보상 없음).
func react(r: Dictionary) -> void:
	if r.is_empty():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var row := body.find_child("Holdings", true, false) as Control
	var anchor: Control = row if row != null else _price
	if anchor == null or not is_instance_valid(anchor):
		return
	var q := int(r.get("qty", 0))
	Motion.float_text(anchor, ("+%d주" if str(r.get("op", "")) == "buy" else "-%d주") % q, UiKit.TEXT, UiKit.FS_BODY)
