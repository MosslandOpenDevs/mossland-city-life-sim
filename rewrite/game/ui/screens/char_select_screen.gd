class_name CharSelectScreen
extends Control
## 02 캐릭터 선택. 8명을 카드 2열×4줄로 한 화면에 모두 보여 준다(2026-12-18 사용자 결정, Codex 원안은 한 명씩 넘기기).
## 카드를 누르면 아래에서 상세 창이 올라오고, 거기서 [OOO로 시작]을 눌러야 확정된다.

const COLS := 2

var from_end := false   ## 7편: 앨범의 [새 인생]에서 왔다(취소하면 앨범으로, 덮어쓰기 묻지 않음)


func _init(p_from_end: bool = false) -> void:
	from_end = p_from_end


func _ready() -> void:
	var m := MarginContainer.new()
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 24)
	m.add_theme_constant_override("margin_top", 36)
	m.add_theme_constant_override("margin_bottom", 24)
	add_child(UiKit.fill(m))
	var v := UiKit.vbox(18)
	m.add_child(v)
	v.add_child(UiKit.label("누구의 인생을 살아볼까?", UiKit.FS_TITLE))
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(grid)
	for c: Dictionary in Db.characters():
		grid.add_child(_card(c))
	var back := UiKit.button(Ending.ui("to_album") if from_end else "처음 화면으로", "flat", UiKit.BTN_H)
	back.name = "SelectBack"
	back.pressed.connect(func() -> void: App.me.show_base(EndingScreen.new(false) if from_end else TitleScreen.new()))
	v.add_child(back)


## 카드 하나: 이름·성별, 시작금, 강점, 장점·단점 이름, 첫 일. 누르면 상세 창.
func _card(c: Dictionary) -> Button:
	var b := UiKit.button("", "plain", 0)
	b.name = "Char_" + str(c["id"])
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pad := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(UiKit.fill(pad))
	var v := UiKit.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(v)
	var head := UiKit.hbox(8)
	var nm := str(c["name"])
	head.add_child(IconView.person(nm.substr(1) if nm.length() >= 3 else nm, str(Db.job(str(c.get("rec_job", ""))).get("place", "")), 40))
	head.add_child(UiKit.label(nm, UiKit.FS_TITLE - 6, UiKit.TEXT, false))
	head.add_child(UiKit.label(str(c["gender"]), UiKit.FS_SMALL, UiKit.SUB, false))
	v.add_child(head)
	var cash := UiKit.label(Fmt.won(int(c["cash"])), UiKit.FS_BODY - 2, UiKit.TEXT, false)
	cash.add_theme_font_override("font", UiKit.bold())
	v.add_child(cash)
	v.add_child(_line("강점", str(c["good_at"]), UiKit.TEXT))
	v.add_child(_line("장점", str(c["pro"]["name"]), UiKit.TEXT))
	v.add_child(_line("단점", str(c["con"]["name"]), UiKit.TEXT))
	v.add_child(_line("첫 일", "", UiKit.TEXT))   # 첫 일은 두 줄로 모두 보인다(1~3편 테스트 39)
	v.add_child(UiKit.label(_wrap2(str(c["rec_text"]), FIRST_JOB_W), UiKit.FS_SMALL, UiKit.TEXT, false))
	for n in v.get_children():
		_ignore_mouse(n)
	b.pressed.connect(func() -> void: App.me.push(CharDetailSheet.new(c, _on_start, Ending.ui("start_here") if from_end else "")))
	return b


const FIRST_JOB_W := 280.0   ## 카드 안쪽 폭(720 설계, 2열 카드)


## 낱말 단위로 줄을 바꿔 두 줄까지(한글 Label 자동 줄바꿈은 낱말 가운데서 끊긴다).
static func _wrap2(text: String, w: float) -> String:
	var lines: Array[String] = [""]
	for word: String in text.split(" "):
		var cur := lines.back() as String
		var tryl := word if cur == "" else cur + " " + word
		if cur != "" and UiKit.font().get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.FS_SMALL).x > w and lines.size() < 2:
			lines.append(word)
		else:
			lines[lines.size() - 1] = tryl
	return "\n".join(lines)


## 카드 안 한 줄: 회색 이름 + 값(길면 줄바꿈).
func _line(name: String, value: String, color: Color) -> HBoxContainer:
	var h := UiKit.hbox(10)
	var a := UiKit.label(name, UiKit.FS_SMALL, UiKit.SUB, false)
	a.custom_minimum_size.x = 64
	h.add_child(a)
	# 카드 칸을 넘지 않게 한 줄로 두고, 길면 말줄임(전체 글은 상세 창에서 본다).
	var b := UiKit.label(value, UiKit.FS_SMALL, color, false)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.clip_text = true
	h.add_child(b)
	return h


func _ignore_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in n.get_children():
		_ignore_mouse(k)


func _on_start(c: Dictionary) -> void:
	if Game.has_save() and not from_end:   # 끝난 인생은 앨범에 남았으니 덮어써도 묻지 않는다
		App.me.push(AskSheet.new("저장된 인생(%s)이 지워지고 %s의 인생을 새로 시작해." % [Game.save_summary(), c["name"]], "새로 시작", func() -> void: _begin(c["id"])))
	else:
		_begin(c["id"])


func _begin(id: String) -> void:
	var again := not Game.past_lives().is_empty()   # 둘째 인생부터는 시티 게이트 안내를 건너뛴다(같은 안내 반복, 7편 테스트 중5)
	Game.start_life(id)
	if Game.settings.get("skip_intro", false) or again:
		App.me.start_play()
	else:
		App.me.show_base(IntroScreen.new())
