extends Node
## 위 상태 알약 글 폭 시험(2026-12-16 QA: 체력 100이 "체력 10", 돈 "20만 8천"이 "20만 8", 날짜 알약 "정산 4일…"로 잘림).
## 가장 긴 값(체력·배고픔·스트레스 100 + 가득 시각, 돈 최장, 날짜 최장)을 넣고 글이 칸 안에 다 들어가는지(말줄임 없음) 잰다.
## 실행: "$G" --headless --path game res://tests/pill_test.tscn  (성공은 마지막 줄 "시험 결과: 통과 N / 실패 0")

var passed := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  실패: " + what)


func fits(l: Label, what: String) -> void:
	var w := UiKit.text_w(l)
	ok(w <= l.size.x - 0.5, "%s: 글 %.0f 칸 %.0f '%s'" % [what, w, l.size.x, l.text])


func _ready() -> void:
	SaveStore.path = "user://test_save.json"
	SaveStore.remove()
	Sfx.muted = true
	ScriptDB.load_all()
	Game.city = CityState.from_default()
	Game.new_game("시험", 25)
	var host := Control.new()
	host.size = Vector2(float(UiStyle.num("stage_w")), 400)
	add_child(host)
	var top := TopBar.new()
	host.add_child(top)
	top.size = Vector2(host.size.x, float(UiStyle.num("hud_top_h")))
	await get_tree().process_frame
	var money_cases := [0, 208000, 999000, 9999000, 99999000, 99990000]   # 1억 이상은 글자를 줄여도 안 들어감(게임 돈 범위 밖)
	var st: Dictionary = Game.state
	st["energy"] = 100.0
	st["hunger"] = 100
	st["stress"] = 100
	st["owed"] = 99999000
	for m in money_cases:
		st["money"] = m
		top.refresh()
		await get_tree().process_frame
		fits(top._money_l, "돈 %d" % m)
	# 날짜 알약: 날씨 다섯 가지 x 정산까지 남은 날 여러 값(긴 날씨 글 오로라 포함). refresh가 자기 글을 맞추므로 refresh 뒤에 잰다.
	for w in ["clear", "cloudy", "foggy", "storm", "aurora"]:
		Game.dev_weather = w
		for off in [0, 3600 * 7, 86400, 86400 * 3, 86400 * 6]:
			Clock.dev_offset = float(off)
			top.refresh()
			await get_tree().process_frame
			fits(top._info_l, "날짜 알약 " + w)
	Clock.dev_offset = 0.0
	Game.dev_weather = ""
	top.refresh()
	for k in TopBar.GAUGES:
		var g: GaugeBar = top._gauges[k]
		fits(g.num, "게이지 " + k)
		if k == "energy":
			g.set_value(g.num.text.left(g.num.text.length() - 1), 0.99, Data.text("hud.full_at", {"t": "88:88"}))
			ok(g.extra.visible, "체력 가득 시각이 자리 있어 보임")
			fits(g.extra, "체력 가득 시각")
		ok(g.size.y >= 56.0, "게이지 누름 칸 56")
	# 게이지(2026-12-16 다시 만듦): 글이 아이콘과 안 겹침, 글자 20 이상, 채움 폭 = 수치 비율, 값이 바뀌어도 크기·위치 그대로
	var rects := {}
	for k in TopBar.GAUGES:
		rects[k] = Rect2((top._gauges[k] as Control).position, (top._gauges[k] as Control).size)
	for vals in [[100.0, 30, 20], [14.0, 80, 75], [0.0, 0, 0], [100.0, 100, 100]]:
		st["energy"] = vals[0]
		st["hunger"] = vals[1]
		st["stress"] = vals[2]
		top.refresh()
		await get_tree().process_frame
		for k in TopBar.GAUGES:
			var g2: GaugeBar = top._gauges[k]
			var icon := (g2.get_node("Icon") as Control).get_rect()
			var tr := Rect2(g2.num.position, Vector2(UiKit.text_w(g2.num), g2.num.size.y))
			ok(tr.position.x >= icon.end.x + 6.0 - 0.01, "%s 글 시작 %.0f >= 아이콘 끝 %.0f + 6" % [k, tr.position.x, icon.end.x])
			ok(not tr.intersects(icon), "%s 라벨 글이 아이콘과 겹치지 않음" % k)
			ok(g2.num.get_theme_font_size("font_size") >= 18, "%s 글자 크기 %d >= 18" % [k, g2.num.get_theme_font_size("font_size")])
			fits(g2.num, "게이지 글 " + k)
			var tw := (g2.get_node("Track") as Control).size.x
			var want := g2.frac * tw
			var fill := g2.get_node("Fill") as Control
			var got := fill.size.x if g2.frac > 0.0 else 0.0
			ok(absf(got - want) <= 1.0 or (g2.frac > 0.0 and want < g2.bar_h and fill.size.x <= g2.bar_h + 0.5), "%s 채움 막대 폭 %.1f = 수치 비율 %.1f" % [k, got, want])
			ok(fill.visible == (g2.frac > 0.0), "%s 0이면 채움 숨김" % k)
			ok(Rect2(g2.position, g2.size) == rects[k], "%s 값이 바뀌어도 크기·위치 그대로" % k)
		var e := top._gauges["energy"] as GaugeBar
		ok(absf(e.frac - float(vals[0]) / 100.0) < 0.02, "체력 비율 %.2f" % e.frac)
	var last: GaugeBar = top._gauges["stress"]
	ok(last.position.x + last.size.x <= top.size.x - float(UiStyle.num("m2")) + 0.5, "게이지 셋이 오른쪽 여백 안")
	fits(top._owed_l, "외상 알약")
	print("시험 결과: 통과 %d / 실패 %d" % [passed, failed])
	SaveStore.remove()
	get_tree().quit()
