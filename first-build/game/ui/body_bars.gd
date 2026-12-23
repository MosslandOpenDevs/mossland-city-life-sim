class_name BodyBars
extends HBoxContainer
## 얇은 몸 줄(17 4번): 체력·배고픔·스트레스 막대 셋. 값이 바뀌면 0.3초 동안 부드럽게, 줄어든 몫은 잠깐 옅게 남는다.
## 위험(체력 20 아래, 배고픔 70, 스트레스 70)은 테두리를 옅은 빨강으로(숨쉬기 움직임 없음).

const KEYS := ["energy", "hunger", "stress"]

var compact := false         # 위 띠 둘째 줄: 이름·막대·수를 한 줄로(상자 없음). 붙이기 전에 정한다
var _bars: Dictionary = {}   # key -> {bar, ghost, label, num, box, track, v}


func _ready() -> void:
	add_theme_constant_override("separation", 18 if compact else 10)
	custom_minimum_size = Vector2(0, 40 if compact else UiStyle.num("body_h"))
	for k in KEYS:
		var box: Control
		var line: BoxContainer
		if compact:
			line = HBoxContainer.new()
			line.add_theme_constant_override("separation", 8)
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box = line
		else:
			var panel := PanelContainer.new()
			panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("card"), Color.TRANSPARENT, 12, 0, 8))
			line = VBoxContainer.new()
			line.add_theme_constant_override("separation", 4)
			panel.add_child(line)
			box = panel
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := UiStyle.label("", "small", "muted" if compact else "text")
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic: Texture2D = null   # 위 띠도 아이콘 대신 글자 이름("체력 ▮▮▮ 74", 2026-12-16 UI 점검 회의: 아이콘이 다른 단추와 닮음)
		if ic != null:
			var tr := TextureRect.new()
			tr.texture = ic
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(34, 34)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(tr)
			l.visible = false
		line.add_child(l)
		var track := Control.new()
		track.custom_minimum_size = Vector2(0, 10)
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if compact:
			track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(track)
		var bg := ColorRect.new()
		bg.color = UiStyle.color("track")
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(bg)
		var ghost := ColorRect.new()
		ghost.color = Color(UiStyle.color(k), 0.35)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(ghost)
		var bar := ColorRect.new()
		bar.color = UiStyle.color(k)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(bar)
		var n: Label = null
		if compact:
			n = UiStyle.label("", "small", "text", true)
			n.autowrap_mode = TextServer.AUTOWRAP_OFF
			n.custom_minimum_size = Vector2(36, 0)
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(n)
		add_child(box)
		_bars[k] = {"bar": bar, "ghost": ghost, "label": l, "num": n, "box": box, "track": track, "v": -1.0}


func refresh(animate: bool = true) -> void:
	var st: Dictionary = Game.state
	if st.is_empty():
		return
	var e := Rules.energy_now(st, Clock.now())
	var vals := {"energy": e / Rules.energy_max(st), "hunger": float(st.get("hunger", 0)) / 100.0, "stress": float(st.get("stress", 0)) / 100.0}
	var nums := {"energy": int(floor(e + 0.001)), "hunger": int(st.get("hunger", 0)), "stress": int(st.get("stress", 0))}
	for k in KEYS:
		var d: Dictionary = _bars[k]
		var bad := danger(k, nums[k])
		if compact:
			(d["label"] as Label).text = Data.text("body." + k) if (d["label"] as Label).visible else ""
			(d["num"] as Label).text = str(nums[k])
			(d["num"] as Label).add_theme_color_override("font_color", UiStyle.color("hunger" if k == "hunger" else "warn") if bad else UiStyle.color("text"))   # 배고픔 숫자는 주황(빨강 아님)
		else:
			(d["label"] as Label).text = "%s %d" % [Data.text("body." + k), nums[k]]
			(d["box"] as PanelContainer).add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("card"), Color(UiStyle.color("warn"), 0.55), 12, 2 if bad else 0, 8))
		_apply_bar(d, clampf(float(vals[k]), 0.0, 1.0), animate)


## 막대가 경계를 넘었나(체력 20 아래, 배고픔 70, 스트레스 70). 아래 바 글자 색도 이것을 쓴다.
static func danger(k: String, v: int) -> bool:
	var b := Rules.body()
	match k:
		"energy":
			return v < int(b.get("low_energy_hint", 20))
		"hunger":
			return v >= int(b.get("hungry", 70))
		"stress":
			return v >= int(b.get("high_stress", 70))
	return false


func _apply_bar(d: Dictionary, v: float, animate: bool) -> void:
	var track: Control = d["track"]
	var w := track.size.x
	var bar: ColorRect = d["bar"]
	var ghost: ColorRect = d["ghost"]
	bar.size.y = track.size.y
	ghost.size.y = track.size.y
	var old := float(d["v"])
	d["v"] = v
	if old < 0.0 or not animate or Juice.reduce_motion or w <= 0.0:
		bar.size.x = w * v
		ghost.size.x = w * v
		return
	if is_equal_approx(old, v):
		bar.size.x = w * v
		ghost.size.x = maxf(ghost.size.x, w * v)
		return
	var t := bar.create_tween()
	t.tween_property(bar, "size:x", w * v, Juice.cfg("bar_sec", 0.3)).set_ease(Tween.EASE_OUT)
	var g := ghost.create_tween()
	if v < old:
		g.tween_interval(Juice.cfg("bar_ghost_hold_sec", 0.4))
	g.tween_property(ghost, "size:x", w * v, Juice.cfg("bar_sec", 0.3))

