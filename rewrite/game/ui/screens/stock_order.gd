class_name StockOrder
extends VBoxContainer
## 4편 모스증권의 주문 칸(StocksPage 안): 수량 [-10] [-1] n주 [+1] [+10] → 총액·거래 뒤 현금 → [사기] [팔기].
## 수량을 바꿔도 화면 전체를 다시 만들지 않고 이 칸의 글과 단추만 고친다. 계산은 StockCalc 미리보기 결과만 그린다.
## 누르면 한 번 확인(ConfirmSheet). 주문에는 지금 본 한 주 값을 같이 넣어, 그사이 값이 바뀌었으면 새 총액을 다시 묻는다.

var id := ""
var qty := 1
var _qty_lbl: Label
var _sum: Label
var _buy: Button
var _sell: Button


func _init(stock_id: String, start_qty: int) -> void:
	id = stock_id
	qty = maxi(1, start_qty)
	add_theme_constant_override("separation", 12)
	var row := UiKit.hbox(8)
	for k: Array in [[-10, "-10"], [-1, "-1"], [0, ""], [1, "+1"], [10, "+10"]]:
		if int(k[0]) == 0:
			_qty_lbl = UiKit.label("", UiKit.FS_BODY, UiKit.TEXT, false)
			_qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_qty_lbl.custom_minimum_size.x = 150
			_qty_lbl.name = "QtyLabel"
			row.add_child(_qty_lbl)
			continue
		var b := UiKit.expand(UiKit.button(str(k[1]), "plain", UiKit.BTN_H, UiKit.FS_NUM)) as Button
		b.name = "Qty%s" % ("Plus" if int(k[0]) > 0 else "Minus") + str(absi(int(k[0])))
		var d := int(k[0])
		b.pressed.connect(func() -> void: set_qty(qty + d))
		row.add_child(b)
	add_child(row)
	_sum = UiKit.label("", UiKit.FS_SMALL, UiKit.SUB)
	_sum.name = "OrderSum"
	add_child(_sum)
	var br := UiKit.hbox(12)
	_buy = UiKit.expand(UiKit.button("", "primary", UiKit.BTN_H)) as Button
	_buy.name = "StockBuy"
	_buy.pressed.connect(func() -> void: App.me.act(spec("buy")))
	br.add_child(_buy)
	_sell = UiKit.expand(UiKit.button("", "soft", UiKit.BTN_H)) as Button
	_sell.name = "StockSell"
	_sell.pressed.connect(func() -> void: App.me.act(spec("sell")))
	br.add_child(_sell)
	add_child(br)
	update()


func spec(op: String) -> Dictionary:
	return {"t": "stock", "op": op, "id": id, "qty": qty, "price": Market.price(Game.state, id)}


## 수량 한계: 1 ~ (살 수 있는 최대와 가진 수량 중 큰 값, 적어도 1).
func max_qty() -> int:
	var s := Game.state
	var unit := maxi(1, Market.price(s, id))
	return maxi(1, maxi(s.cash / unit, Market.held(s, id)))


func set_qty(q: int) -> void:
	var nq := clampi(q, 1, max_qty())
	if nq != qty:
		qty = nq
		Motion.pop(_qty_lbl, 1.12)
	elif q != qty:
		Motion.shake(_qty_lbl)   # 끝에 닿으면 짧게 흔든다
	update()


## 글과 단추를 지금 값으로 고친다(값이 바뀐 갱신 때도 부른다).
func update() -> void:
	var s := Game.state
	qty = clampi(qty, 1, max_qty())
	_qty_lbl.text = "%d주" % qty
	var pb := Actions.preview(s, spec("buy"))
	var ps := Actions.preview(s, spec("sell"))
	var after := s.cash - int(pb["total"])
	if after >= 0:
		_sum.text = "총액 %s · 산 뒤 현금 %s" % [Fmt.won(int(pb["total"])), Fmt.won(after)]
		_sum.add_theme_color_override("font_color", UiKit.SUB)
	else:   # 마이너스 현금은 보이지 않고 모자란 돈으로 쓴다(테스트 4편 11)
		_sum.text = "총액 %s · ! 현금 %s 부족" % [Fmt.won(int(pb["total"])), Fmt.won(-after)]
		_sum.add_theme_color_override("font_color", UiKit.WARN)
	_paint(_buy, "사기", pb)
	_paint(_sell, "팔기", ps)


func _paint(b: Button, word: String, p: Dictionary) -> void:
	b.disabled = not bool(p.get("ok", false))
	b.text = word if not b.disabled else "%s · %s" % [word, p.get("short", "")]
	b.set_meta("text", b.text)
