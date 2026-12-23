class_name Juice
extends RefCounted
## 손맛(16_큰줄기_첫판.md 12번). 수치는 data/ui/juice.json. "0.1~0.6초, 한 번에 하나만, 흔들림은 큰 일에만."
## 움직임 줄이기가 켜지면 흔들림·튕김을 빼고 바로 바뀐다.

static var reduce_motion := false


static func cfg(key: String, fallback: float = 0.0) -> float:
	return float(Data.dict("ui/juice").get(key, fallback))


static func cfg_list(key: String) -> Array:
	var v: Variant = Data.dict("ui/juice").get(key, [])
	return v if v is Array else []


## 단추 누름: 0.96으로 눌렸다가 1.0으로(넘침 없음, 2026-12-16 UI 점검 회의). 누름 소리.
## 2026-12-17 사용자 "누르면 이상한 효과": press_scale 1.0이면 크기 움직임 없이 소리만(눌림은 바탕이 한 단 어두워지는 것뿐).
static func press(b: BaseButton) -> void:
	if cfg("press_scale", 1.0) >= 0.999:
		b.pressed.connect(func() -> void: Sfx.play("tap"))
		return
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		if not reduce_motion:
			var t := b.create_tween()
			t.tween_property(b, "scale", Vector2.ONE * cfg("press_scale", 0.96), cfg("press_sec", 0.12) * 0.5))
	b.button_up.connect(func() -> void:
		if reduce_motion:
			b.scale = Vector2.ONE
			return
		var t := b.create_tween()
		t.tween_property(b, "scale", Vector2.ONE, cfg("press_sec", 0.12) * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC))
	b.pressed.connect(func() -> void: Sfx.play("tap"))


## 잠긴 단추: 좌우로 살짝 흔들고 실패 소리.
static func deny(c: Control) -> void:
	Sfx.play("fail")
	if reduce_motion:
		return
	var px := cfg("locked_shake_px", 3)
	# 흔드는 중에 또 누르면 흔들린 자리를 새 기준으로 잡아 칸이 조금씩 옆으로 밀렸다(2026-12-16 위치 시험) → 처음 자리를 기억
	if c.has_meta("deny_tw") and (c.get_meta("deny_tw") as Tween).is_valid():
		(c.get_meta("deny_tw") as Tween).kill()
	var x: float = c.get_meta("deny_x", c.position.x)
	c.set_meta("deny_x", x)
	c.position.x = x
	var t := c.create_tween()
	c.set_meta("deny_tw", t)
	for d in [px, -px, px * 0.5, 0.0]:
		t.tween_property(c, "position:x", x + float(d), 0.04)
	t.tween_callback(func() -> void: c.remove_meta("deny_x"))


## 숫자가 바뀐 끝: 크기는 그대로, 투명도만 한 번 깜박(2026-12-16 UI 점검 회의: 튕김 -> 투명도).
static func bounce(c: Control, _k: float = -1.0) -> void:
	flash(c)


static func flash(c: CanvasItem) -> void:
	if reduce_motion:
		return
	var t := c.create_tween()
	t.tween_property(c, "modulate:a", 0.45, 0.08)
	t.tween_property(c, "modulate:a", 1.0, 0.16)


## 세어 오르기: setter(int)를 from에서 to까지 sec 동안 부른다. 돌려준 트윈은 다음 줄에서 kill한다.
## step: 세는 중 값을 이 단위로 맞춤(돈은 Fmt.money_step: 끝값이 "4만 6천"이면 세는 중에도 천 단위라 "4만 6,021"이 안 나옴).
static func count(owner: Node, from: int, to: int, sec: float, setter: Callable, step: int = 1) -> Tween:
	var t := owner.create_tween()
	if reduce_motion or from == to:
		setter.call(to)
		t.tween_interval(0.01)   # 빈 트윈은 고도가 오류를 낸다
		return t
	var st := maxi(1, step)
	t.tween_method(func(v: float) -> void: setter.call(int(round(v / float(st))) * st), float(from), float(to), sec).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	return t


## 그 자리에서 떠오르는 글("+4만"). 0.8초 동안 올라가며 사라진다.
static func float_text(parent: Control, text: String, at: Vector2, color: Color, size: int = 34, rise: float = -1.0) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_font_override("font", UiStyle.bold())
	l.add_theme_color_override("font_color", color)
	if rise != 0.0:   # 단추 안에서 튀는 글(rise 0)은 테두리 없이
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	l.position = at - Vector2(l.get_minimum_size().x * 0.5, 0)
	var t := l.create_tween()
	var sec := cfg("money_float_sec", 0.8)
	t.set_parallel(true)
	t.tween_property(l, "position:y", l.position.y - (cfg("money_float_rise", 90) if rise < 0.0 else rise), sec).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(l, "modulate:a", 0.0, sec * 0.4).set_delay(sec * 0.6)
	t.chain().tween_callback(l.queue_free)


## 큰 일에만: 화면 흔들림.
static func shake(c: Control) -> void:
	if reduce_motion:
		return
	var px := cfg("shake_px", 3)
	if c.has_meta("shake_tw") and (c.get_meta("shake_tw") as Tween).is_valid():
		(c.get_meta("shake_tw") as Tween).kill()
	var base: Vector2 = c.get_meta("shake_base", c.position)   # 겹쳐 흔들어도 제자리로
	c.set_meta("shake_base", base)
	var t := c.create_tween()
	c.set_meta("shake_tw", t)
	var steps := 6
	for i in steps:
		t.tween_property(c, "position", base + Vector2(randf_range(-px, px), randf_range(-px, px)), cfg("shake_sec", 0.2) / steps)
	t.tween_property(c, "position", base, 0.03)
	t.tween_callback(func() -> void: c.remove_meta("shake_base"))


static func fade_in(c: CanvasItem, sec: float = 0.2) -> void:
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.01 if reduce_motion else sec)


## 나타남(사건 카드, 서류): 크기 고정, 투명도 + 아래에서 card_rise_px 올라오기, 감속(넘침 없음). from은 옛 호출과 맞추려고 남김.
static func pop_in(c: Control, _from: float = 0.9, sec: float = 0.25) -> void:
	c.modulate.a = 0.0
	if reduce_motion:
		c.modulate.a = 1.0
		return
	var y := c.position.y
	c.position.y = y + cfg("card_rise_px", 24)
	var t := c.create_tween().set_parallel(true)
	t.tween_property(c, "position:y", y, sec).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(c, "modulate:a", 1.0, sec * 0.8)


## 돈 튀는 숫자(금빛은 들어올 때만, 나갈 때는 흰 글자). 크기가 바뀌는 움직임은 이것과 단추 눌림뿐(2026-12-16 UI 점검 회의).
static func money_pop(parent: Control, delta: int, at: Vector2) -> void:
	if delta == 0:
		return
	var c := UiStyle.color("gold") if delta > 0 else UiStyle.color("text")
	float_text(parent, ("+" if delta > 0 else Fmt.MINUS) + UiStyle.short_money(absi(delta)), at, c, UiStyle.fsize("pop"))
