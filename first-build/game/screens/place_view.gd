class_name PlaceView
extends Control
## 장소 장면(2026-12-16 밤 화면 예시 스타일): 장소 그림이 화면 전체, 주민 스탠딩이 크게(UiStyle.stand_rect, 홈·대화 같은 값),
## 주민 머리 옆 말풍선(이름 + 꼬리표 + 요즘 한마디), 장소별 왼쪽 위 상황 판(시그널 타워 = 도시 신호).
## 대화 중에는 대화 장면이 이 그림을 빌려 쓴다(show_scene/clear_scene): 장면 그림·서 있는 사람이 같은 자리·같은 크기.
## 누름: 주민 = 대화(tap.<주민>, 없으면 주된 일 세부), 말풍선 = 인물 카드, 상황 판 = 도시 소식 카드.

signal resident_pressed(who: String)
signal name_pressed(who: String, at: Rect2)
signal board_pressed(at: Rect2)

var area := Rect2()          # 말풍선·상황 판이 들어갈 칸(위 상태 아래, 도구 줄 왼쪽, 아래 바 위). HomeFrame이 정한다
var _art: TextureRect
var _tint: ColorRect
var _who: TextureRect
var _hit: Button             # 주민 누름 칸(주민이 있을 때만)
var _bubble: SpeechBubble
var _bubble_hit: Button      # 말풍선 누름 칸(인물 카드)
var _sit: SituationBoard
var _art_key := ""
var _who_id := ""
var _quiet := false
var _scene_key := ""         # 대화가 빌려 쓰는 그림("" 이면 지금 장소)
var _scene_who := ""
var _say_key := ""


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	var bg := ColorRect.new()
	bg.color = UiStyle.color("page")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_art = _tex_rect()
	add_child(_art)
	_tint = ColorRect.new()
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.color = Color(0, 0, 0, 0)
	_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_tint)
	_who = _tex_rect()
	add_child(_who)
	_hit = Button.new()
	_hit.flat = true
	_hit.focus_mode = Control.FOCUS_NONE
	_hit.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_hit.set_meta("aname", Data.text("h2.talk_line"))
	_hit.pressed.connect(_talk)
	add_child(_hit)
	_sit = SituationBoard.new()
	_sit.pressed.connect(func() -> void: board_pressed.emit(_sit.get_global_rect()))
	add_child(_sit)
	_bubble = SpeechBubble.new()
	add_child(_bubble)
	_bubble_hit = Button.new()
	_bubble_hit.flat = true
	_bubble_hit.focus_mode = Control.FOCUS_NONE
	_bubble_hit.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_bubble_hit.set_meta("aname", Data.text("h2.talk_line"))
	_bubble_hit.pressed.connect(func() -> void:
		if _who_id != "":
			name_pressed.emit(_who_id, _bubble_hit.get_global_rect()))
	add_child(_bubble_hit)


func _tex_rect() -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _talk() -> void:
	if _who_id != "" and not _quiet:
		resident_pressed.emit(_who_id)


## 눌린 주민이 할 일(주된 일, 지금 할 수 있으면). 없으면 "".
func resident_act() -> String:
	var act := str(Rules.district(str(Game.state.get("district", ""))).get("resident_job", ""))
	return act if _who_id != "" and Rules.actions_here(Game.state).has(act) else ""


## 대화 중이면 말풍선·상황 판을 숨기고 누름을 끈다(대화 화면이 위에 있음).
func set_quiet(on: bool) -> void:
	_quiet = on
	if on:
		_bubble.hide_bubble()
		_bubble_hit.visible = false
	refresh()


func resident() -> String:
	return _who_id


## 대화가 그림을 빌림: 장면 그림 키(""이면 지금 장소)와 서 있는 사람(""이면 없음, "-"이면 지금 장소 주민 그대로).
func show_scene(art_key: String, who: String) -> void:
	_scene_key = art_key
	_scene_who = who
	refresh()


func clear_scene() -> void:
	_scene_key = ""
	_scene_who = ""
	refresh()


func refresh() -> void:
	var st: Dictionary = Game.state
	if st.is_empty():
		return
	var d := Rules.district(str(st.get("district", "")))
	var key := _scene_key if _scene_key != "" else Places.art_key(st)
	if key != _art_key:
		_art_key = key
		_art.texture = UiStyle.tex(Rules.art_path(key))
	var pl := Places.current(st)
	var who := str(pl.get("resident", "")) if not pl.is_empty() else str(d.get("resident", ""))
	var shown := who != "" and (str(d.get("resident_after", "")) == "" or Game.has_flag(str(d["resident_after"])))
	if _scene_key != "" or _scene_who != "":
		who = _scene_who if _scene_who != "-" else who
		shown = who != "" and (_scene_who != "-" or shown)
	_who_id = who if shown else ""
	_who.texture = UiStyle.tex(str(ScriptDB.speaker(_who_id).get("art", ""))) if _who_id != "" else null
	if _who.texture == null:
		_who_id = ""
	_tint.color = UiStyle.weather_tint(Game.weather(), key)
	_hit.visible = _who_id != "" and not _quiet
	_sit.refresh()
	_sit.visible = _sit.visible and not _quiet
	_layout()
	_say()


## 홈에서 서 있는 주민의 한마디(요즘 한마디, 없으면 장소 소개)를 말풍선으로.
func _say() -> void:
	if _quiet or _who_id == "" or _who.texture == null or area.size.x <= 0.0:
		_bubble.hide_bubble()
		_bubble_hit.visible = false
		return
	var bark := Barks.pick(_who_id)
	var text := bark if bark != "" else Data.maybe("info.place." + Places.current_id(Game.state))
	if text == "":
		_bubble.hide_bubble()
		_bubble_hit.visible = false
		return
	var tag := Barks.tag(_who_id, bark)
	var g := SpeechBubble.head_geom(_who, _who_id)
	var a := area
	if _sit.visible:   # 상황 판 아래로(칩 한 줄 자리를 비워 둠: 칩이 말풍선을 가리지 않게)
		a = Rect2(Vector2(a.position.x, maxf(a.position.y, _sit.position.y + _sit.size.y + 12.0 + float(UiStyle.num("toast_h") + UiStyle.num("toast_gap")))), Vector2(a.size.x, a.end.y - maxf(a.position.y, _sit.position.y + _sit.size.y + 12.0 + float(UiStyle.num("toast_h") + UiStyle.num("toast_gap")))))
	var key := "%s|%s|%s|%s|%s" % [_who_id, text, tag, a, _who.position]
	if key == _say_key and _bubble.visible:   # 같은 말·같은 자리면 다시 그리지 않는다(깜박임 없게)
		return
	_say_key = key
	_bubble.show_line(str(ScriptDB.speaker(_who_id).get("name", "")), tag, text, g[0], float(g[2]), g[1], a)
	var r := _bubble.panel_rect()
	_bubble_hit.position = r.position
	_bubble_hit.size = r.size
	_bubble_hit.visible = true


func _layout() -> void:
	if _art == null or size.x <= 0.0:
		return
	if _art.texture != null:
		var fy := float(Rules.district(str(Game.state.get("district", ""))).get("focus_y", 0.5)) if not Game.state.is_empty() else 0.5
		var r := UiStyle.cover_rect(_art.texture.get_size(), size.x, size.y, fy)
		_art.position = r.position
		_art.size = r.size
	if _who.texture != null:
		var sr := UiStyle.stand_rect(_who.texture.get_size(), size.x, size.y)
		_who.position = sr.position
		_who.size = sr.size
		_hit.position = Vector2(sr.position.x + sr.size.x * 0.15, sr.position.y)
		_hit.size = Vector2(sr.size.x * 0.7, maxf(0.0, area.end.y - sr.position.y) if area.size.y > 0.0 else sr.size.y)
	_sit.position = area.position if area.size.x > 0.0 else Vector2(16, 160)


## 상황 판(시그널 타워 도시 신호)이 보이면 그 아래 끝(화면 전역 y), 아니면 0. 알림 칩이 판 제목을 가리지 않게 칩 자리를 이 아래로 한다.
func board_bottom() -> float:
	return _sit.get_global_rect().end.y if _sit.visible and _sit.size.y > 0.0 else 0.0


## 서 있는 주민 그림 칸(이 화면 좌표). 없으면 빈 칸.
func stand_rect() -> Rect2:
	return Rect2(_who.position, _who.size) if _who.texture != null else Rect2()


## 일한 자리(주민 가슴께, 없으면 화면 가운데)에서 돈이 튀어 오른다.
func pop_money(delta: int) -> void:
	var at := _who.position + Vector2(_who.size.x * 0.5, _who.size.y * 0.32) if _who.texture != null else Vector2(size.x * 0.5, size.y * 0.42)
	Juice.money_pop(self, delta, at)


func pop_text(text: String, color_key: String = "text") -> void:
	Juice.float_text(self, text, Vector2(size.x * 0.45, size.y * 0.42), UiStyle.color(color_key), 28)
