class_name Sheet
extends Control
## 화면 위에 뜨는 창의 바탕: 뒤 어둠(dim) + 화면 가득한 칸(mover) + 흰 판(card).
## 아래 붙음(확인창·상세 창) 또는 가운데(묻는 창). App이 열 때 Motion.sheet_in, 닫을 때 sheet_out을 부른다.

var dim: ColorRect
var mover: Control   ## 올라오고 내려가는 칸(컨테이너 밖이라 position을 움직일 수 있다)
var card: PanelContainer


func _init(centered: bool = false, pad: int = 28, close_on_dim: bool = true) -> void:
	UiKit.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	dim = ColorRect.new()
	dim.color = UiKit.DIM
	add_child(UiKit.fill(dim))
	if close_on_dim:
		dim.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
				App.me.pop(self))
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.RAISED, UiKit.BORDER, UiKit.CARD_BW, UiKit.SHEET_RADIUS, pad))
	if centered:
		var c := CenterContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mover = c
		add_child(UiKit.fill(c))
		card.custom_minimum_size = Vector2(620, 0)
		c.add_child(card)
	else:
		var holder := VBoxContainer.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_theme_constant_override("separation", 0)
		mover = holder
		add_child(UiKit.fill(holder))
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(spacer)
		holder.add_child(card)
