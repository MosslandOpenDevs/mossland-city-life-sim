extends RefCounted
## 테마 둘러보기: 제목 · 캐릭터 선택 · 메인 · 무대 재생(근무) · 확인창 · 일자리 목록 · 정산, 7개 화면을 차례로 띄우고
## 화면마다 visit(이름)을 부른다. 테마 시험(tests/theme_test.gd)과 시안 사진 도구(tools/shot_themes.gd)가 같이 쓴다.

const ORDER := ["01_title", "02_select", "03_main", "04_progress", "05_confirm", "06_jobs", "07_settle"]

var tree: SceneTree
var main: Control
var game: Node


## theme_id로 화면을 새로 만들고 7개 화면을 돈다. visit은 await할 수 있는 Callable(이름).
func run(p_tree: SceneTree, theme_id: String, visit: Callable) -> void:
	tree = p_tree
	game = tree.root.get_node("Game")
	game.save_path = "user://test_theme.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_theme.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_theme_album.json"))
	game.settings["skip_intro"] = true
	Motion.set_enabled(false)
	UiTheme.forced = theme_id
	main = load("res://ui/main.tscn").instantiate()
	tree.root.add_child(main)
	await frames(3)
	await visit.call("01_title")
	main.show_base(load("res://ui/screens/char_select_screen.gd").new())   # 이름으로 부르면 오토로드 의존 컴파일 오류(고도 규칙 320)
	await frames(3)
	await visit.call("02_select")
	game.start_life("somi")
	main.start_play()
	await frames(2)
	main.open("jobs")
	await frames(3)
	await visit.call("06_jobs")
	main.close_all()
	main.confirm({"t": "contract", "house": "h01", "type": "monthly"})   # 확인창은 큰돈 결정에만 남았다
	await frames(3)
	await visit.call("05_confirm")
	main.close_all()
	# 무대 재생: 연출을 켜고 실행한 뒤 55% 지점에 멈춰 둔다(시계가 돌고 번 돈이 오르는 중)
	Motion.set_enabled(true)
	main.run_action({"t": "work", "id": "cafe"}, null)
	await frames(2)
	var fx: Control = main.base.stage.fx if main.playing else null
	if fx != null:
		fx.set_process(false)
		fx.set("_t", float(fx.get("_len")) * 0.55)
		fx.call("_apply", 0.55)
		await frames(3)
		await visit.call("04_progress")
		fx.set_process(true)
		fx.call("skip")
		fx.call("skip")
		for i in 30:
			if not main.playing:
				break
			await frames(1)
	Motion.finish_all()   # 끝난 뒤 메인이 세는 숫자·떠오르는 글을 끝 값으로
	Motion.set_enabled(false)
	await frames(3)
	await visit.call("03_main")
	game.run({"t": "move", "to": "park"})
	game.state.clock = game.state.lodging_until - 10
	game.run({"t": "act", "id": "free_meal"})
	main.after_action(null)
	await frames(3)
	await visit.call("07_settle")
	# 3편 돈 탭: 대출로 산 집과 차가 있을 때(가장 긴 줄들)
	main.close_all()
	game.state.pending_settlement = {}
	game.state.cash = 30000000
	game.run({"t": "contract", "house": "h03", "type": "sale", "loan": 25000000})
	game.run({"t": "car", "op": "buy", "id": "mwoning"})
	main.after_action(null)
	main.go_tab("money")
	await frames(3)
	await visit.call("08_money")
	main.close_all()
	main.confirm({"t": "contract", "house": "h02", "type": "jeonse"})
	await frames(3)
	await visit.call("09_move_confirm")
	# 7편: 은퇴 검토 → 결말 → 앨범(성적표)
	main.close_all()
	main.confirm({"t": "life", "op": "retire"})
	await frames(3)
	await visit.call("10_retire")
	main.close_all()
	game.run({"t": "life", "op": "retire"})
	main.after_action(null)
	await frames(3)
	await visit.call("11_ending")
	main.open("album")
	await frames(3)
	await visit.call("12_album")
	main.close_all()
	main.queue_free()
	await frames(2)
	UiTheme.forced = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_theme.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_theme_album.json"))


func frames(n: int) -> void:
	for i in n:
		await tree.process_frame
