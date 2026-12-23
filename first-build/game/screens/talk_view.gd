class_name TalkView
extends Control
## 대본 장면을 화면에 돌린다(장면 하나 + 선택지로 이어지는 장면들). 모양은 장면의 screen/display로 정한다:
##   intro: 그림 가득 + 한 장에 한 줄, 화면 아무 데나 누르면 넘김
##   place(2026-12-16 밤 화면 예시 스타일): 장면 그림과 서 있는 주민은 홈 장면(PlaceView)을 빌려 화면 전체에 같은 자리·같은 크기로
##          (scene_view.show_scene). 이 화면은 투명하고 아래 대화창(이름표 탭·자동·넘기기·기록·▼)과 그 위 크림색 선택지 알약만 그린다.
##          위 상태·도구 줄·아래 바는 그대로 보인다(대화 화면은 위 상태 아래 ~ 아래 바 위).
##   phone: 바탕 없이 대화창만(뒤에 휴대폰이 보임). display phone(알림 묶음)은 장면 줄을 화자와 상관없이 한 번에
##   card: 사건 카드(EventCard)로 모아서 한 장. 카드만 있는 장면은 대화창 없이 카드만, [확인]이 하나뿐인 선택지를 대신한다
## 같은 화자의 이어지는 줄은 3줄까지 한 번에, 마지막 줄과 선택지는 함께 보인다.

signal finished(next: String)
signal ui_asked(what: String)
signal scene_started(id: String)
signal sheet_said(text: String)
signal place_moved   # 장면 그림이 같은 동의 다른 장소라 그리로 옮겨 감(대화가 끝나도 그 장소에 남음)   # display sheet: 열린 탈것 시트 위 한 줄(누름 없음, main이 시트에 보임)

const GROUP_MAX := 3
const BUNDLE_MAX := 8   # 알림 묶음(display phone) 한 번에 보이는 줄

var runner: DialogueRunner
var scene_view: PlaceView   # 장소 장면 그림을 빌려 쓰는 홈 장면(HomeFrame이 넣음). 없으면 이 화면이 그림을 그린다
var tap_layer: Control      # 장면 누름 칸(HomeFrame이 장면 바로 위·판/도구 줄 아래 층에 둠). 장소 장면에서 넘기기를 받는다
var _log: Array = []        # 이번 대화에서 보인 줄 [이름, 글](기록 단추)
var _page_bg: ColorRect
var _frame: Control      # 그림 카드(장소 장면: 둥근 카드 안, 인트로: 화면 가득)
var _cover: Panel        # 그림 카드 둥근 모서리 덮개
var _bg: TextureRect
var _shade: ColorRect
var _who: TextureRect
var _box: DialogueBox
var _intro_text: Label
var _intro_band: ColorRect
var _intro_choices: VBoxContainer
var _pending: Variant = null
var _scene := ""
var _mode := "place"
var _waiting := false   # 사건 카드나 서류 화면을 기다리는 중
var _box_top := false   # 대화창이 위에(box_at_top)
var top_offset := 0.0   # 인트로가 아니면 위 띠 아래부터 덮는다(돈이 바뀌는 것이 보이게)
var bottom_offset := 0.0   # 인트로가 아니면 아래 바 위까지만 덮는다(2026-12-16 사용자)
var _shown_at := 0          # 마지막 글을 보인 때(넘긴 뒤 0.3초는 누름 무시)
var _who_id := ""          # 화면에 서 있는 주민(말풍선으로 말함)
var _tint: ColorRect       # 날씨 덧칠 한 겹(장면 배경에만, 2026-12-16 UI 점검 회의 마-2)
var _intro_hint: Label     # 인트로 선택지가 하나뿐이면 단추 대신 흐린 한 줄
var _art_key := ""
var entered: Array = []    # 이번 대화에서 들어간 장면(행동 뒤 결과 장면을 두 번 틀지 않게, main이 봄)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true   # 배경은 홈 장면과 같은 자리(화면 전체 기준)로 그리고 이 칸 밖은 자른다
	visible = false
	resized.connect(func() -> void: box_at_top(_box_top))
	visibility_changed.connect(_sync_input)
	_page_bg = ColorRect.new()   # 장소 장면: 그림 카드 밖은 바탕색(아래 홈이 비치지 않게)
	_page_bg.color = UiStyle.color("page")
	_page_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page_bg)
	_frame = Control.new()
	_frame.clip_contents = true
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_bg)
	_tint = ColorRect.new()
	_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.color = Color(0, 0, 0, 0)
	_frame.add_child(_tint)
	_shade = ColorRect.new()
	_shade.color = Color(UiStyle.color("page"), 0.25)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_shade)
	_who = TextureRect.new()   # 주민: 홈과 같은 서는 틀(UiStyle.stand_rect)
	_who.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_who.stretch_mode = TextureRect.STRETCH_SCALE
	_who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_who)
	_cover = UiKit.corner_cover(UiStyle.num("r2"), "page")
	_frame.add_child(_cover)
	_intro_band = ColorRect.new()   # 밝은 그림 위에서도 글이 읽히게 단색 반투명 띠(그라데이션 아님)
	_intro_band.color = UiStyle.color("dim")
	_intro_band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_band.anchor_top = 0.5
	_intro_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_intro_band)
	_intro_text = UiStyle.label("", "title", "text", true)
	_intro_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_text.anchor_top = 0.55
	_intro_text.offset_left = 48
	_intro_text.offset_right = -48
	_intro_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_intro_text.add_theme_constant_override("outline_size", 8)
	_intro_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_intro_text)
	_intro_choices = VBoxContainer.new()
	_intro_choices.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_intro_choices.offset_left = 48
	_intro_choices.offset_right = -48
	_intro_choices.offset_top = -160
	_intro_choices.offset_bottom = -64
	add_child(_intro_choices)
	_intro_hint = UiStyle.label("", "body", "muted")
	_intro_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_intro_hint.offset_top = -140
	_intro_hint.offset_bottom = -80
	_intro_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_intro_hint)
	_box = DialogueBox.new()
	_box.tapped.connect(_advance)
	_box.picked.connect(_pick)
	_box.skip_asked.connect(_skip)
	_box.log_asked.connect(_show_log)
	add_child(_box)
	box_at_top(false)
	gui_input.connect(screen_press)


## 화면을 누름(인트로·bare는 이 화면 전체, 장소·휴대폰 장면은 HomeFrame의 장면 누름 칸 tap_layer가 넘겨줌).
## 2026-12-17 QA: 장소 장면에서 이 화면 전체가 누름을 먹어 판·도구 줄·판 ✕가 안 눌리고 대사만 넘어갔다. 그래서 장소·휴대폰 장면에서는
## 이 화면이 누름을 통과시키고(IGNORE), 넘기기는 대화창과 장면 칸(판·도구 줄·위아래 바 아래 층)에서만 받는다.
func screen_press(e: InputEvent) -> void:
	if not visible or not (e is InputEventMouseButton and (e as InputEventMouseButton).pressed):
		return
	if _mode == "intro":
		if _intro_choices.get_child_count() == 0:
			_advance()
		elif _intro_choices.get_child_count() == 1 and not (_intro_choices.get_child(0) as Control).visible:   # 하나뿐: 아무 데나 눌러 넘김
			_pick(int(_intro_choices.get_child(0).get_meta("index")))
	elif _mode != "card" and not _waiting and _box.visible and Time.get_ticks_msec() - _shown_at > int(Juice.cfg("skip_after_sec", 0.3) * 1000.0):
		# 장면 아무 데나 눌러도: 넘기기, 고를 것이 하나면 그것(여럿이면 단추만). 넘긴 뒤 0.3초는 무시
		_box.tap()


## 이 화면이 누름을 받는가: 인트로·bare(위아래 바 없이 화면 전체)만. 장소·휴대폰·카드 장면은 통과(아래 판·도구 줄이 먼저 받음).
func _sync_input() -> void:
	var whole := _mode == "intro" or (offset_top == 0.0 and offset_bottom == 0.0)
	mouse_filter = Control.MOUSE_FILTER_STOP if whole else Control.MOUSE_FILTER_IGNORE
	if tap_layer != null:
		tap_layer.visible = visible and not whole and _mode != "card"


## 대화창을 판 위쪽에(첫 지도 안내처럼 판 아래 [이동] 단추를 가리면 안 될 때). false면 다시 아래(아래 바 바로 위).
func box_at_top(on: bool) -> void:
	_box_top = on
	if _box == null or _box._panel == null:
		return
	_box.at_top = on
	var m := float(UiStyle.num("m2"))
	_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_box.grow_vertical = Control.GROW_DIRECTION_END
	_box.offset_left = m
	_box.offset_right = -m
	var h := _box.box_h()
	var top := DialogueBox.TAB_H if on else size.y - 12.0 - h
	_box.offset_top = top
	_box.offset_bottom = top + h
	_box._place_choices()
	_place_art()


## 선택지가 화면 위로 넘치면 대화창을 그만큼 아래로 내리지 않고 그대로 둔다(선택지는 위 상태 아래까지만 쌓임, 많으면 4개 안팎).
func _fit_choices() -> void:
	pass


## 장면을 튼다. 들어갈 수 없으면 false.
func play(id: String) -> bool:
	runner = DialogueRunner.new(Game)
	if not runner.begin(id):
		return false
	_pending = null
	_scene = ""
	_art_key = ""
	_waiting = false
	entered.clear()
	_log.clear()
	visible = true
	_advance()
	return true


## 서류 화면 뒤: 지금 장면을 처음부터 새 값(이름)으로 다시.
func resume_replay() -> void:
	_waiting = false
	visible = true
	if not runner.replay():
		push_warning("다시 돌 수 없는 장면: " + runner.scene_id)
	_pending = null
	_advance()


func _take() -> Dictionary:
	if _pending != null:
		var p: Dictionary = _pending
		_pending = null
		return p
	return runner.next_step()


func _advance() -> void:
	if _waiting:
		return
	var step := _take()
	match str(step.get("kind", "end")):
		"line":
			if str(ScriptDB.scene(str(step["scene"])).get("display", "")) == "sheet":   # 시트 한 줄: 누름 없이 넘기고 장면 끝 효과까지
				entered.append(str(step["scene"]))
				scene_started.emit(str(step["scene"]))
				visible = false
				sheet_said.emit(str(step["text"]))
				_advance()
				return
			_enter(str(step["scene"]))
			if str(ScriptDB.scene(str(step["scene"])).get("display", "")) == "card":
				_card(step)
				return
			var lines: Array = [str(step["text"])]
			var bundle := str(ScriptDB.scene(str(step["scene"])).get("display", "")) == "phone"
			if _mode != "intro":
				while lines.size() < (BUNDLE_MAX if bundle else GROUP_MAX) and str(step.get("mark", "")) == "":
					var nx := _take()
					if str(nx.get("kind", "")) == "line" and (bundle or str(nx["who"]) == str(step["who"])) and str(nx["scene"]) == str(step["scene"]) and str(nx.get("mark", "")) == "":
						lines.append(str(nx["text"]))
					else:
						_pending = nx
						break
			_show(step, lines, bundle)
			if _pending == null:
				_pending = _take()
			if str((_pending as Dictionary).get("kind", "")) == "choices":
				var ch: Dictionary = _pending
				_pending = null
				_show_choices(ch["items"])
		"choices":
			_show_choices(step["items"])
		_:
			visible = false
			if scene_view != null:
				scene_view.clear_scene()
			finished.emit(str(step.get("next", "hub")))


## 대화 중 돈이 바뀜: 서 있는 주민 가슴께(없으면 대화창 위 가운데)에서 튄다.
func pop_money(delta: int) -> void:
	var at := Vector2(size.x * 0.5, _box.position.y - 24.0)
	if _mode == "place" and scene_view != null and scene_view.stand_rect().size.x > 0.0:
		var r := scene_view.stand_rect()
		at = r.position + Vector2(r.size.x * 0.5, r.size.y * 0.3) - position
	Juice.money_pop(self, delta, at)


func _enter(id: String) -> void:
	if id == _scene:
		return
	var sc := ScriptDB.scene(id)
	entered.append(id)
	if str(sc.get("display", "")) == "card":
		if _scene == "":   # 카드만 있는 장면(첫 정산서): 대화창·배경 없이 카드만
			_scene = id
			_mode = "card"
			_bg.visible = false
			_shade.visible = false
			_who.texture = null
			_box.visible = false
			_intro_text.visible = false
			_intro_band.visible = false
			_sync_input()
			scene_started.emit(id)
		return
	_scene = id
	_mode = "intro" if str(sc.get("display", "")) == "intro" else ("phone" if str(sc.get("screen", "")) == "phone" else "place")
	var key := str(sc.get("place", ""))
	if key == "":   # 장면 그림이 없으면 지금 서 있는 장소 그림(홈과 같은 것). 국밥집에서 골목 그림이 겹치던 것(재시험 49)
		key = Places.art_key(Game.state) if not Game.state.is_empty() else ""
	elif _mode == "place":
		_move_to_art(key)
	_art_key = key
	_bg.texture = UiStyle.tex(Rules.art_path(key)) if _mode == "intro" or scene_view == null else null
	_bg.visible = _mode == "intro" or (_mode == "place" and scene_view == null)
	_shade.visible = false
	# 주민 전신은 그 주민이 사는 구역 그림일 때만 세운다(단칸방·국밥집에서는 목소리만)
	var sp := ""
	for s in sc.get("speakers", []):
		if str(ScriptDB.speaker(str(s)).get("art", "")) != "" and _lives_at(str(s), key):
			sp = str(s)
			break
	_who_id = sp if sp != "" and _mode == "place" else ""
	_who.texture = null
	if scene_view != null:
		if _mode == "place":
			scene_view.show_scene(key, _who_id)   # 홈 장면과 같은 그림·같은 서는 틀
		else:
			scene_view.clear_scene()
	var bare: bool = _mode == "intro" or bool(sc.get("bare", false))   # bare: 위 띠·아래 바 없이 화면 전체
	offset_top = 0.0 if bare else top_offset
	offset_bottom = 0.0 if bare else -bottom_offset
	box_at_top(_box_top)
	_box.visible = _mode != "intro"
	_intro_text.visible = _mode == "intro"
	_intro_band.visible = _mode == "intro"
	_intro_hint.visible = false
	_place_art()
	_sync_input()
	scene_started.emit(id)


## 인트로만 이 화면이 그림을 화면 가득 그린다(장소 장면은 scene_view가 그림). 날씨 덧칠도 여기서.
func _place_art() -> void:
	if _frame == null:
		return
	_frame.position = Vector2.ZERO
	_frame.size = size
	_frame.visible = _mode == "intro" or (_mode == "place" and scene_view == null)
	_cover.visible = false
	_page_bg.visible = false
	if _bg.texture != null:
		var fy := float(Rules.district(str(Game.state.get("district", ""))).get("focus_y", 0.5)) if not Game.state.is_empty() else 0.5
		var br := UiStyle.cover_rect(_bg.texture.get_size(), size.x, size.y, fy)
		_bg.position = br.position
		_bg.size = br.size
	_tint.color = Color(0, 0, 0, 0)


## 장면 그림이 같은 동의 다른 장소(그 장소 그림)면 그리로 옮겨 간다: 방에서 사장님 장면 -> 골목 -> 다시 방으로 튀던 것(재시험 61).
func _move_to_art(key: String) -> void:
	var st: Dictionary = Game.state
	if st.is_empty() or not Game.has_flag("day1_roomed") or key == Places.art_key(st):
		return
	for p in Places.list(str(st.get("district", ""))):
		var pd: Dictionary = p
		if str(pd.get("art", "")) == key and Places.is_open(pd, st):
			st["place"] = str(pd["id"])
			place_moved.emit()
			return


static func _lives_at(who: String, art_key: String) -> bool:
	if (ScriptDB.speaker(who).get("stands_at", []) as Array).has(art_key):   # 구역에 안 사는 안내 인물(모아)은 정해 둔 장면 그림에만 선다
		return true
	var ds: Dictionary = Rules.world().get("districts", {})
	for id in ds:
		var d: Dictionary = ds[id]
		if str(d.get("resident", "")) == who and str(d.get("art", "")) == art_key:
			return true
	return false


func _show(step: Dictionary, lines: Array, bundle: bool = false) -> void:
	_shown_at = Time.get_ticks_msec()
	_clear_intro_choices()
	_box.choices_only(false)
	_box.visible = _mode != "intro"
	if _mode == "intro":
		_intro_text.text = "\n".join(PackedStringArray(lines))
		Juice.fade_in(_intro_text, 0.3)
	else:
		_box.show_lines(step, lines, bundle)
		_log.append([str(step.get("name", "")) if str(step.get("style", "talk")) != "narration" else "", "\n".join(PackedStringArray(lines))])


func _show_choices(items: Array) -> void:
	if _mode == "card" and items.size() == 1:
		_pick.call_deferred(int((items[0] as Dictionary)["index"]))   # 카드의 [확인]이 선택지 하나를 대신
		return
	if _mode == "intro":
		_clear_intro_choices()
		for it in items:
			var d: Dictionary = it
			var b := UiStyle.gold_button(str(d["text"]))
			var idx := int(d["index"])
			b.set_meta("index", idx)
			b.visible = items.size() > 1   # 하나뿐이면 단추 없이 아무 데나 눌러 넘김(글은 흐린 한 줄)
			b.pressed.connect(func() -> void: _pick(idx))
			_intro_choices.add_child(b)
		_intro_hint.visible = items.size() == 1
		_intro_hint.text = str((items[0] as Dictionary)["text"]) + "  " + Data.text("dialogue.more") if items.size() == 1 else ""
	else:
		_box.visible = true
		_box.set_choices(items)
		_fit_choices.call_deferred()


func _clear_intro_choices() -> void:
	_intro_hint.visible = false
	for c in _intro_choices.get_children():
		_intro_choices.remove_child(c)
		c.queue_free()


func _pick(i: int) -> void:
	if runner != null and runner.is_locked(i):   # 잠긴 선택지는 고를 수 없음(카드가 흔들림과 까닭을 보임)
		return
	_box.set_choices([])
	_clear_intro_choices()
	var step := runner.choose(i)
	var hold := false
	while not Game.ui_requests.is_empty():
		var what := str(Game.ui_requests.pop_front())
		if what == "name_age":
			hold = true
		ui_asked.emit(what)
	if hold:   # 서류가 뜨는 동안 뒤 장면(밤 그림·모아)은 그대로 보이고 대화창만 숨김
		_waiting = true
		_box.visible = false
		return
	_pending = step
	_advance()


## 사건 카드: 이 장면의 줄을 모두 모아 한 장으로.
func _card(first: Dictionary) -> void:
	var id := str(first["scene"])
	var lines: Array = [first]
	while true:
		var nx := _take()
		if str(nx.get("kind", "")) == "line" and str(nx["scene"]) == id:
			lines.append(nx)
		else:
			_pending = nx
			break
	var shake := (Juice.cfg_list("shake_cards") as Array).has(id)   # 흔들림은 큰 일(쓰러짐)에만
	show_card(Rules.art_path(str(ScriptDB.scene(id).get("place", ""))), lines, shake)


func show_card(art: String, lines: Array, shake: bool) -> void:
	_waiting = true
	var card := EventCard.new()
	card.z_index = z_index   # 대화창(z 2)과 같은 층, 뒤에 붙여 그 위에 그린다(2026-12-17 QA: 첫 돈 카드 아래를 대화창이 가림)
	get_parent().add_child(card)
	card.done.connect(func() -> void:
		_waiting = false
		if visible:
			_advance())
	card.open(art, lines, shake)


## [넘기기]: 고를 것이 여럿 나오거나, 카드·서류를 기다리거나, 장면이 끝날 때까지 줄을 넘긴다(효과는 그대로 다 돈다).
func _skip() -> void:
	for i in 60:
		if not visible or _waiting or _mode == "intro" or (_box.has_choices and _box.single_index() < 0):
			return
		if _box.has_choices:
			_pick(_box.single_index())
		else:
			_advance()


## [기록]: 이번 대화에서 지난 줄을 한 판에(닫기 ✕). 위치 시험에서 빼도록 겹침 층 표시.
func _show_log() -> void:
	var layer := Control.new()
	layer.set_meta("overlay", true)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = UiStyle.color("dim_back")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.edge_box("cream", 22, 28))
	var m := float(UiStyle.num("m2"))
	card.position = Vector2(m, 24)
	card.size = Vector2(size.x - m * 2.0, size.y - 48.0)
	layer.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	col.add_child(UiStyle.label(Data.text("dialogue.log_title"), "title", "ink", true))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	sc.add_child(list)
	if _log.is_empty():
		list.add_child(UiStyle.label(Data.text("dialogue.log_empty"), "body", "ink_muted"))
	for e in _log:
		if str(e[0]) != "":
			list.add_child(UiStyle.label(str(e[0]), "small", "ink_muted", true))
		list.add_child(UiStyle.label(str(e[1]), "body", "ink"))
	var x := UiKit.close_button("cream_press")
	x.position = Vector2(card.position.x + card.size.x - x.size.x - 4.0, card.position.y + 4.0)
	x.pressed.connect(func() -> void: layer.queue_free())
	layer.add_child(x)
	add_child(layer)
	sc.set_deferred("scroll_vertical", 100000)
