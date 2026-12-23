class_name MapView
extends Control
## 지도 그림 한 장과 그 위 표시(2026-12-16 다시 짬, 근거 기획/조사/그림자료_지도.md·그림자료_넓은세계.md).
## 크기와 자리는 MapScreen이 정한다. 구역 자리는 0~1(그림 기준, places.json map_zones의 zones). 이름 없는 동네(areas)는 누름 칸만.
## 열린 구역: 핀 바로 아래 이름표(단색 알약, 글자 map_label 26 이상, 고른 곳은 금빛). 지금 여기: 초록 핀 + "지금 여기 · 이름".
## 집: 원 받침 위 열쇠. 안 열린 구역·동네: 덮개 없이 그림 그대로(이름 없음), 누르면 그 자리에 자물쇠가 잠깐 + "아직 길이 없어요".
## 누르기(2026-12-16 디렉터, 조사 art-research-map-tapping.md 1안): 단추 없이 MapScreen이 뗄 때 tap(자리)을 부른다.
## 열린 구역은 핀+이름표를 중심으로 반지름 HIT_R 안(이름표 위는 늘)을 누르면 0.1초 눌림(1.15배) 뒤 picked(구역).
## 겹치면 가장 가까운 곳. 열린 구역 핀은 고정 크기로 위아래로만 천천히 뜬다(6픽셀, 1.2초). 이동할 때 slide_to(구역): 핀이 길(map_links)을 따라 0.4초.

signal picked(id: String)
signal locked(id: String)   # 안 열린 곳을 누름(지도 시트에 자물쇠 한 줄)
signal face_picked(who: String)   # 주민 얼굴 동그라미(인물 카드)

const HIT := Vector2(180, 180)     # 구역 누름 칸 크기(반지름 HIT_R 원을 감싸는 상자, 최소 96×96)
const HIT_R := 90.0                # 누름 반지름(화면 픽셀)
const BOB_PX := 6.0                # 핀 뜨는 높이
const BOB_SEC := 1.2
const LABEL_DY := 56.0             # 이름표: 구역 중심에서 아래로(화면 픽셀, 구역마다 map_label_dy)
const HOME_AT := Vector2(64, -40)  # 집 표시: 구역 중심에서(화면 픽셀)
const SLIDE_SEC := 0.6
var view_left := 0.0               # 처음 보이는 칸의 왼쪽·오른쪽(이 안으로 이름표를 당김)
var view_right := 0.0
var _data: Dictionary = {}
var _art: TextureRect
var _pin: Control                  # 지금 여기 핀(초록)
var _pins: Array = []              # 열린 구역 핀(지금 여기 포함), 위아래로 뜸
var _bob_t := 0.0
var still := false                 # 이동 중: 핀이 뜨지 않고 누름 튐도 없음
var _at := {}                      # 구역 -> 이 지도 안 좌표
var _cloud_layer: Control
var _clouds_made := false
var _clouds: Array = []            # [{cloud, v}] 지도 위를 곧게 흐르는 구름(사용자 2026-12-16)


## data: {nodes: [{id, pos, name, open, here, sel, home, label_dy}], links: [[a, b]], art}
func setup(data: Dictionary) -> void:
	_data = data
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true   # 구름이 지도 그림 밖(도시 지도 통짜일 때 좌우 빈 곳)으로 나가지 않게
	resized.connect(_place)


## 그림 크기(그림이 없으면 1080×1080).
func tex_size() -> Vector2:
	var t := UiStyle.tex(str(_data.get("art", "")))
	return t.get_size() if t != null else Vector2(1080, 1080)


func _ready() -> void:
	var t := UiStyle.tex(str(_data.get("art", "")))
	if t != null:
		_art = TextureRect.new()
		_art.texture = t
		_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_art.stretch_mode = TextureRect.STRETCH_SCALE
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_art)
	for n in _data.get("nodes", []):
		_make_node(n)
	_cloud_layer = Control.new()   # 구름 층: 그림 위, 이름표·집·핀 아래(구름은 크기를 안 뒤에 _place에서 만든다)
	_cloud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cloud_layer)
	for c in get_children():   # 구름 위로 이름표·집 표시(가리지 않게)
		if c.has_meta("label") or c.has_meta("home") or c.has_meta("spin"):
			move_child(c, -1)
	_pin = Control.new()
	_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin.size = Vector2(48, 64)
	_pin.draw.connect(_draw_pin)
	_pin.visible = false
	add_child(_pin)
	_pins.append(_pin)
	set_process(not Juice.reduce_motion)
	_place()


## 구름: places.json map_clouds 그림(없으면 건너뜀). 지도 세로 330마다 하나(한 화면에 1~3개 보임), 70~85% 불투명, 그림자 없음(2026-12-17 사용자 「게임 안 모든 그림자 삭제」).
## 한 방향으로 곧게만(크기 변화·회전 없음), 화면 폭 720을 40~90초에 지남. 누름을 막지 않음. 움직임 줄이기면 멈춤.
func _make_clouds() -> void:
	_clouds_made = true
	var texs: Array = []
	for p in _data.get("clouds", []):
		var t := UiStyle.tex(str(p))
		if t != null:
			texs.append(t)
	if texs.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261216   # 늘 같은 자리에서 시작(열 때마다 달라 보이지 않게)
	var n := clampi(int(round(size.y / 330.0)), 3, 9)   # 지도 넓이에 맞춰(세로 2304면 7개), 한 화면에 1~3개 보이게
	for i in n:
		var t: Texture2D = texs[i % texs.size()]
		var w := rng.randf_range(300.0, 440.0) * size.x / 1296.0   # 지도 배율을 따라감(1296 = 예전 map_scale 0.6일 때 폭)
		var sz := Vector2(w, w * t.get_size().y / t.get_size().x)
		rng.randf_range(0.3, 0.4)   # (옛 구름 그림자 자리: 난수 차례를 지켜 구름 자리가 그대로)
		var cl := _cloud_rect(t, sz, Color(1, 1, 1, rng.randf_range(0.7, 0.85)))   # 그림이 불투명이라 70~85%로
		_clouds.append({"cloud": cl, "v": 720.0 / rng.randf_range(40.0, 90.0),
			"x": rng.randf(), "y": (float(i) + rng.randf_range(0.15, 0.85)) / float(n)})
	set_process(not Juice.reduce_motion)


func _cloud_rect(t: Texture2D, sz: Vector2, col: Color) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = sz
	r.modulate = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_meta("cloud_part", true)
	_cloud_layer.add_child(r)
	return r


func _place_clouds() -> void:
	for c in _clouds:
		var cl: TextureRect = c["cloud"]
		var span := size.x + cl.size.x
		var x := fposmod(float(c["x"]) * span, span) - cl.size.x
		cl.position = Vector2(x, float(c["y"]) * size.y - cl.size.y * 0.5)


func _process(delta: float) -> void:
	_bob_t += delta
	for pn in _pins:
		(pn as Control).queue_redraw()
	if _clouds.is_empty() or size.x <= 0.0:
		return
	for c in _clouds:
		var span := size.x + (c["cloud"] as TextureRect).size.x
		c["x"] = float(c["x"]) + float(c["v"]) * delta / span
	_place_clouds()


## 안 열린 곳을 누르면: 작은 자물쇠가 떴다가 사라진다(크기 변화 없이 살짝 떠오르며 흐려짐).
func _flash_lock(at: Vector2) -> void:
	var l := TextureRect.new()
	l.texture = UiStyle.icon("lock")
	l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	l.size = Vector2(64, 64)
	l.position = at - l.size * 0.5
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	if Juice.reduce_motion:
		get_tree().create_timer(0.8).timeout.connect(l.queue_free)
		return
	var t := l.create_tween().set_parallel()
	t.tween_property(l, "position:y", l.position.y - 24.0, 0.8)
	t.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	t.chain().tween_callback(l.queue_free)


func _make_node(n: Dictionary) -> void:
	var town := bool(_data.get("town", false))
	if not bool(n.get("open", false)):   # 닫힌 곳: 이름 없이 작은 자물쇠 동그라미(누르면 아래 칸이 말함). 이름 없는 동네(area_)는 누름 칸만
		if town or not str(n.get("id", "")).begins_with("area_"):
			add_child(TownLabels.closed_pill(n))
		return
	var here := bool(n.get("here", false))
	var text := (str(n.get("name", "")) + " · " + Data.text("board.map_here_chip")) if here else str(n.get("name", ""))
	var pill := PanelContainer.new()   # 점 + 이름 어두운 알약(사용자 참고 마을 지도 UI)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(12, 12)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot)
	var l := UiStyle.label(text, "small", "text", true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(0, UiStyle.num("map_label_h"))
	row.add_child(l)
	pill.set_meta("node", n)
	pill.set_meta("label", true)
	add_child(pill)
	_paint(pill)
	var faces: Array = n.get("faces", [])
	for i in faces.size():   # 주민 얼굴 동그라미: 이름표 위에 모여 붙음(누르면 인물 카드)
		var who := str(faces[i])
		var ring := Panel.new()
		var sz := float(UiStyle.num("map_face"))
		ring.size = Vector2(sz, sz)
		ring.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("card_hi"), UiStyle.color("text") if here else UiStyle.color("page"), 999, 4 if here else 3))
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var f := UiStyle.face(who, int(sz) - 8)
		f.position = Vector2(4, 4)
		f.size = Vector2(sz - 8, sz - 8)
		ring.add_child(f)
		ring.set_meta("node", n)
		ring.set_meta("face", who)
		ring.set_meta("face_i", i)
		add_child(ring)


## 뗀 자리(이 지도 안 좌표)를 누름으로 처리한다. 무엇이든 맞았으면 true(빈 곳이면 false).
func tap(p: Vector2) -> bool:
	for c in get_children():   # 주민 얼굴 동그라미가 먼저
		if c.has_meta("face") and (c as Control).get_rect().grow(4).has_point(p):
			face_picked.emit(str(c.get_meta("face")))
			return true
	var best: Dictionary = {}
	var best_d := HIT_R
	for n in _data.get("nodes", []):
		var nd: Dictionary = n
		var d := _hit_dist(nd, p)
		if d <= best_d:
			best_d = d
			best = nd
	if best.is_empty():
		return false
	var id := str(best["id"])
	if not bool(best.get("open", false)) and not bool(_data.get("town", false)):
		_flash_lock(zone_pos(id))
		locked.emit(id)   # 토스트 대신 지도 시트가 말한다(2026-12-16 UI 점검 회의 1-2)
		return true
	for c in get_children():   # 눌림: 이름표·핀이 0.1초에 1.15배로 튀었다 돌아옴
		if c.has_meta("node") and str((c.get_meta("node") as Dictionary)["id"]) == id and (c.has_meta("label") or c.has_meta("spin")):
			_pop(c)
	if bool(best.get("here", false)) and not bool(_data.get("town", false)):   # 동네 지도의 지금 여기도 세부 카드(QA 2026-12-16 1번)
		_pop(_pin)
		return true
	Sfx.play("tap")
	await get_tree().create_timer(0.1).timeout
	picked.emit(id)
	return true


func _pop(c: Control) -> void:
	if Juice.reduce_motion or still:
		return
	Juice.flash(c)   # 크기 튐 없음(2026-12-16 UI 점검 회의: 크기 변화는 단추 눌림과 돈 숫자뿐)


## 누른 자리에서 그 구역까지(이름표 위면 0). 열린 곳은 핀·이름표 묶음 가운데, 안 열린 곳은 구역 점.
func _hit_dist(n: Dictionary, p: Vector2) -> float:
	var z := zone_pos(str(n["id"]))
	for c in get_children():   # 이름표·자물쇠 위면 늘 그곳(QA 6번: 도시 지도 자물쇠가 안 눌림)
		if c.has_meta("label") and c.get_meta("node") == n and (c as Control).get_rect().grow(12).has_point(p):
			return 0.0
	if not bool(n.get("open", false)) and not bool(_data.get("town", false)):
		return p.distance_to(z)
	var label_mid := z + Vector2(0, float(n.get("label_dy", LABEL_DY)) + 28.0)
	var top := z - Vector2(0, 40)
	return minf(p.distance_to((top + label_mid) * 0.5), minf(p.distance_to(top), p.distance_to(label_mid)))


## 이름표 색: 고른 곳 흰 바탕·어두운 글, 지금 여기 흰 테 3, 나머지 어두운 반투명(page 88%). 금빛은 아래 실행 단추 하나뿐.
func _paint(pill: PanelContainer) -> void:
	if pill.has_meta("closed"):
		return
	var n: Dictionary = pill.get_meta("node")
	var sel := bool(n.get("sel", false))
	var here := bool(n.get("here", false))
	var st := UiStyle.box(UiStyle.color("text") if sel else Color(UiStyle.color("page"), 0.88), UiStyle.color("text") if here else Color.TRANSPARENT, 999, 3 if here else 0, 0)
	st.content_margin_left = 16
	st.content_margin_right = 18
	pill.add_theme_stylebox_override("panel", st)
	var row: HBoxContainer = pill.get_child(0)
	(row.get_child(0) as Panel).add_theme_stylebox_override("panel", UiStyle.box(UiStyle.color("page") if sel else UiStyle.color("muted"), Color.TRANSPARENT, 999, 0))
	(row.get_child(1) as Label).add_theme_color_override("font_color", UiStyle.color("page") if sel else UiStyle.color("text"))


## 고른 구역을 바꾼다(지도를 다시 만들지 않음). 새로 고른 이름표는 살짝 튄다.
func set_sel(id: String) -> void:
	for c in get_children():
		if c.has_meta("label"):
			var n: Dictionary = c.get_meta("node")
			var was := bool(n.get("sel", false))
			n["sel"] = str(n["id"]) == id
			_paint(c)
	for pn in _pins:
		(pn as Control).queue_redraw()


## 이름표를 보이는 칸(vis, 이 지도 좌표) 안에 가둔다(화면 끝에서 "브…"처럼 잘리지 않게). 핀은 제자리, 이름표만 안쪽으로.
func keep_labels_in(vis: Rect2) -> void:
	for c in get_children():
		if not c.has_meta("label") or not c.has_meta("nat_x"):
			continue
		var cc := c as Control
		var nx := float(c.get_meta("nat_x"))
		cc.position.x = clampf(nx, vis.position.x + 16.0, maxf(vis.end.x - 16.0 - cc.size.x, vis.position.x + 16.0))


## 구역 이름표 자리(이 지도 좌표). 없으면 빈 Rect2.
func label_rect(id: String) -> Rect2:
	for c in get_children():
		if c.has_meta("label") and str((c.get_meta("node") as Dictionary)["id"]) == id:
			return (c as Control).get_rect()
	return Rect2()


func _label_of(n: Dictionary) -> Control:
	for c in get_children():
		if c.has_meta("label") and c.get_meta("node") == n:
			return c
	return null


func zone_pos(id: String) -> Vector2:
	return _at.get(id, size * 0.5)


func _place() -> void:
	if _pin == null:   # _ready 앞의 크기 바뀜
		return
	_at.clear()
	for n in _data.get("nodes", []):
		var p: Array = (n as Dictionary).get("pos", [0.5, 0.5])
		_at[str(n["id"])] = Vector2(float(p[0]) * size.x, float(p[1]) * size.y)
	var lo := view_left + 12.0
	var hi := (view_right if view_right > view_left else size.x) - 12.0
	for c in get_children():
		if not c.has_meta("node"):
			continue
		var n: Dictionary = c.get_meta("node")
		var at_p: Vector2 = _at.get(str(n["id"]), Vector2.ZERO)
		var cc := c as Control
		if c.has_meta("spin"):
			cc.position = at_p - Vector2(cc.size.x * 0.5, cc.size.y)
		elif c.has_meta("label"):
			cc.reset_size()
			var x := clampf(at_p.x - cc.size.x * 0.5, lo, maxf(hi - cc.size.x, lo))   # 가장자리 구역은 안쪽으로
			var y := at_p.y - cc.size.y * 0.5 if bool(_data.get("town", false)) else at_p.y + float(n.get("label_dy", LABEL_DY))   # 동네: 가운데가 장소 자리
			cc.position = Vector2(x, y)
			cc.pivot_offset = cc.size * 0.5
		elif c.has_meta("home"):
			cc.position = at_p + HOME_AT - cc.size * 0.5
	TownLabels.spread(self, _at, _pin.size, lo, hi)   # 이름표 겹침 비키기(도시 지도도 한 화면에 작아져 겹치기 쉬움)
	for c in get_children():   # 얼굴: 그 이름표 가운데 위로 모여 붙음(겹쳐 쌓임)
		if c.has_meta("face"):
			var lb := _label_of(c.get_meta("node"))
			if lb != null:
				var fs := (c as Control).size
				var nf := ((c.get_meta("node") as Dictionary).get("faces", []) as Array).size()
				var x0 := lb.position.x + lb.size.x * 0.5 - (fs.x * nf - 12.0 * (nf - 1)) * 0.5
				(c as Control).position = Vector2(x0 + int(c.get_meta("face_i")) * (fs.x - 12.0), lb.position.y - fs.y + 6.0)
	for c in get_children():   # 이름표 본래 x(끌 때 화면 안으로 가두는 기준)
		if c.has_meta("label"):
			c.set_meta("nat_x", (c as Control).position.x)
	if not _clouds_made and size.y > 0.0:
		_make_clouds()
	_place_clouds()
	for n in _data.get("nodes", []):
		if bool((n as Dictionary).get("here", false)) and _at.has(str(n["id"])):
			_pin.visible = false   # 핀은 이동할 때만(이름표 가운데가 곧 그 자리, 시안 지도)
			_pin.position = _at[str(n["id"])] - Vector2(_pin.size.x * 0.5, _pin.size.y)
	queue_redraw()


## 핀을 길을 따라 to까지 미끄러뜨린다(움직임 줄이기면 바로 끝).
## 핀이 지금 자리에서 갈 곳까지 곧게(길 대신) 부드럽게 미끄러진다. 크기·각도 변화 없음.
func slide_to(to: String) -> void:
	if Juice.reduce_motion or not _at.has(to) or _here_id() == "":
		return
	still = true
	_pin.visible = true
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_pin, "position", _at[to] - Vector2(_pin.size.x * 0.5, _pin.size.y), SLIDE_SEC)
	await t.finished


func _here_id() -> String:
	for n in _data.get("nodes", []):
		if bool((n as Dictionary).get("here", false)):
			return str(n["id"])
	return ""


## map_links로 가장 짧은 길(구역 목록). 길이 없으면 곧장.
func _route(a: String, b: String) -> Array:
	if a == "" or not _at.has(b):
		return []
	var prev := {a: ""}
	var q: Array = [a]
	while not q.is_empty():
		var cur: String = q.pop_front()
		if cur == b:
			break
		for l in _data.get("links", []):
			var nx := str(l[1]) if str(l[0]) == cur else (str(l[0]) if str(l[1]) == cur else "")
			if nx != "" and not prev.has(nx):
				prev[nx] = cur
				q.append(nx)
	if not prev.has(b):
		return [a, b]
	var out: Array = [b]
	while str(out[0]) != a:
		out.push_front(prev[out[0]])
	return out


func _draw_pin() -> void:
	_draw_pin_on(_pin, UiStyle.color("moss"))


## 핀 하나: 위아래로만 뜸(크기 고정). 뜨는 높이는 _bob_t로 매 장면 다시 그린다.
func _draw_pin_on(pn: Control, col: Color) -> void:
	var bob := 0.0 if Juice.reduce_motion or still else -BOB_PX * 0.5 * (1.0 - cos(_bob_t * TAU / BOB_SEC))
	pn.draw_set_transform(Vector2(0, bob))
	var c := Vector2(pn.size.x * 0.5, pn.size.x * 0.5)
	var r := pn.size.x * 0.5
	pn.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, r * 0.6), c + Vector2(r * 0.7, r * 0.6), Vector2(c.x, pn.size.y)]), col)
	pn.draw_circle(c, r, col)
	pn.draw_circle(c, r * 0.42, UiStyle.color("page"))


## 그림이 없을 때: 단색 바탕과 길 선.
func _draw() -> void:
	if _art != null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.color("map_bg"))
	for l in _data.get("links", []):
		if _at.has(str(l[0])) and _at.has(str(l[1])):
			draw_line(_at[str(l[0])], _at[str(l[1])], UiStyle.color("track"), 6.0, true)
