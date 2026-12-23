class_name PickSheet
extends Sheet
## 아래에서 올라오는 고르기 창. 메인의 [다른 선택 n개 ›], 무료 숙소 [수면·휴식](푹잠·낮잠·1시간 쉬기), 결과 [자세히 ›](오늘 기록)이 같이 쓴다.
## items: [{"label","sub"(작은 둘째 줄),"ok","why","entry"(누르면 App.handle에 넘길 단추)}]. lines: 위에 보일 글 줄.
## 고르면 창을 닫고 entry를 처리한다(확인창이 열린다). 시간과 돈은 쓰지 않는다.

var box: VBoxContainer


func _init(title: String, lines: Array = [], items: Array = [], note: String = "", more: Dictionary = {}) -> void:
	super(false, 28)
	name = "PickSheet"
	box = UiKit.vbox(14)
	card.add_child(box)
	box.add_child(UiKit.label(title, UiKit.FS_TITLE, UiKit.TEXT))
	for ln: Variant in lines:
		box.add_child(UiKit.label(str(ln), UiKit.FS_BODY, UiKit.SUB))
	var i := 0
	for it: Dictionary in items:
		var b := UiKit.wrap(UiKit.button(str(it["label"]), "plain", 104))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.name = "Pick%d" % i
		b.disabled = not bool(it.get("ok", true))
		var sub := str(it.get("sub", "")) if bool(it.get("ok", true)) else str(it.get("why", ""))
		UiKit.sub_line(b, sub)
		if b.has_node("Sub"):
			var sl := b.get_node("Sub") as Label
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			sl.offset_left = 16
		var entry: Dictionary = it["entry"]
		b.pressed.connect(func() -> void:
			App.me.pop(self)
			App.me.handle(entry))
		box.add_child(b)
		i += 1
	if note != "":
		box.add_child(UiKit.label(note, UiKit.FS_SMALL, UiKit.SUB))
	if not more.is_empty():
		var m := UiKit.button(str(more["label"]), "soft", UiKit.BTN_H)
		m.name = "PickMore"
		m.pressed.connect(func() -> void:
			App.me.pop(self)
			App.me.handle(more))
		box.add_child(m)
	var close := UiKit.button("닫기", "plain", UiKit.BTN_H)
	close.name = "PickClose"
	close.pressed.connect(func() -> void: App.me.pop(self))
	box.add_child(close)
