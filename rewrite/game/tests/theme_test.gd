extends SceneTree
## 테마 시험: 모든 테마(data/ui/themes.json list)에서
##   (1) 테마 색 짝(글자/바탕) 대비 4.5:1 이상, 그림 색 위 인물 글자 대비 4.5:1 이상
##   (2) 7개 화면(제목·선택·메인·진행·확인창·일자리·정산)의 보이는 글자마다 실제 뒤 바탕과의 대비 4.5:1 이상
##   (3) 한 줄 글·단추 글이 칸 폭을 넘지 않음, 칸이 화면 폭 밖으로 나가지 않음
## 실행: 고도 --headless --path game -s res://tests/theme_test.gd   (화면은 휴대폰 375×812 비율)

const Tour = preload("res://tests/theme_tour.gd")

var passed := 0
var failed := 0
var tour: RefCounted
var checked := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("실패: " + what)


func _run() -> void:
	root.size = Vector2i(375, 812)
	for id: String in UiTheme.ids():
		UiTheme.apply(id)
		for pr: Array in UiTheme.text_pairs():
			var r := Contrast.ratio(pr[1], pr[2])
			ok(r >= 4.5, "[%s] %s 대비 %.2f" % [id, pr[0], r])
		for k: String in UiKit.TONES:
			var c: Color = UiKit.TONES[k]
			if UiKit.PERSON_STYLE == "ring" and UiKit.PLACE_STYLE == "bare":
				# 선 그림·테두리 원: 그림 색이 카드·올라온 면 위에서 4.5 이상(글자색으로도 쓰므로 글자 기준)
				ok(Contrast.ratio(c, UiKit.CARD) >= 4.5 and Contrast.ratio(c, UiKit.RAISED) >= 4.5, "[%s] 그림 색 %s 카드 위 대비" % [id, k])
			else:
				ok(Contrast.ratio(IconShapes.best_text(c), c) >= 4.5, "[%s] 그림 색 %s 위 글자 대비" % [id, k])
		tour = Tour.new()
		var before := checked
		await tour.run(self, id, func(screen: String) -> void: _check_screen(id, screen))
		print("  [%s] 글자 칸 %d개 검사" % [id, checked - before])
	ok(checked >= 200, "검사한 글자 칸 수 %d" % checked)   # 2026-12-21 단순화로 메인 글자 칸이 줄었다(카드·다른 선택 제거)
	print("테마 시험 결과: 테마 %d개 · 통과 %d / 실패 %d" % [UiTheme.ids().size(), passed, failed])
	quit(1 if failed > 0 else 0)


func _check_screen(id: String, screen: String) -> void:
	var vis := root.get_visible_rect()
	var all: Array = []
	_collect(tour.main, all)
	var tag := "[%s %s]" % [id, screen]
	for c: Control in all:
		var gr := c.get_global_rect()
		if gr.size.x > 0.0 and not _in_scroll(c):
			ok(gr.position.x >= -0.5 and gr.end.x <= vis.size.x + 0.5, "%s %s 화면 폭 안 (%.0f~%.0f / %.0f)" % [tag, _name(c), gr.position.x, gr.end.x, vis.size.x])
		var text := ""
		var fg := Color.BLACK
		if c is Label:
			text = (c as Label).text
			fg = c.get_theme_color("font_color")
		elif c is Button:
			text = (c as Button).text
			fg = c.get_theme_color("font_disabled_color" if (c as Button).disabled else "font_color")
		if text.strip_edges() == "" or c.modulate.a < 0.5:
			continue
		checked += 1
		var bg := _bg_of(c)
		var r := Contrast.ratio(fg, bg)
		ok(r >= 4.5, "%s %s '%s' 대비 %.2f (글 %s / 바탕 %s)" % [tag, _name(c), text.left(16), r, fg.to_html(false), bg.to_html(false)])
		_check_fit(tag, c, text)


## 한 줄 글(줄바꿈 꺼짐, 말줄임 없음)은 글 폭이 칸 안쪽 폭 안에 들어가야 한다.
func _check_fit(tag: String, c: Control, text: String) -> void:
	var font: Font = c.get_theme_font("font")
	var fs: int = c.get_theme_font_size("font_size")
	var w := 0.0
	for ln: String in text.split("\n"):
		w = maxf(w, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	if c is Label:
		var l := c as Label
		if l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
			return
		ok(w <= l.size.x + 1.0, "%s %s '%s' 넘침 (글 %.0f > 칸 %.0f)" % [tag, _name(c), text.left(16), w, l.size.x])
	elif c is Button:
		var b := c as Button
		if b.autowrap_mode != TextServer.AUTOWRAP_OFF or b.clip_text:
			return
		var sb := b.get_theme_stylebox("normal")
		var inner := b.size.x - (sb.content_margin_left + sb.content_margin_right if sb else 0.0)
		ok(w <= inner + 1.0, "%s %s '%s' 넘침 (글 %.0f > 칸 안 %.0f)" % [tag, _name(c), text.left(16), w, inner])


## 글자 뒤 바탕: 가까운 조상부터 단추 상자 → 판(Panel) 상자 → 첫 자식 색판(ColorRect) 순서로 찾는다.
func _bg_of(c: Control) -> Color:
	var n: Node = c
	while n != null:
		if n is Button:
			var b := n as Button
			var sb := b.get_theme_stylebox("disabled" if b.disabled else "normal") as StyleBoxFlat
			if sb != null and sb.bg_color.a > 0.5:
				return sb.bg_color
		if n is PanelContainer or n is Panel:
			var ps := (n as Control).get_theme_stylebox("panel") as StyleBoxFlat
			if ps != null and ps.bg_color.a > 0.5:
				return ps.bg_color
		if n != c and n is Control and n.get_child_count() > 0 and n.get_child(0) is ColorRect and (n.get_child(0) as ColorRect).color.a > 0.5:
			var cr := n.get_child(0) as ColorRect
			# 바탕 판은 부모를 거의 다 덮는 것만 친다(옆에 선 띠·구분선은 바탕이 아니다)
			if cr.size.x >= (n as Control).size.x * 0.9 and cr.size.y >= (n as Control).size.y * 0.9:
				return cr.color
		n = n.get_parent()
	return UiKit.BG


func _in_scroll(c: Node) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _name(c: Control) -> String:
	return "%s(%s)" % [c.name, c.get_class()]


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and (not (c as Control).is_visible_in_tree() or c.has_meta("closing")):
			continue
		if c is Control:
			out.append(c)
		_collect(c, out)
