class_name Motion
## 화면 연출을 한 곳에 모은다: 숫자 세기, 떠오르는 변화량, 단추 눌림, 창·화면 드나듦, 진동.
## 값은 data/ui_motion.json에서 읽는다. 연출 중에도 입력을 막지 않고, 누르면 finish_all()로 끝 값으로 건너뛴다.
## 컨테이너 안의 칸은 scale·modulate만 움직인다(position은 컨테이너가 덮어쓴다).

static var enabled := true
static var reduced := false   ## 기기의 "동작 줄이기"가 켜짐: 움직임은 없애고 바뀐 값(+/-)만 잠깐 보인다
static var _loaded := false
static var _live: Array[Tween] = []
static var fx_layer: Control = null   ## 떠오르는 글을 올릴 맨 위 층(App이 넣어 준다)


## 연출을 켜고 끈다. 자동 시험은 끈 채로 돈다.
static func set_enabled(on: bool) -> void:
	_load()
	enabled = on


static func on() -> bool:
	_load()
	return enabled


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	enabled = bool(Db.file("ui_motion").get("enabled", {}).get("value", true))
	reduced = WebEnv.reduced_motion() or user_reduced()


static func _game() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Game") if tree != null else null


static func user_reduced() -> bool:
	var g := _game()
	return g != null and bool(g.settings.get("reduce_motion", false))


## '나' 설정의 [연출 끄기]. 켜면 기기 설정과 같이 움직임을 없애고 결과만 보인다(진행 화면도 뜨지 않는다).
static func set_reduced(on: bool) -> void:
	_load()
	var g := _game()
	if g != null:
		g.settings["reduce_motion"] = on
		g.save_settings()
	reduced = on or WebEnv.reduced_motion()


## 움직이는 연출(세기·밀기·눌림·튐)을 해도 되는가.
static func moving() -> bool:
	return on() and not reduced


static func val(group: String, key: String) -> float:
	var tv: Variant = UiTheme.motion_val(group, key)
	if tv != null:
		return float(tv)
	return float(Db.file("ui_motion").get(group, {}).get(key, 0.0))


## 노드 하나에 이름(slot)별로 트윈 하나만 둔다. 같은 slot에 새 연출이 오면 옛 것은 끊는다.
## skippable이 거짓인 연출(창·화면이 들어오는 움직임)은 누름으로 건너뛰지 않는다.
## 누르는 순간 자리가 튀면 손가락이 본 자리와 단추 자리가 어긋나기 때문이다.
static func tween_for(node: Node, slot: String, skippable: bool = true) -> Tween:
	var meta := "motion_" + slot
	if node.has_meta(meta):
		var old: Tween = node.get_meta(meta)
		if old != null and old.is_valid():
			old.kill()
	var t := node.create_tween()
	node.set_meta(meta, t)
	t.set_meta("skippable", skippable)
	_live.append(t)
	t.finished.connect(func() -> void: _live.erase(t))
	return t


## 돌고 있는 연출을 모두 끝 값으로 보낸다(콜백도 그때 불린다).
static func finish_all() -> void:
	for t: Tween in _live.duplicate():
		if t != null and t.is_valid() and t.is_running() and bool(t.get_meta("skippable", true)):
			t.custom_step(1000.0)
	_live = _live.filter(func(t: Tween) -> bool: return t != null and t.is_valid() and t.is_running())


static func busy() -> bool:
	for t: Tween in _live:
		if t != null and t.is_valid() and t.is_running():
			return true
	return false


## 게임을 끝낼 때 부른다(지워진 노드를 붙잡지 않도록).
static func clear() -> void:
	_live.clear()
	fx_layer = null


## from에서 to까지 숫자를 센다. apply(값: float)가 글을 바꾼다. 연출을 끄면 바로 끝 값.
static func count(node: Node, slot: String, from: float, to: float, sec: float, apply: Callable) -> void:
	if not moving() or is_equal_approx(from, to) or not node.is_inside_tree():
		if node.has_meta("motion_" + slot):
			var old: Tween = node.get_meta("motion_" + slot)
			if old != null and old.is_valid():
				old.kill()
		apply.call(to)
		return
	var t := tween_for(node, slot)
	t.tween_method(apply, from, to, sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## 큰 돈은 세는 동안 만 원 단위로 끊어 글자 폭이 덜 떨리게 한다.
static func money_step(v: float, to: int) -> int:
	if to % 10000 == 0 and absf(v - to) >= 1.0:
		return int(round(v / 10000.0)) * 10000
	return int(round(v))


## 칸(anchor) 오른쪽 위에 변화량 글을 띄웠다가 위로 사라지게 한다.
## below_y >= 0이면 그 높이(상단 막대 아래 전용 줄)에서 시작해 아래로 조금 흘러내리며 사라진다(위 글자를 가리지 않게).
static func float_text(anchor: Control, text: String, color: Color, font_size: int, beside_left: bool = false, below_y: float = -1.0) -> void:
	if not on() or fx_layer == null or not is_instance_valid(fx_layer) or not anchor.is_visible_in_tree():
		return
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", UiKit.CARD)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(l)
	var r := anchor.get_global_rect()
	var sz := l.get_combined_minimum_size()
	# 화면 위쪽 칸이 많으니 칸 안쪽(또는 왼쪽 옆)에서 시작해 화면 밖으로 나가지 않게 한다.
	var x := r.position.x - sz.x - 4 if beside_left else r.end.x - sz.x - 6
	var y := r.get_center().y - sz.y / 2.0 if beside_left else r.position.y + 2
	var drift := -val("float_text", "rise_px")
	if below_y >= 0.0:
		x = r.end.x - sz.x if beside_left else r.position.x
		y = below_y + 4.0
		drift = val("float_text", "rise_px") * 0.4
	l.position = Vector2(clampf(x, 0, fx_layer.size.x - sz.x), maxf(y, 2.0))
	l.set_meta("float", true)
	var t := tween_for(l, "float")
	t.set_parallel(true)
	t.tween_property(l, "position:y", l.position.y + (0.0 if reduced else drift), val("float_text", "sec")).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(l, "modulate:a", 0.0, val("float_text", "sec")).set_delay(val("float_text", "sec") * 0.4)
	t.chain().tween_callback(l.queue_free)


## 떠 있는 변화량 글을 모두 걷는다(정산처럼 다른 화면이 덮일 때).
static func clear_floats() -> void:
	if fx_layer == null or not is_instance_valid(fx_layer):
		return
	for c: Node in fx_layer.get_children():
		if c.has_meta("float"):
			c.queue_free()


## 칸을 잠깐 키웠다 돌린다(날짜가 넘어갈 때, 목표를 이뤘을 때).
static func pop(c: Control, scale_to: float) -> void:
	if not moving() or not c.is_inside_tree():
		return
	c.pivot_offset = c.size / 2.0
	var t := tween_for(c, "pop")
	t.tween_property(c, "scale", Vector2.ONE * scale_to, 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_IN_OUT)


## 서서히 나타나기(컨테이너 안 칸에도 쓸 수 있다).
static func fade_in(c: Control, sec: float) -> void:
	if not moving() or not c.is_inside_tree():
		c.modulate.a = 1.0
		return
	c.modulate.a = 0.0
	var t := tween_for(c, "fade")
	t.tween_property(c, "modulate:a", 1.0, sec).set_ease(Tween.EASE_OUT)


## 단추 누름: 0.97배로 눌렸다 돌아온다. 색은 눌림 바탕(UiKit)이 한 단계 진하게 바꾼다.
static func hook_press(b: Button) -> void:
	b.button_down.connect(func() -> void: _press_scale(b, val("press", "scale"), val("press", "down_sec")))
	b.button_up.connect(func() -> void: _press_scale(b, 1.0, val("press", "up_sec")))


static func _press_scale(b: Button, s: float, sec: float) -> void:
	if not moving() or not b.is_inside_tree():
		b.scale = Vector2.ONE
		return
	b.pivot_offset = b.size / 2.0
	var t := tween_for(b, "press")
	t.tween_property(b, "scale", Vector2.ONE * s, sec).set_ease(Tween.EASE_OUT)


## 화면 가득 앵커로 놓인 칸을 옮긴다. position을 바꾸면 앵커 여백이 틀어지므로 양쪽 여백(offset)을 같이 민다.
static func _set_shift(c: Control, vertical: bool, d: float) -> void:
	if vertical:
		c.offset_top = d
		c.offset_bottom = d
	else:
		c.offset_left = d
		c.offset_right = d


static func _tween_shift(t: Tween, c: Control, vertical: bool, d: float, sec: float, ease: int) -> void:
	for prop: String in (["offset_top", "offset_bottom"] if vertical else ["offset_left", "offset_right"]):
		t.tween_property(c, prop, d, sec).set_ease(ease).set_trans(Tween.TRANS_CUBIC)


## 덮는 장(Page)이 들어온다: 살짝 오른쪽에서 밀려오며 나타남.
static func page_in(c: Control) -> void:
	_set_shift(c, false, 0.0)
	c.modulate.a = 1.0
	if not moving():
		return
	var sec := val("page", "sec")
	_set_shift(c, false, val("page", "slide_px"))
	c.modulate.a = 0.0
	var t := tween_for(c, "move", false)
	t.set_parallel(true)
	_tween_shift(t, c, false, 0.0, sec, Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, sec)


static func page_out(c: Control, done: Callable) -> void:
	if not moving() or not c.is_inside_tree():
		done.call()
		return
	var sec := val("page", "sec")
	var t := tween_for(c, "move")
	t.set_parallel(true)
	_tween_shift(t, c, false, val("page", "slide_px"), sec, Tween.EASE_IN)
	t.tween_property(c, "modulate:a", 0.0, sec)
	t.chain().tween_callback(func() -> void:
		_set_shift(c, false, 0.0)
		c.modulate.a = 1.0
		done.call())


## 아래에서 올라오는 창: dim은 서서히 깔리고 mover(화면 가득한 칸)는 아래에서 올라온다.
static func sheet_in(dim: Control, mover: Control) -> void:
	dim.modulate.a = 1.0
	_set_shift(mover, true, 0.0)
	if not moving():
		return
	var sec := val("sheet", "sec")
	var d := mover.get_viewport_rect().size.y * val("sheet", "slide_ratio")
	dim.modulate.a = 0.0
	_set_shift(mover, true, d)
	var t := tween_for(mover, "move", false)
	t.set_parallel(true)
	_tween_shift(t, mover, true, 0.0, sec, Tween.EASE_OUT)
	t.tween_property(dim, "modulate:a", 1.0, sec)


static func sheet_out(dim: Control, mover: Control, done: Callable) -> void:
	if not moving() or not mover.is_inside_tree():
		done.call()
		return
	var sec := val("sheet", "sec")
	var t := tween_for(mover, "move")
	t.set_parallel(true)
	_tween_shift(t, mover, true, mover.get_viewport_rect().size.y * val("sheet", "slide_ratio"), sec, Tween.EASE_IN)
	t.tween_property(dim, "modulate:a", 0.0, sec)
	t.chain().tween_callback(done)


## 웹 휴대폰에서만 짧게 진동한다. 지원하지 않으면 조용히 넘어간다.
static func vibrate(ms: int) -> void:
	if not on() or not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("try{if(navigator.vibrate){navigator.vibrate(%d)}}catch(e){}" % ms, true)


## 짧게 좌우로 흔든다(막힌 칸을 눌렀을 때). 처음 자리를 기억해 두고 끝나면 그 자리로 돌린다(고도 규칙 297).
static func shake(c: Control) -> void:
	if not moving() or not c.is_inside_tree():
		return
	if not c.has_meta("shake_x"):
		c.set_meta("shake_x", c.position.x)
	var x0: float = c.get_meta("shake_x")
	var px := val("shake", "px")
	var n := maxi(1, int(val("shake", "times")))
	var step := val("shake", "sec") / float(n * 2)
	var t := tween_for(c, "shake")
	for i in n:
		var k := 1.0 - float(i) / n
		t.tween_property(c, "position:x", x0 + px * k, step)
		t.tween_property(c, "position:x", x0 - px * k, step)
	t.tween_property(c, "position:x", x0, step)
	t.tween_callback(func() -> void: c.remove_meta("shake_x"))


## 잠깐 밝아졌다 돌아온다(돈이 들어온 순간). 한 번만 번쩍인다.
static func flash(c: Control) -> void:
	if not moving() or not c.is_inside_tree():
		return
	var s := val("flash", "strength")
	c.modulate = Color(s, s, s, c.modulate.a)
	var t := tween_for(c, "flash")
	t.tween_property(c, "modulate", Color(1, 1, 1, c.modulate.a), val("flash", "sec")).set_ease(Tween.EASE_OUT)
