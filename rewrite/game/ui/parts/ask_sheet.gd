class_name AskSheet
extends Sheet
## 되돌릴 수 없는 결정의 최종 확인(새 인생으로 덮어쓰기 등).


func _init(msg: String, yes_text: String, on_yes: Callable) -> void:
	super(true, 32, false)
	var v := UiKit.vbox(18)
	v.add_child(UiKit.label(msg, UiKit.FS_BODY))
	var yes := UiKit.button(yes_text, "primary", UiKit.BTN_H)
	yes.name = "Yes"
	yes.pressed.connect(func() -> void:
		App.me.pop(self)
		on_yes.call())
	v.add_child(yes)
	var no := UiKit.button("취소", "plain", UiKit.BTN_H)
	no.pressed.connect(func() -> void: App.me.pop(self))
	v.add_child(no)
	card.add_child(v)
