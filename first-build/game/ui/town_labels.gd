class_name TownLabels
extends RefCounted
## 동네 지도 이름표(MapView에서 떼어 냄): 닫힌 곳 흐린 이름표, 겹치지 않게 엇갈리기.


## 닫힌 곳: 이름 없는 작은 자물쇠 동그라미(지름 map_lock 36, 바탕 page 60%). 이름과 "아직 문을 안 열었어요"는 누르면 아래 칸에.
static func closed_pill(n: Dictionary) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := float(UiStyle.num("map_lock"))
	pill.add_theme_stylebox_override("panel", UiStyle.box(Color(UiStyle.color("page"), 0.6), Color.TRANSPARENT, 999, 0, 0))
	pill.custom_minimum_size = Vector2(d, d)
	var ic := TextureRect.new()
	ic.texture = UiStyle.icon("lock")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(d, d)
	ic.modulate = UiStyle.color("gold")
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(ic)
	pill.set_meta("node", n)
	pill.set_meta("label", true)
	pill.set_meta("closed", true)
	pill.set_meta("aname", Data.text("h2.map_locked_name") + ": " + str(n.get("name", "")))
	return pill


## 동네 지도: 가까운 상가 줄의 이름표가 겹치지 않게 엇갈린다. 열린 곳 먼저, 닫힌 곳 나중.
## 자리 후보는 정한 쪽(places.json label, 기본 아래) -> 반대쪽 -> 좌우로 조금씩. 다른 이름표·핀과 안 겹치는 첫 자리.
const NUDGES := [Vector2(0, 0), Vector2(0, 44), Vector2(0, -44), Vector2(-30, 0), Vector2(30, 0), Vector2(-30, 44), Vector2(30, 44),
	Vector2(-30, -44), Vector2(30, -44), Vector2(-60, 0), Vector2(60, 0)]   # 겹치면 이름표 한 줄(44)만큼 위아래 먼저, 옆은 조금


static func _rank(c: Node) -> int:
	if c.has_meta("closed"):
		return 2
	return 0 if bool((c.get_meta("node") as Dictionary).get("here", false)) else 1


static func spread(view: Control, at: Dictionary, pin_size: Vector2, lo: float, hi: float) -> void:
	var labels: Array = view.get_children().filter(func(c: Node) -> bool: return c.has_meta("label"))
	labels.sort_custom(func(a: Node, b: Node) -> bool: return _rank(a) < _rank(b))   # 지금 여기 -> 열린 곳 -> 자물쇠 차례로 자리를 잡음
	var taken: Array = []
	for c in view.get_children():
		if c.has_meta("spin"):
			taken.append((c as Control).get_rect().grow(2))
	for c in labels:
		var cc := c as Control
		var n: Dictionary = c.get_meta("node")
		var at_p: Vector2 = at.get(str(n["id"]), Vector2.ZERO)
		var mid := -cc.size.y * 0.5   # 가운데가 장소 자리(건물 입구 앞). 겹치면 조금씩 옆·위아래로만
		var best := cc.position
		var best_hits := 999
		for off in NUDGES:   # 가까운 자리부터(위아래 먼저: 상가 줄은 옆으로 길다)
			var x := clampf(at_p.x - cc.size.x * 0.5 + float(off.x), lo, maxf(hi - cc.size.x, lo))
			var r := Rect2(Vector2(x, at_p.y + mid + float(off.y)), cc.size)
			var hits := taken.filter(func(t: Rect2) -> bool: return t.intersects(r.grow(3))).size()
			if hits < best_hits:
				best_hits = hits
				best = r.position
			if hits == 0:
				break
		cc.position = best
		taken.append(Rect2(best, cc.size))
