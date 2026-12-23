class_name MoneyPage
extends Page
## [돈] 탭(SCREEN_PLAN 14·16·17·19, 3편 새 화면): 지갑(지금 쓸 돈·다음 정산·순자산) → 집(지금 거처·정리 값·집 고르기·이사)
## → 모스은행(대출 원금·이자·원금 갚기) → 모스증권(4편: 평가액·평가손익, 종목 보기 ›) → 차(뭐닝 사기·팔기) → 최근 입출금. 계산은 Bank·Goal 결과만 그린다.
## 조회는 무료이고 시간이 멈춘다. 거래는 모두 한 번 확인한다. 게임 속 가상 돈이다.


func _init() -> void:
	super("돈")
	use_tab("money")


func refresh() -> void:
	rebuild_keep_scroll(_fill)


func _fill() -> void:
	var s := Game.state
	_wallet(s)
	body.add_child(UiKit.rule())
	_home(s)
	body.add_child(UiKit.rule())
	_bank(s)
	body.add_child(UiKit.rule())
	_stocks(s)
	body.add_child(UiKit.rule())
	_shop(s)
	body.add_child(UiKit.rule())
	_car(s)
	body.add_child(UiKit.rule())
	_log(s)


func _head(t: String) -> void:
	body.add_child(UiKit.label(t, UiKit.FS_SMALL, UiKit.SUB))


func _wallet(s: GameState) -> void:
	_head("지갑")
	body.add_child(UiKit.row("지금 쓸 돈", Fmt.won(s.cash), UiKit.TEXT))
	var d := Bank.next_due(s)
	var parts := PackedStringArray()
	for k: Array in [["rent", "월세"], ["interest", "대출 이자"], ["upkeep", "차 유지비"], ["unpaid", "미납"]]:
		if int(d[k[0]]) > 0:
			parts.append("%s %s" % [k[1], Fmt.won(int(d[k[0]]))])
	var what := parts[0] if parts.size() == 1 else "예상 %s" % Fmt.won(int(d["total"]))   # 청구가 하나면 한 줄로 합친다(1~3편 테스트 38)
	body.add_child(UiKit.row("다음 정산", "%s · %s" % [Fmt.when(s.next_settle), what]))
	if parts.size() > 1:
		body.add_child(UiKit.label(" · ".join(parts), UiKit.FS_SMALL, UiKit.SUB))
	var nw := UiKit.row("순자산", Fmt.won(Bank.net_worth(s)))
	nw.name = "NetWorth"
	body.add_child(nw)
	if s.unpaid > 0:
		body.add_child(UiKit.row("못 낸 돈", Fmt.won(s.unpaid), UiKit.WARN))


func _home(s: GameState) -> void:
	_head("집")
	body.add_child(UiKit.row("지금 거처", Life.home_name(s)))
	if s.contract.is_empty():
		body.add_child(UiKit.label(Goal.text(s), UiKit.FS_BODY))
	else:
		var type := str(s.contract.get("type", ""))
		var rel := Bank.release(s)
		body.add_child(UiKit.row("계약", Life.type_name(type)))
		body.add_child(UiKit.row("집값" if type == "sale" else "맡긴 돈", Fmt.won(int(rel["asset"]))))
		body.add_child(UiKit.row("지금 정리하면", Fmt.won(int(rel["value"]))))
	var hb := UiKit.button("집 고르기 · 이사 ›" if not s.contract.is_empty() else "살 집 고르기 · 계약 ›", "soft", UiKit.BTN_H)
	hb.name = "MoneyHouses"
	hb.pressed.connect(func() -> void: App.me.open("houses"))
	body.add_child(hb)


func _bank(s: GameState) -> void:
	_head(str(Bank.cfg()["name"]))
	if not Bank.has_loan(s):
		body.add_child(UiKit.label("대출 없음 · 매매 집은 집값의 %d%%까지 빌릴 수 있어." % int(round(float(Bank.cfg()["ltv"]) * 100)), UiKit.FS_SMALL, UiKit.SUB))
		return
	var prin := int(s.loan["principal"])
	body.add_child(UiKit.row("대출 원금", Fmt.won(prin)))
	body.add_child(UiKit.row("30일 이자", Fmt.won(Bank.interest_30d(prin))))
	body.add_child(UiKit.row("이번 기간 쌓인 이자", Fmt.won(int(round(Bank.interest_at(s, s.clock))))))
	var row := UiKit.hbox(12)
	for k: Array in [[false, "%s 갚기" % Fmt.won(mini(prin, int(Bank.cfg()["repay_step"]))), "RepayPart"], [true, "다 갚기", "RepayAll"]]:
		var spec := {"t": "bank", "op": "repay", "all": k[0]}
		var pv := Actions.preview(s, spec)
		var b := UiKit.expand(UiKit.button(str(k[1]), "soft", UiKit.BTN_H)) as Button
		b.name = str(k[2])
		b.disabled = not bool(pv.get("ok", false))
		if b.disabled and str(pv.get("short", "")) != "":
			b.text += "\n" + str(pv["short"])   # 흐린 칸에는 이유 한 줄(1~3편 테스트 19)
			UiKit.wrap(b)
		b.pressed.connect(func() -> void: App.me.act(spec))
		row.add_child(b)
	body.add_child(row)


## 4편 모스증권 입구: 보유 평가액과 평가손익 한 줄, [종목 보기 ›]로 증권 화면(StocksPage).
func _stocks(s: GameState) -> void:
	_head(Market.ui("title"))
	body.add_child(UiKit.label(Market.ui("tag"), UiKit.FS_SMALL, UiKit.SUB))
	if s.stocks.is_empty():
		body.add_child(UiKit.label(Market.ui("no_hold"), UiKit.FS_SMALL, UiKit.SUB))
	else:
		var pl := Market.value(s) - Market.total_cost(s)
		body.add_child(UiKit.row("주식 평가액", "%s\n평가손익 %s %s" % [Fmt.won(Market.value(s)), Market.arrow(pl), Fmt.signed_won(pl)]))
	var b := UiKit.button(Market.ui("money_entry"), "soft", UiKit.BTN_H)
	b.name = "Stocks"
	b.pressed.connect(func() -> void: App.me.open("stocks"))
	body.add_child(b)


## 5편 내 회사 입구: 가게 통장·폐업하면 받을 돈 한 줄, [내 회사 · 가게 장부 ›]로 가게 화면(ShopPage).
func _shop(s: GameState) -> void:
	_head(Shop.ui("title"))
	if Shop.has(s):
		var d := Shop.mine(s)
		var off := Shop.off_now(s)
		var st := Shop.ui("status_off") if off else (Shop.ui("status_reopen") if Shop.reopening(s) else "누계 영업 손익 " + Fmt.signed_won(Shop.total_net(s)))
		body.add_child(UiKit.row(str(d["short"]), "통장 %s\n%s" % [Fmt.won(Shop.balance(s)), st], UiKit.WARN if off else UiKit.TEXT))
	else:
		body.add_child(UiKit.label(Shop.ui("none"), UiKit.FS_SMALL, UiKit.SUB))
	if ShopPast.money_line(s) != "":   # 지난 가게 요약 한 줄
		body.add_child(UiKit.label(ShopPast.money_line(s), UiKit.FS_SMALL, UiKit.SUB))
	var b := UiKit.button(Shop.ui("money_entry"), "soft", UiKit.BTN_H)
	b.name = "Shop"
	b.pressed.connect(func() -> void: App.me.open("shop"))
	body.add_child(b)


func _car(s: GameState) -> void:
	_head("차")
	if Bank.has_car(s):
		var c := Bank.car_data(str(s.car["id"]))
		body.add_child(UiKit.row("내 차", "%s · %s" % [c["name"], c["desc"]]))
		body.add_child(UiKit.row("유지비", "30일마다 %s" % Fmt.won(int(c["upkeep"]))))
		if s.home == "bench":
			body.add_child(UiKit.label("벤치 생활 중에는 차를 몰지 않아.", UiKit.FS_SMALL, UiKit.SUB))
		var sb := UiKit.button("%s 받고 팔기" % Fmt.won(Bank.car_sale_value(s)), "soft", UiKit.BTN_H)
		sb.name = "CarSell"
		sb.pressed.connect(func() -> void: App.me.act({"t": "car", "op": "sell"}))
		body.add_child(sb)
		return
	for c: Dictionary in Bank.cars():
		body.add_child(UiKit.row(str(c["name"]), "%s · 30일 유지비 %s" % [Fmt.won(int(c["price"])), Fmt.won(int(c["upkeep"]))]))
		body.add_child(UiKit.label("%s · 이동 시간 2/3" % c["desc"], UiKit.FS_SMALL, UiKit.SUB))
		var spec := {"t": "car", "op": "buy", "id": c["id"]}
		var p := Actions.preview(s, spec)
		var b := UiKit.button("%s 사기" % c["name"] if p["ok"] else "%s 사기 · %s" % [c["name"], p["short"]], "soft", UiKit.BTN_H)
		b.name = "CarBuy"
		b.disabled = not bool(p["ok"])
		b.pressed.connect(func() -> void: App.me.act(spec))
		body.add_child(b)


func _log(s: GameState) -> void:
	_head("최근 입출금")
	var n := 0
	for i in range(s.ledger.size() - 1, -1, -1):
		var e: Dictionary = s.ledger[i]
		body.add_child(UiKit.row("%s %s" % [Fmt.when(int(e["t"])), e["text"]], Fmt.signed_won(int(e["amount"])), UiKit.ACCENT if int(e["amount"]) > 0 else UiKit.TEXT))
		n += 1
		if n >= 30:
			break
	if n == 0:
		body.add_child(UiKit.label("아직 없어.", UiKit.FS_BODY, UiKit.SUB))
