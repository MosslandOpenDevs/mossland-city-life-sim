class_name TitleView
extends Control
## 첫 화면: 낮 도시 그림, 로고, 아래 「탭 하면 시작」(저장이 있으면 이어 하기 안내). 화면 어디를 눌러도 시작. 첫 누름으로 브라우저 소리를 연다.

signal started


func build(has_save: bool) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = UiStyle.tex(Rules.art_path("title_bg"))   # 2026-12-16 사용자 "배경만 고쳐": 탁 트인 낮 도시
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var shade := UiStyle.fade_band(0.45)   # 아래쪽만 어둡게(글이 그림 위에서 읽히게)
	add_child(shade)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 48
	col.offset_right = -48
	col.offset_bottom = -110
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 14)
	add_child(col)
	# 2026-12-16 사용자 "타이틀은 이거 써": 글자 라벨 대신 사용자 로고 그림, 가운데보다 위(위 27%), 폭 80%.
	var logo := TextureRect.new()
	logo.texture = UiStyle.tex("res://assets/art/intro/title_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.anchor_left = 0.1
	logo.anchor_right = 0.9
	logo.anchor_top = 0.15
	logo.anchor_bottom = 0.39
	add_child(logo)
	# 2026-12-17 사용자 "밑에 시작을 예시처럼": 단추·설명 줄 없이 큰 글씨 한 줄 + 작은 한 줄, 화면 어디를 눌러도 시작.
	var tap := UiStyle.label(Data.text("title.tap"), "big", "text", true)
	tap.add_theme_font_size_override("font_size", 40)
	tap.add_theme_color_override("font_color", Color.WHITE)
	tap.add_theme_color_override("font_outline_color", Color(0.10, 0.10, 0.09, 0.85))
	tap.add_theme_constant_override("outline_size", 10)
	tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tap)
	var note := UiStyle.label(Data.text("title.continue_note") if has_save else Data.text("title.notice"), "small", "text")
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	note.add_theme_color_override("font_outline_color", Color(0.10, 0.10, 0.09, 0.7))
	note.add_theme_constant_override("outline_size", 6)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	gui_input.connect(_on_tap)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _on_tap(e: InputEvent) -> void:
	var hit: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if hit:
		accept_event()
		started.emit()
