class_name ShopPast
## 5편 내 회사의 '지난 가게'(SCREEN_PLAN 2026-12-22 5편 시험 후 20 보완): 폐업 뒤 목록 맨 위 최근 결과 카드와,
## 같은 화면 아래 개업 건별 요약(최신 폐업부터). 재개업 뒤에도 장부 아래에서 읽는다. 7편 앨범이 같은 기록(s.shop_past)을 읽는다.
## 계산은 Shop.keep_past가 남긴 값만 그린다. 게임 속 가상 가게·가상 돈이다.


## 폐업 직후(가게 없음) 맨 위: 가장 최근에 접은 가게의 받은 돈과 전체 결과.
static func recent(body: VBoxContainer, s: GameState) -> void:
	if s.shop_past.is_empty():
		return
	var e: Dictionary = s.shop_past.back()
	var c := UiKit.card(20)
	c.name = "ShopRecent"
	var v := UiKit.vbox(8)
	var t := UiKit.label("%s · %s" % [Shop.ui("last_title"), e["name"]], UiKit.FS_NUM, UiKit.TEXT)
	t.add_theme_font_override("font", UiKit.bold())
	v.add_child(t)
	v.add_child(UiKit.row("받은 돈 (통장 + 처분가)", Fmt.won(int(e["returned"]) + int(e["salvage"]))))
	v.add_child(UiKit.row("누계 영업 손익", Fmt.signed_won(int(e["net"]))))
	v.add_child(UiKit.row("시설 손실", "-" + Fmt.won(int(e["fee"]) - int(e["salvage"]))))
	var res := int(e["result"])
	v.add_child(UiKit.row(Shop.ui("past_result"), Fmt.signed_won(res), UiKit.MONEY if res > 0 else UiKit.TEXT))
	c.add_child(v)
	body.add_child(c)


## 지난 가게 목록(최신 폐업부터). 기록이 없으면 아무것도 붙이지 않는다.
static func list(body: VBoxContainer, s: GameState) -> void:
	list_of(body, s.shop_past)


## 같은 목록을 기록 배열로(7편 앨범이 끝난 인생의 지난 가게를 읽는다).
static func list_of(body: VBoxContainer, past: Array) -> void:
	if past.is_empty():
		return
	body.add_child(UiKit.rule())
	body.add_child(UiKit.label(Shop.ui("past_title"), UiKit.FS_SMALL, UiKit.SUB))
	var box := UiKit.vbox(10)
	box.name = "ShopPastList"
	for i in range(past.size() - 1, -1, -1):
		var e: Dictionary = past[i]
		var txt := Shop.ui("past_line").replace("{가게}", str(e["name"])).replace("{개업}", Fmt.when(int(e["opened"]))).replace("{폐업}", Fmt.when(int(e["closed"]))) \
			.replace("{영업}", str(int(e["days"]))).replace("{휴업}", str(int(e["offs"]))).replace("{손익}", Fmt.signed_won(int(e["net"]))) \
			.replace("{손실}", Fmt.won(int(e["fee"]) - int(e["salvage"]))).replace("{통장}", Fmt.won(int(e["returned"])))
		var res := int(e["result"])
		box.add_child(UiKit.row(txt, Fmt.signed_won(res), UiKit.MONEY if res > 0 else UiKit.TEXT))
	body.add_child(box)


## 돈 탭 '내 회사' 칸 한 줄: 지난 가게 수와 최근 결과.
static func money_line(s: GameState) -> String:
	if s.shop_past.is_empty():
		return ""
	var e: Dictionary = s.shop_past.back()
	return Shop.ui("money_past").replace("{수}", str(s.shop_past.size())).replace("{결과}", Fmt.signed_won(int(e["result"])))
