class_name CharDetailSheet
extends Sheet
## 캐릭터 카드를 누르면 아래에서 올라오는 상세 창. [OOO로 시작]으로 확정, [닫기]는 아무것도 바꾸지 않는다.


func _init(c: Dictionary, on_start: Callable, start_text: String = "") -> void:
	super(false, 32)
	var v := UiKit.vbox(16)
	card.add_child(v)
	var top := UiKit.hbox()
	top.add_child(UiKit.label("%s · %s · 20세" % [c["name"], c["gender"]], UiKit.FS_TITLE, UiKit.TEXT))
	var cash := UiKit.label("시작금\n" + Fmt.won(int(c["cash"])), UiKit.FS_BODY, UiKit.TEXT, false)
	cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(cash)
	v.add_child(top)
	v.add_child(UiKit.row("잘하는 일", str(c["good_at"])))
	v.add_child(UiKit.row("장점", "%s — %s" % [c["pro"]["name"], c["pro"]["text"]]))
	v.add_child(UiKit.row("단점", "%s — %s" % [c["con"]["name"], c["con"]["text"]]))
	v.add_child(UiKit.row("첫 일자리 추천", str(c["rec_text"])))
	v.add_child(HSeparator.new())
	v.add_child(UiKit.label(str(c["bio"]), UiKit.FS_BODY, UiKit.SUB))
	v.add_child(UiKit.label("“%s”" % c["quote"], UiKit.FS_BODY, UiKit.TEXT))
	var start := UiKit.button(start_text if start_text != "" else "%s 시작" % Fmt.josa(str(c["name"]), "으로/로"), "primary", UiKit.BTN_H)   # 7편 새 인생은 [이 이름으로 시작]
	start.name = "Start"
	start.pressed.connect(func() -> void:
		App.me.pop(self)
		on_start.call(c))
	if not Game.past_lives().is_empty():   # 새 인생에 무엇이 남는지 한 줄(7편 테스트 중5). 고르기 화면은 카드 8장이 꽉 차 시작 창에 둔다
		var carry := UiKit.label(Ending.ui("carry_line"), UiKit.FS_SMALL, UiKit.SUB)
		carry.name = "CarryLine"
		v.add_child(carry)
	v.add_child(start)
	var close := UiKit.button("닫기", "plain", UiKit.BTN_H)
	close.pressed.connect(func() -> void: App.me.pop(self))
	v.add_child(close)
