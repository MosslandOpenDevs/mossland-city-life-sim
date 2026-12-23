class_name SettlementPage
extends Page
## 11 30일 정산. 입주 여부, 현재 거처, 번 돈과 쓴 돈, 주거비, 다음 목표. 무주택이어도 게임 오버가 아니다.
## 세 묶음(거처 · 돈 · 다음 목표)을 카드로 나누고, [확인]은 맨 아래에 고정한다.


func _init() -> void:
	super("30일 정산")
	var f := make_foot()
	var ok := UiKit.button("확인", "primary", UiKit.BTN_H)
	ok.name = "SettleOk"
	ok.pressed.connect(func() -> void:
		Game.state.pending_settlement = {}
		Game.touch()
		App.me.pop(self))
	f.add_child(ok)


func refresh() -> void:
	UiKit.clear(body)
	var s := Game.state
	var r := s.pending_settlement
	if r.is_empty():
		return
	body.add_child(UiKit.label("%d번째 30일 정산" % int(r["number"]), UiKit.FS_TITLE, UiKit.TEXT))
	body.add_child(UiKit.label(Fmt.when(int(r["at"])), UiKit.FS_SMALL, UiKit.SUB))
	var home := _card("거처")
	home.add_child(UiKit.row("입주", "했어" if r["moved_in"] else "아직"))
	home.add_child(UiKit.row("지금 거처", str(r["residence"])))
	var money := _card("이번 30일 돈")
	money.add_child(UiKit.row("번 돈", Fmt.signed_won(int(r["earned"])) if int(r["earned"]) > 0 else Fmt.won(0), UiKit.TEXT))
	if int(r.get("bonus", 0)) > 0:
		money.add_child(UiKit.row("그중 단골 수당 (%d회)" % int(r.get("bonus_n", 0)), Fmt.won(int(r["bonus"])), UiKit.TEXT))
	money.add_child(UiKit.row("쓴 돈 (생활비)", Fmt.won(int(r["spent"]))))
	if int(r["deposit"]) > 0:
		money.add_child(UiKit.row("목돈 (보증금·집·차)", Fmt.won(int(r["deposit"]))))
	_shop_moves(money, r)
	money.add_child(UiKit.row("이번 주거비", Fmt.won(int(r["rent"]))))
	if int(r.get("interest", 0)) > 0:
		money.add_child(UiKit.row("대출 이자", Fmt.won(int(r["interest"]))))
	if int(r.get("upkeep", 0)) > 0:
		money.add_child(UiKit.row("차 유지비", Fmt.won(int(r["upkeep"]))))
	if int(r["unpaid"]) > 0:
		money.add_child(UiKit.row("못 낸 돈", Fmt.won(int(r["unpaid"])), UiKit.WARN))
		money.add_child(UiKit.label("다음 수입에서 먼저 갚는다.", UiKit.FS_SMALL, UiKit.SUB))
		if r.has("stock_value"):   # 4편: 주식이 있으면 한 줄만 알린다(자동 매도 없음)
			var sn := UiKit.label(Market.ui("settle_unpaid"), UiKit.FS_SMALL, UiKit.SUB)
			sn.name = "SettleStockHint"
			money.add_child(sn)
	money.add_child(HSeparator.new())
	# 현금과 반환 예정 보증금을 나란히 보이고 합계를 더한다(2026-12-21 확정).
	var refund := int(r.get("refund", 0))
	var left := UiKit.row("사용 가능 현금", Fmt.won(int(r["cash"])))
	var big := left.get_child(1) as Label
	big.add_theme_font_size_override("font_size", UiKit.FS_REWARD)   # 보상 크기(디자이너 3-1)
	big.add_theme_font_override("font", UiKit.bold())
	big.add_theme_color_override("font_color", UiKit.MONEY)
	big.autowrap_mode = TextServer.AUTOWRAP_OFF
	var cap := left.get_child(0) as Label   # 큰 숫자가 넓으면 왼쪽 이름 칸이 줄을 바꿔 자리를 내준다
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money.add_child(left)
	var hv := int(r.get("w_home", refund))
	money.add_child(UiKit.row("반환 예정 보증금" if hv == refund else "집 정리 값 (빚 뺀)", Fmt.won(hv) if hv >= 0 else "-" + Fmt.won(-hv)))
	if refund > 0 or int(r["unpaid"]) > 0:
		money.add_child(UiKit.label("미납·미정산 월세를 뺀 금액이야. 이미 낸 월세는 다시 빼지 않아.", UiKit.FS_SMALL, UiKit.SUB))
	if int(r.get("w_car", 0)) > 0:
		money.add_child(UiKit.row("차 처분가", Fmt.won(int(r["w_car"]))))
	if r.has("stock_value"):   # 4편: 정산 시각 값의 보유 평가액과 평가손익(팔기 전엔 현금이 아니다)
		var pl := int(r.get("stock_pl", 0))
		var sr := UiKit.row(Market.ui("settle_row"), Fmt.won(int(r["stock_value"])))
		sr.name = "SettleStock"
		money.add_child(sr)
		money.add_child(UiKit.row(Market.ui("settle_pl"), "%s %s" % [Market.arrow(pl), Fmt.signed_won(pl)]))
	if int(r.get("w_shop", 0)) > 0:   # 5편: 가게 통장 + 시설 처분가(폐업하면 받는 돈)
		money.add_child(UiKit.row("가게\n통장 %s + 처분가 %s" % [Fmt.won_short(int(r.get("shop_balance", 0))), Fmt.won_short(int(r["w_shop"]) - int(r.get("shop_balance", 0)))], Fmt.won(int(r["w_shop"]))))
	if r.has("net_worth"):   # 합계 대신 정산 당시 순자산(돈 탭과 같은 시각·같은 식, 2026-12-22 결정)
		var nw := UiKit.row("정산 당시 순자산", Fmt.won(int(r["net_worth"])), UiKit.TEXT)
		nw.name = "SettleWorth"
		(nw.get_child(1) as Label).add_theme_font_override("font", UiKit.bold())
		money.add_child(nw)
	else:   # 결정 전에 저장된 정산 보고는 그때 식(현금 + 보증금) 그대로
		money.add_child(UiKit.row("합계", Fmt.won(int(r["cash"]) + refund), UiKit.TEXT))
	if r.has("shop_net"):   # 5편: 이번 30일 가게 마감 손익(06시 마감분만, 이체는 빼고)
		var shop := _card(Shop.ui("settle_title"))
		shop.name = "SettleShop"
		var net := int(r["shop_net"])
		shop.add_child(UiKit.row("영업 손익", Fmt.signed_won(net), UiKit.MONEY if net > 0 else UiKit.TEXT))
		shop.add_child(UiKit.row("영업한 날", "%d일%s" % [int(r["shop_days"]), " · ! 휴업 %d일" % int(r["shop_off"]) if int(r["shop_off"]) > 0 else ""], UiKit.WARN if int(r["shop_off"]) > 0 else UiKit.TEXT))
		if bool(r.get("shop_open", false)):
			shop.add_child(UiKit.row("가게 통장", Fmt.won(int(r["shop_balance"]))))
			if not r.has("w_shop"):
				shop.add_child(UiKit.row("폐업하면 받는 돈", Fmt.won(int(r["shop_value"]))))
		shop.add_child(UiKit.label(Shop.ui("settle_unopened"), UiKit.FS_SMALL, UiKit.SUB))
	if not (r.get("month", []) as Array).is_empty():   # 첫 정산: 이번 달 목표 결과(칭호 또는 실적)
		var month := _card("첫 달 기록")
		for ln: String in r["month"]:
			month.add_child(UiKit.label(ln, UiKit.FS_BODY))
	# '집의 이점'·벤치 위로 문구는 뺐다(SCREEN_PLAN 1~3편 테스트 4·27).
	var next := _card("다음 목표")
	next.add_child(UiKit.label(Goal.text(s), UiKit.FS_BODY))
	Motion.fade_in(body, Motion.val("result", "sec"))


## 5편: 개인 현금이 가게로 오간 것. 시설비·처분대금은 목돈, 넣고 돌려받은 돈은 이체(번 돈·쓴 돈·순자산에 다시 더하지 않음).
func _shop_moves(money: VBoxContainer, r: Dictionary) -> void:
	if int(r.get("big_shop_fee", 0)) > 0:
		money.add_child(UiKit.row("목돈 · 가게 시설비", "-" + Fmt.won(int(r["big_shop_fee"]))))
	if int(r.get("big_shop_sale", 0)) > 0:
		money.add_child(UiKit.row("목돈 · 시설 처분대금", "+" + Fmt.won(int(r["big_shop_sale"]))))
	var a := int(r.get("big_shop_in", 0))
	var b := int(r.get("big_shop_out", 0))
	if a > 0 or b > 0:
		var tr := UiKit.row("이체 · 가게 통장", "넣음 %s\n돌려받음 %s" % [Fmt.won(a), Fmt.won(b)])
		tr.name = "SettleShopMove"
		money.add_child(tr)


## 제목이 달린 흰 카드 하나를 본문에 붙이고 그 안쪽 칸을 돌려준다.
func _card(title: String) -> VBoxContainer:
	var c := UiKit.card(22)
	var v := UiKit.vbox(10)
	var t := UiKit.label(title, UiKit.FS_NUM, UiKit.TEXT)   # 칸 제목은 30 굵게 글자색(디자이너 3-2)
	t.add_theme_font_override("font", UiKit.bold())
	v.add_child(t)
	c.add_child(v)
	body.add_child(c)
	return v
