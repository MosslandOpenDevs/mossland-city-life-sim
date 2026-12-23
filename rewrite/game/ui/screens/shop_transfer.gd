class_name ShopTransfer
extends VBoxContainer
## 5편 가게 장부 안의 이체 칸: 금액 [-10만] [-1만] N원 [+1만] [+10만] → [입금] [인출] → 입금 뒤 남을 현금·다음 정산 부족 한 줄.
## 이체는 출금 쪽 잔액 안에서 확인 없이 바로 처리한다(GAME_DESIGN 5). 금액을 바꿔도 이 칸 글과 단추만 고친다.
## 계산은 ShopCalc 미리보기 결과만 그린다. 게임 속 가상 돈이다.

var amount := 0
var _amt_lbl: Label
var _in: Button
var _out: Button
var _after: Label


func _init(start: int) -> void:
	add_theme_constant_override("separation", 12)
	var c := Shop.cfg()
	var small := int(c["money_step"])
	var big := int(c["money_step_big"])
	amount = maxi(small, start)
	var row := UiKit.hbox(8)
	for k: Array in [[-big, "-10만"], [-small, "-1만"], [0, ""], [small, "+1만"], [big, "+10만"]]:
		if int(k[0]) == 0:
			_amt_lbl = UiKit.label("", UiKit.FS_NUM, UiKit.TEXT, false)
			_amt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_amt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_amt_lbl.custom_minimum_size.x = 150
			_amt_lbl.name = "AmountLabel"
			row.add_child(_amt_lbl)
			continue
		var b := UiKit.expand(UiKit.button(str(k[1]), "plain", UiKit.BTN_H, UiKit.FS_SMALL)) as Button
		b.name = "Amt%s%d" % ["Plus" if int(k[0]) > 0 else "Minus", absi(int(k[0])) / 10000]
		var dd := int(k[0])
		b.pressed.connect(func() -> void: set_amount(amount + dd))
		row.add_child(b)
	add_child(row)
	var br := UiKit.hbox(12)
	_in = UiKit.expand(UiKit.button("", "soft", UiKit.BTN_H)) as Button
	_in.name = "ShopIn"
	_in.pressed.connect(func() -> void: App.me.act(spec("in")))
	br.add_child(_in)
	_out = UiKit.expand(UiKit.button("", "soft", UiKit.BTN_H)) as Button
	_out.name = "ShopOut"
	_out.pressed.connect(func() -> void: App.me.act(spec("out")))
	br.add_child(_out)
	add_child(br)
	_after = UiKit.label("", UiKit.FS_SMALL, UiKit.SUB)
	_after.name = "ShopAfter"
	add_child(_after)
	update()


func spec(op: String) -> Dictionary:
	return {"t": "shop", "op": op, "amount": amount}


## 금액 한계: 1만 ~ 개인 현금과 가게 통장 중 큰 값(적어도 1만).
func max_amount() -> int:
	var s := Game.state
	return maxi(int(Shop.cfg()["money_step"]), maxi(s.cash, Shop.balance(s)))


func set_amount(v: int) -> void:
	var nv := clampi(v, int(Shop.cfg()["money_step"]), max_amount())
	if nv != amount:
		amount = nv
		Motion.pop(_amt_lbl, 1.1)
	elif v != amount:
		Motion.shake(_amt_lbl)
	update()


func update() -> void:
	var s := Game.state
	amount = clampi(amount, int(Shop.cfg()["money_step"]), max_amount())
	_amt_lbl.text = Fmt.won(amount)
	var pin := Actions.preview(s, spec("in"))
	_paint(_in, "입금", pin)
	_paint(_out, "인출", Actions.preview(s, spec("out")))
	if not pin.has("after_cash"):   # 현금이 모자라 입금할 수 없으면 한 줄을 비운다
		_after.text = ""
		_after.visible = false
		return
	_after.visible = true
	var t := Shop.ui("move_after").replace("{현금}", Fmt.won(int(pin["after_cash"])))
	var short := int(pin.get("settle_short", 0))
	if short > 0:   # 경고색은 '!'와 함께만
		t = "! %s\n%s" % [t, Shop.ui("move_short").replace("{때}", Fmt.when(s.next_settle)).replace("{부족}", Fmt.won(short))]
	_after.text = t
	_after.add_theme_color_override("font_color", UiKit.WARN if short > 0 else UiKit.SUB)


func _paint(b: Button, word: String, p: Dictionary) -> void:
	b.disabled = not bool(p.get("ok", false))
	b.text = word if not b.disabled else "%s · %s" % [word, p.get("short", "")]
	b.set_meta("text", b.text)
