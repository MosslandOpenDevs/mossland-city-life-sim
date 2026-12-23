class_name Toast
extends PanelContainer
## 한 줄 알림(행동 결과, 말풍선 대본, 못 하는 까닭). 2026-12-16 UI 점검 회의 1-2: 늘 한 자리 — 장소 칩 바로 아래,
## 왼쪽 여백 16부터 오른쪽 줄 왼쪽 끝까지. 동시에 둘까지(둘째는 첫째 아래), 그 뒤에 온 것은 줄 서서 차례로.
## 판의 [‹][✕]·금빛 단추는 시트 안이라 이 자리와 겹치지 않는다. 숫자는 여기가 아니라 일어난 자리에서 튄다(Juice.money_pop).
## 지도가 열려 있으면 토스트 대신 지도 시트가 말한다(sink).

const HOLD_SEC := 2.2
const QUEUED_HOLD_SEC := 1.4
const MAX_SHOWN := 2

static var host: Control = null
static var top_y := 0.0        # 첫 줄의 윗변(장소 칩 아래, main이 정함)
static var right_x := 0.0      # 오른쪽 끝(오른쪽 줄 왼쪽 끝, 0이면 화면 폭 − 16)
static var sink: Callable = Callable()   # 비어 있지 않으면 글을 여기로(지도 시트)
static var avoid: Callable = Callable()  # 가리면 안 되는 자리(홈 금빛 말풍선, 화면 좌표 Rect2). 겹치면 그 줄은 줄 서서 기다린다
static var _shown: Array = []
static var _queue: Array = []
static var _current: Toast = null   # 옛 시험과 맞추려고: 지금 보이는 첫 줄


## 말풍선 대본 장면(display toast): 줄을 모아 한 번에 보인다. 장면 끝 효과까지 돈다(흐름은 막지 않음).
static func play_scene(id: String) -> void:
	var r := DialogueRunner.new(Game)
	if not r.begin(id):
		return
	var lines: Array = []
	var who := ""
	var step := r.next_step()
	while str(step.get("kind", "")) == "line":
		lines.append(str(step["text"]))
		who = str(step["who"]) if who == "" else who
		step = r.next_step()
	r.stop()
	show_text("\n".join(PackedStringArray(lines)), who)


## 토스트 두 줄이 차지하는 아래 끝(화면 좌표). 홈 금빛 말풍선은 이보다 아래에 둔다.
static func zone_bottom() -> float:
	return top_y + float(UiStyle.num("toast_h") * MAX_SHOWN + UiStyle.num("toast_gap"))


static func clear() -> void:
	_queue.clear()
	for t in _shown:
		if is_instance_valid(t):
			(t as Node).queue_free()
	_shown.clear()
	_current = null


static func show_text(text: String, who: String = "") -> void:
	if text == "":
		return
	if sink.is_valid():
		sink.call(text)
		return
	if host == null:
		return
	_shown = _shown.filter(func(t: Variant) -> bool: return is_instance_valid(t) and not (t as Node).is_queued_for_deletion())
	if _shown.size() >= MAX_SHOWN:
		_queue.append([text, who])
		return
	var t := Toast.new()
	var sb := UiStyle.box(Color(UiStyle.color("card_hi"), 0.96), Color.TRANSPARENT, UiStyle.num("toast_h") / 2, 0, 18)   # 참고 토스트: 높이 50, 글자 22
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	t.add_theme_stylebox_override("panel", sb)   # 알림은 맨 위 층
	t.custom_minimum_size = Vector2(0, UiStyle.num("toast_h"))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(row)
	var x0 := 16.0
	var x1 := right_x if right_x > 0.0 else host.size.x - 16.0
	var text_w := x1 - x0 - 36.0
	if who != "" and who != "me" and who != "system" and who != "narration":
		row.add_child(UiStyle.face(who, 40))
		text_w -= 48.0
	var l := UiStyle.label(UiStyle.wrap_even(text, null, UiStyle.fsize("small"), text_w), "small", "text")
	var nat := 0.0   # 글 길이만큼만(참고 토스트: 가운데 작은 알약). 주민 얼굴을 덜 가린다
	for ln in l.text.split("\n"):
		nat = maxf(nat, UiStyle.theme().default_font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.fsize("small")).x)
	l.custom_minimum_size = Vector2(minf(text_w, nat + 6.0), 0)   # 글 너비를 먼저 정해야 줄바꿈 높이가 맞다
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	host.add_child(t)
	t.reset_size()
	var y := top_y
	var others := _shown.duplicate()
	others.sort_custom(func(a: Variant, b: Variant) -> bool: return (a as Control).position.y < (b as Control).position.y)
	for s in others:   # 빈 줄 중 가장 위(둘째 줄은 첫째 아래)
		var r := Rect2((s as Control).position, (s as Control).size)
		if y < r.end.y and y + t.size.y > r.position.y:
			y = r.end.y + float(UiStyle.num("toast_gap"))
	t.position = Vector2(x0, y)
	if avoid.is_valid() and not _shown.is_empty():   # 말풍선을 덮을 자리면 앞 줄이 사라질 때까지 기다림
		var av: Rect2 = avoid.call()
		if av.size.x > 0.0 and av.intersects(Rect2(host.global_position + t.position, t.size)):
			host.remove_child(t)
			t.queue_free()
			_queue.push_front([text, who])
			return
	_shown.append(t)
	if _current == null or not is_instance_valid(_current):
		_current = t
	Juice.fade_in(t, 0.15)
	var tw := t.create_tween()
	tw.tween_interval(QUEUED_HOLD_SEC if not _queue.is_empty() else HOLD_SEC)
	tw.tween_property(t, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		_shown.erase(t)
		t.queue_free()
		if _current == t:
			_current = _shown[0] if not _shown.is_empty() else null
		if not _queue.is_empty():
			var nx: Array = _queue.pop_front()
			show_text(str(nx[0]), str(nx[1])))
