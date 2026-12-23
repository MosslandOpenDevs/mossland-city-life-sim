extends RefCounted
## 단추 맞힘 시험의 무대 재생 묶음(hit_test.gd가 부른다). 2026-12-21 단순화: 별도 진행 화면 없이 메인 무대에서 재생한다.
## 공고를 실제 좌표로 누른다 → 연출을 켰으면 재생 막(PlayCatcher)이 화면 전체 맨 위 칸이 되고,
## 한 번 누르면 끝 값(종료 시각·현금)으로 건너뛰어 메인 단추가 다시 눌린다. 연출을 껐으면 재생 없이 바로 끝난다.

var t   ## hit_test 인스턴스


func run(test: Variant, tag: String) -> int:
	t = test
	var n := 0
	t.game.start_life("somi")
	t.main.start_play()
	await t.settle_raw()
	var p := Actions.preview(t.game.state, {"t": "work", "id": "cafe"})
	t.main.go_tab("work")
	await t.settle_raw()
	var job := _find(t.main.stack.back(), "Job_cafe")
	t.ok(job != null, tag + ": 카페 공고 단추")
	if job == null:
		return n
	await t._click(job.get_global_rect().get_center())
	n += 1
	if not t.motion:
		t.ok(not t.main.playing and t.game.state.clock == int(p["end"]), tag + ": 연출 끔이면 재생 없이 바로 끝남")
		await t.settle_raw()
		return n
	t.ok(t.main.playing and t.main.stack.is_empty(), tag + ": 누르면 장을 닫고 무대에서 재생")
	var c := Vector2(t.root.get_visible_rect().size.x / 2.0, t.root.get_visible_rect().size.y / 2.0)
	var top: Control = await t._hover(c)
	t.ok(top != null and str(top.name) == "PlayCatcher", tag + ": 재생 중 맨 위 칸은 재생 막 (%s)" % ("" if top == null else str(top.get_path())))
	await t._click(c)
	n += 1
	t.ok(t.game.state.clock == int(p["end"]), tag + ": 한 번 누르면 끝 값")
	for i in 120:   # 끝 값을 잠깐 보여 준 뒤 스스로 닫힌다
		if not t.main.playing:
			break
		await t.frames(1)
	await t.settle_raw()
	t.ok(not t.main.playing and t.main.find_child("PlayCatcher", true, false) == null, tag + ": 끝 값을 보인 뒤 막이 사라짐")
	t.ok(t.game.state.clock == int(p["end"]) and t.game.state.cash == 630000, tag + ": 끝 시각·현금")
	var cell := t.main.base.find_child("Cell_0", true, false) as Button
	var top2: Control = await t._hover(cell.get_global_rect().get_center())
	t.ok(top2 == cell, tag + ": 끝난 뒤 행동칸이 다시 맨 위 칸")
	return n


func _find(n: Node, key: String) -> Button:
	for b: Button in t._buttons(n):
		if str(b.name) == key:
			return b
	return null
