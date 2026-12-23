extends Node
## 첫 판 1가·1나 시험(화면 없이): "$G" --headless --path game res://tests/flow_test.tscn
## 1 대본 검사  2 규칙 단위(수입·이동·잠·체력·쓰러짐·외상·시계·계절 고르기)  3 첫 돈까지 누름 수(실제 main 화면을 눌러 감)
## 4 화면 크기 규칙(글자 18 이상, 단추 56 이상)  5 하루 넘기기(돌아왔을 때 -> 아침 묶음 -> 사장님이 어제를 기억)
## 6 주간 정산(첫 정산 일할, 외상 장부, 첫 정산서 카드, 신용)·앱 목록  7 저장
## 성공은 마지막 줄 "시험 결과: 통과 N / 실패 0"으로 판단한다.

const LEAVE := "@last"   # 대화를 끝낼 때: 마지막 선택지(원고에서 "나가기"를 뺀 뒤 끝 선택지는 늘 "나중에요"·"알겠어요"·hub 쪽, 2026-12-16)
const MAX_TAPS := 15   # 기획 16번 1가 조건은 14. 말풍선 2줄 규칙(2026-12-16)으로 사장님 첫 대사가 풍선 2개가 되어 +1, 디렉터 결정 2026-12-16: 말풍선 2줄로 15번 허용
var passed := 0
var failed := 0
var main   # main.gd(이름 없는 스크립트라 타입 없이)
var taps := 0


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  실패: " + what)


func _ready() -> void:
	SaveStore.path = "user://test_save.json"
	SaveStore.remove()
	Clock.dev_offset = 0.0
	Sfx.muted = true
	print("== 1 대본 검사")
	ScriptDB.load_all()
	Game.city = CityState.from_default()
	Game.new_game("시험", 25)
	var probs := ScriptDB.validate(Facts.build(Game)["nums"])
	for p in probs:
		print("  " + str(p))
	ok(probs.is_empty(), "대본 문제 %d개" % probs.size())
	ok(ScriptDB.has_scene("day1_welcome") and ScriptDB.has_scene("event_first_money"), "1가 장면")
	ok(ScriptDB.hook_scene("here.any", Game) == "", "첫날 here.any(돌아왔을 때·정산·아침)는 없음")
	print("== 2 규칙 단위")
	units()
	print("== 3 첫 돈까지 누름 수")
	await first_money_flow()
	print("== 4 화면 크기 규칙")
	ui_sizes(main)
	for id in ["work", "food", "rest", "bag", "today", "me", "wallet", "settings"]:
		main.toggle(id)
		await get_tree().process_frame
		ok(main.board.is_open and main.board.current() == id, "판 열림: " + id)
		ui_sizes(main.board)
	main.toggle("settings")
	ok(not main.board.is_open, "같은 단추를 다시 누르면 판 닫힘")
	var raw := []
	for pa in [["work", ""], ["food", ""], ["rest", ""], ["bag", ""], ["today", ""], ["me", ""], ["wallet", ""], ["settings", ""], ["phone", ""], ["map", ""], ["map", "city_gate"], ["job", "job.stall"], ["item", "bungeoppang_bag"], ["item", "room_key"]]:
		raw_keys(Pages.build(pa[0], pa[1]), str(pa), raw)
	ok(raw.is_empty(), "판 글자에 빠진 글자 키 없음 " + str(raw))
	main.open_board("map", "city_gate")
	await get_tree().process_frame
	ui_sizes(main.board)
	main.run_cmd({"app": "food"})
	await get_tree().process_frame
	ok(main.talk.visible and main.talk.entered.has("app_food_first"), "맛집 앱 처음 열면 안내(app.food 훅, 알림 묶음 한 장)")
	ui_sizes(main.board)
	await drain_talk("알겠")
	main.board.close()
	print("== 4-1 동네 지도")
	await town_flow()
	print("== 5 하루 넘기기")
	await next_day()
	print("== 6 주간 정산·앱")
	await settle_flow()
	print("== 7 저장")
	save_check()
	print("시험 결과: 통과 %d / 실패 %d" % [passed, failed])
	SaveStore.remove()
	# 개발판 [처음부터(프롤로그)]: 확인 카드 -> 예면 저장을 지우고 -> 처음 화면(타이틀)으로
	Game.state = {"money": 7}
	Game.save_game()
	var reloaded := [false]
	main.dev.reload = func() -> void: reloaded[0] = true
	var rc: ConfirmCard = main.dev.ask_reset()
	await get_tree().process_frame
	ok(rc.get_parent() == main.dev and Data.text("dev.reset_line").contains("프롤로그"), "처음부터: 확인 카드(프롤로그부터 다시 시작해요)")
	rc.answered.emit(false)
	ok(not reloaded[0] and not Game.state.is_empty(), "그만두기면 그대로")
	rc.answered.emit(true)
	ok(reloaded[0] and not Game.load_game(), "예면 저장을 지우고 다시 불러옴")
	main.queue_free()
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	ok(_find(main.over, "TitleView") != null, "지운 뒤 처음 화면(타이틀 -> 프롤로그 첫 장면)")
	# 끝낼 때 남는 것 치우기(고도가 "leaked at exit"을 찍지 않게)
	main.queue_free()
	Toast.host = null
	Toast._current = null
	UiStyle._theme = null
	UiStyle._bold = null
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if failed == 0 else 1)


func units() -> void:
	var st: Dictionary = Game.state
	var cafe := {"district": "npc_alley", "place": "alley_cafe"}   # QA 2026-12-16: 골목 카페로 가도 홈 그림이 노점 그대로
	ok(Places.art_key(cafe) == "place_alley_cafe" and Rules.art_path("place_alley_cafe") != "" and Places.art_key(cafe) != Places.art_key({"district": "npc_alley", "place": "bungeoppang_stall"}), "골목 카페 홈 그림이 노점 그림이 아님: " + Places.art_key(cafe))
	ok(ResourceLoader.exists(Rules.art_path("place_alley_cafe")), "골목 카페 그림 파일 있음")
	ok(BottomBar.here_icon({"district": "signal_tower"}) == "signal_tower", "시그널 타워 칸 아이콘은 시그널 타워(배달 스쿠터 아님): " + BottomBar.here_icon({"district": "signal_tower"}))
	ok(Rules.pay("stall", "cloudy", "spring", st) == 40000, "노점 흐림 봄 4만: %d" % Rules.pay("stall", "cloudy", "spring", st))
	ok(Rules.pay("stall", "clear", "winter", st) == 57000, "노점 맑음 겨울 5만 7천: %d" % Rules.pay("stall", "clear", "winter", st))
	st["stress"] = 70
	ok(Rules.pay("stall", "cloudy", "spring", st) == 36000, "스트레스 70이면 x0.9: %d" % Rules.pay("stall", "cloudy", "spring", st))
	st["stress"] = 20
	var now := Clock.now()
	var walk: Dictionary = Rules.travel_options(st, "npc_alley", now)[0]
	ok(int(walk["energy"]) == -6 and int(walk["hunger"]) == 3 and bool(walk["ok"]), "시티 게이트→NPC 골목 걷기 체력 −6 배고픔 +3")
	var sub: Dictionary = Rules.travel_options(st, "npc_alley", now)[1]
	ok(not bool(sub["ok"]), "0원이면 지하철 잠김")
	st["energy"] = 3.0
	st["energy_at"] = now
	st["flags"]["day1_roomed"] = true
	var home_walk: Dictionary = Rules.travel_options(st, "npc_alley", now)[0]
	ok(bool(home_walk["ok"]) and bool(home_walk["zero_home"]), "체력 모자라도 집으로는 걸어감")
	st["energy"] = 50.0
	st["energy_at"] = now - 3600.0
	ok(is_equal_approx(Rules.energy_now(st, now), 54.0), "체력 시간당 +4: %.1f" % Rules.energy_now(st, now))
	# 일·쓰러짐
	Game.state["district"] = "npc_alley"
	Game.state["energy"] = 15.0
	Game.state["energy_at"] = Clock.now()
	var lack := DialogueRunner._lack("stamina>={act.job.stamina} and weather_id==cloudy", Facts.build(Game))
	ok(lack == Data.text("dialogue.lack", {"what": Data.text("dialogue.lack_stamina"), "need": int(Facts.build(Game)["nums"].get("act.job.stamina", 0)), "now": 15}), "체력이 모자란 선택지는 잠김 줄: " + lack)
	ok(DialogueRunner._lack("stamina>=5 and weather_id==storm", Facts.build(Game)) == "", "체력 말고 다른 조건이 거짓이면 숨김")
	ok(Clock.span(3600.0) == "1시간" and Clock.span(3660.0) == "1시간 1분", "0분이면 \"1시간\"")
	var pv := Rules.preview("job.stall", Game.state, "cloudy", Clock.now())
	ok(bool(pv["collapse"]) and bool(pv["ok"]), "체력 15에서 노점(−20)은 쓰러짐 예고")
	var r := Acts.do_action(Game, "job.stall")
	ok(bool(r["ok"]) and Game.has_flag("collapsed_now") and Rules.blocked_wait(Game.state, Clock.now()) > 3500.0, "무리하면 쓰러지고 1시간 못 함")
	ok(int(Game.state["money"]) == Rules.pay("stall", Game.weather(), Clock.season(Clock.now()), {}) and Game.count("collapse_count") == 0, "쓰러져도 번 돈은 들어옴(쓰러짐 수는 장면이 셈)")
	ok(not Game.events.is_empty() and str((Game.events[0] as Dictionary).get("hook", "")) == "after.collapse", "쓰러짐 사건이 쌓임")
	Game.events.clear()
	var blocked := Rules.preview("job.stall", Game.state, "cloudy", Clock.now())
	ok(not bool(blocked["ok"]), "쓰러진 뒤 일 잠김")
	Game.state["blocked_until"] = 0.0
	# 외상과 갚기
	Game.state["money"] = 1000
	var credit := Rules.preview("food.bread3", Game.state, "cloudy", Clock.now())
	ok(bool(credit["ok"]) and bool(credit["credit"]), "돈 없으면 붕어빵 외상")
	Game.state["room"] = "oneroom"
	credit = Rules.preview("food.bread3", Game.state, "cloudy", Clock.now())
	ok(bool(credit["ok"]) and bool(credit["credit"]), "방을 튼 뒤로는 어디 살든 돈 없으면 붕어빵 외상(경제 검증)")
	Game.state["room"] = "jjokbang"
	Acts.do_action(Game, "food.bread3")
	ok(int(Game.state["owed"]) == 3000 and int(Game.state["money"]) == 1000, "외상 3천 원, 잔고 그대로")
	Game.state["energy"] = 100.0
	Game.state["energy_at"] = Clock.now()
	Acts.do_action(Game, "job.stall")
	ok(int(Game.state["owed"]) == 0 and int(Game.state["repaid"]) == 3000, "수입에서 외상부터 갚음(최소 1만, 외상까지)")
	# 잠
	Game.state["energy"] = 40.0
	Game.state["energy_at"] = Clock.now()
	Game.state["sleep_ready_at"] = 0.0
	var s := Acts.do_action(Game, "sleep")
	ok(bool(s["ok"]) and int(floor(Rules.energy_now(Game.state, Clock.now()))) == 75, "단칸방 잠 체력 +35")
	ok(Rules.sleep_wait(Game.state, Clock.now()) > 8 * 3600 - 5, "다음 잠까지 8시간")
	ok(not bool(Rules.preview("sleep", Game.state, "cloudy", Clock.now())["ok"]), "8시간 안에는 잠 잠김")
	# 시계
	var mon := Clock.next_boundary(Clock.now(), 1)
	ok(Clock.weekday(Clock.day_key(mon)) == 1 and Clock.hhmm(mon) == "05:00", "다음 월요일 05시: " + Clock.short_date(mon) + " " + Clock.hhmm(mon))
	# 계절 고르기(원고 8-5: 사장님 권유에 노점·카페가 함께 보이면 여름엔 카페, 그 밖엔 노점)
	var chs := [{"do": "flag a; act job.stall; flag b"}, {"do": "act job.cafe"}, {"do": "flag c"}]
	var summer := DialogueRunner.season_pick(chs, "summer")
	var winter := DialogueRunner.season_pick(chs, "winter")
	ok(summer.size() == 2 and summer.has(chs[1]) and winter.size() == 2 and winter.has(chs[0]), "여름엔 카페, 겨울엔 노점만")
	# 정산 금액(일할, round_to 반올림)
	var b37 := Days.weekly_bill({"room": "jjokbang"}, 3.0 / 7.0)
	var td := Clock.today()
	var fs := {"room": "jjokbang", "settles": 0, "start_day": td - 2}
	var want_share := float(Days.days_to_settle(td) + 2) / 7.0
	ok(is_equal_approx(Days.first_share(fs, td + Days.days_to_settle(td)), minf(1.0, want_share)) and int(Days.weekly_bill({"room": "jjokbang", "settles": 1})["total"]) == 65000, "첫 정산 미리 보기는 일할, 둘째부터 6만 5천")
	ok(int(b37["rent"]) == 21400 and int(b37["phone"]) == 6400, "첫 정산 3일치: 집세 %d, 통신비 %d" % [int(b37["rent"]), int(b37["phone"])])


## 실제 main 화면을 띄우고 사람이 누르는 순서대로 누른다. 첫 돈이 들어올 때까지 누른 수를 센다.
func first_money_flow() -> void:
	SaveStore.remove()
	Game.state = {}
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.use_live = false
	add_child(main)
	await get_tree().process_frame
	var title: Node = _find(main.over, "TitleView")
	ok(title != null, "첫 화면")
	if title == null:
		return
	title.started.emit()   # [시작]
	taps = 1
	var walked := false
	var single_tapped := false
	var bubble_checked := false
	var bare_checked := false
	for guard in 400:   # 지도 이동(핀 미끄러짐·어둠)을 기다리는 틀까지
		await get_tree().process_frame
		if int(Game.state.get("money", 0)) > 0:
			break
		var form: Node = _find(main.over, "FormView")
		if form != null:
			form._submit()
			taps += 1
			continue
		var tv: TalkView = main.talk
		if tv.visible and tv._intro_choices.get_child_count() > 0:
			tv._pick(0)
			taps += 1
			continue
		if tv.visible and bool(ScriptDB.scene(tv._scene).get("bare", false)) and not bare_checked:
			bare_checked = true   # 첫 장면(모아): 위 띠·도구 줄·아래 바 없음, 대화창은 화면 아래
			ok(not main.top.visible and not main.frame.rail.visible and not main.frame.bottom.visible, "첫 장면: 위 띠·도구 줄·아래 바 숨김")
		if tv.visible and not bool(ScriptDB.scene(tv._scene).get("bare", false)) and tv._mode == "place" and tv._box.visible and tv._box._text.visible and not bubble_checked:
			bubble_checked = true   # 2026-12-16 밤 화면 예시: 장면은 홈 장면 그림을 빌려 화면 전체, 아래 대화창, 돈 줄은 대화 중에도 눌림(19번 D5)
			await get_tree().process_frame
			var stage_r: Rect2 = main.frame.stage.get_global_rect()
			var sr: Rect2 = main.place.stand_rect()
			ok(not tv._frame.visible and main.place.get_global_rect().size.is_equal_approx(stage_r.size), "대화: 장면 그림은 화면 전체(홈 장면을 빌림, 그림 카드 없음)")
			ok(sr.size.y == 0.0 or sr.size.y >= stage_r.size.y * 0.5, "대화: 서 있는 사람이 화면 절반 이상(%.0f)" % sr.size.y)
			ok(tv._box.get_global_rect().end.y >= main.frame.bottom.get_global_rect().position.y - 24.0, "대화: 대화창이 아래 바 바로 위(%.0f)" % tv._box.get_global_rect().end.y)
			var bank: Button = main.top.cell("bank")
			ok(bank.is_visible_in_tree() and tv.get_global_rect().position.y >= bank.get_global_rect().end.y - 1.0, "대화 중에도 돈 줄이 보임")
			await _click(bank)
			var dc := _find(main.over, "DetailCard") as DetailCard
			ok(dc != null and tv.visible, "대화 중 통장 칸 누름: 세부 카드(대화 그대로)")
			if dc != null:
				dc.close()
				await get_tree().create_timer(0.2).timeout
			continue
		if tv.visible and tv._box.has_choices and tv._box._choices.get_child_count() == 1 and not single_tapped:
			# QA 원인 3: 선택지가 하나면 대화창 글을 눌러도 그것(실제 누름)
			var sid := tv.runner.scene_id
			var before_step := tv._box._text.text
			await get_tree().create_timer(0.35).timeout   # 넘긴 뒤 0.3초는 누름 무시(UI 점검 회의 다)
			await _click(tv._box._text)
			await get_tree().process_frame
			single_tapped = true
			ok(tv.runner.scene_id != sid or tv._box._text.text != before_step or not tv.visible or _find(main.over, "FormView") != null, "선택지 하나일 때 대화창 글을 누르면 그 선택지")
			ok((tv._box._choices.get_children() as Array).all(func(b: Node) -> bool: return (b as Control).size.y >= float(UiStyle.num("choice_h"))), "선택지 알약 높이 choice_h 이상")
			ok(tv._box._text.custom_minimum_size.y >= tv._box._text.get_line_height() * 3.0, "대화 글 칸은 3줄 높이 고정(금빛 단추 자리 안 흔들림)")
			taps += 1
			continue
		if tv.visible and tv._box.has_choices:
			var btns := tv._box._choices.get_children()
			tv._box.picked.emit(_choice_index(tv, "노점"))
			walked = walked or btns.size() > 0
			taps += 1
			continue
		if tv.visible:
			tv._advance()
			taps += 1
			continue
		var msx: MapScreen = main.board._map_screen if main.board.is_open else null
		if msx != null and msx._sheet_up and msx._go.visible and not main._sliding:   # 첫 지도: 시트의 금빛 [이동](걷기가 미리 골라짐, 실제 누름)
			await get_tree().create_timer(0.3).timeout
			await _click(msx._go)
			taps += 1
			for i in 40:
				await get_tree().process_frame
				if main.talk.visible:
					break
			continue
	ok(int(Game.state.get("money", 0)) > 0, "첫 돈이 들어옴")
	ok(taps <= MAX_TAPS, "첫 돈까지 누름 %d번(%d 이하)" % [taps, MAX_TAPS])
	print("  첫 돈까지 누름: %d번, 돈 %s, 지금 %s" % [taps, Fmt.money(int(Game.state.get("money", 0))), Game.state.get("district", "")])
	ok(str(Game.state.get("district", "")) == "npc_alley", "걸어서 NPC 골목에 옴")
	# 첫 돈 카드가 나오고, 장면을 끝까지 넘겨 장소 화면으로
	var card_seen := await drain_talk(LEAVE)
	ok(card_seen, "첫 돈 사건 카드")
	ok(not main.talk.visible and main.hud.visible, "장면이 끝나고 장소 화면")
	ok(Game.has_flag("day1_roomed"), "단칸방이 생김")
	await home2_cards()
	ok(main.frame.rail.button("bag").is_visible_in_tree(), "[가방]은 처음부터 도구 줄에")
	if not Game.has_flag("rent_told"):   # "나가기"를 골랐으면 집세 이야기(boss_rent)는 나중에: 여기서 바로 튼다
		main.talk.play("boss_rent")
		await drain_talk("나중")
	ok(Game.item_count("room_key") == 1 and Game.item_count("bungeoppang_bag") == 1, "방 열쇠·붕어빵 봉지가 가방에(boss_rent)")
	main.refresh(true)
	ok(main.frame.rail.button("bag").is_visible_in_tree(), "가방이 생겨도 도구 줄에 [가방]")
	main.open_board("bag")
	main.board.open_detail("item", "bungeoppang_bag")
	var hunger_before := int(Game.state["hunger"])
	main.run_cmd({"item": "bungeoppang_bag"})
	ok(Game.item_count("bungeoppang_bag") == 0 and int(Game.state["hunger"]) < hunger_before and main.board.is_open and main.board.current() == "bag", "가방 붕어빵 먹기(다 먹으면 가방 목록으로): 배고픔 %d -> %d" % [hunger_before, int(Game.state["hunger"])])
	main.toggle("bag")
	ok(not main.board.is_open, "[가방] 다시 누르면 닫힘")
	main.open_board("map")
	await get_tree().process_frame
	ok(main.board.current() == "town" and main.board._map_screen._town and main.board._map_screen._back.visible, "[지도]: 지금 동네 지도가 먼저, 머리 카드에 [도시 지도 ›]")
	await _click(main.board._map_screen._back)   # 실제 누름
	await get_tree().process_frame
	var ms: MapScreen = main.board._map_screen
	ok(main.board.current() == "map" and not ms._town and ms._back.text == Data.text("h2.town_back"), "[도시 지도 ›] -> 도시 지도(같은 판), 머리 카드 알약은 [‹ 동네]")
	var mr := Rect2(ms._off, ms.map_view.size)
	ok(Rect2(Vector2.ZERO, ms._area.size).grow(1).encloses(mr) and (absf(mr.size.x - ms._area.size.x) < 2.0 or absf(mr.size.y - ms._area.size.y) < 2.0), "도시 지도: 카드 안에 통째로(한쪽 맞춤, 2026-12-16 사용자 \"한 화면에\")")
	ok(ms != null and not main.board._panel.visible and not ms._sheet_up, "지도: 판 틀 없이, 처음엔 시트 없음")
	ok(ms.map_view._clouds.size() >= 3 and ms.map_view.is_processing(), "지도 위 구름이 흐름: %d개" % ms.map_view._clouds.size())
	ok(MapView.HIT.x >= 96 and MapView.HIT.y >= 96 and UiStyle.fsize("map_label") >= 26, "구역 누름 칸 96 이상, 이름표 글자 26 이상")
	ms.map_view.picked.emit("city_gate")
	await get_tree().process_frame
	ok(ms._sheet_up and main.board.current_arg() == "city_gate" and ms._pills.get_child_count() == 3 and ms == main.board._map_screen, "구역을 누르면 같은 지도에 시트(탈것 알약 셋)")
	ms.cmd.emit({"page": ["map", ""]})
	await get_tree().process_frame
	ok(not ms._sheet_up, "빈 곳을 누르면 시트 내려감")
	main.board.close()
	main.open_board("map", "city_gate")
	await get_tree().process_frame
	var mv: MapView = main.board.map_view
	ok(main.board._map_screen._sheet_up, "다른 곳 카드처럼 구역을 골라 열면 시트가 올라온 채")
	ok(mv != null and mv._art != null and not mv._pin.visible and mv._here_id() == "npc_alley" and mv._route("npc_alley", "city_gate").size() == 2, "그림 지도: 그림, 핀은 이동할 때만(지금 여기는 이름표 흰 테), 길 찾기")
	var labels := 0
	var lbl: Control = null
	for c in mv.get_children():
		if c.has_meta("label") and not c.has_meta("closed"):
			labels += 1
			if str((c.get_meta("node") as Dictionary)["id"]) == "signal_tower":
				lbl = c
	ok(labels >= 1 and labels < 7 and not mv.get_children().any(func(c: Node) -> bool: return c.has_meta("cover") or c is Button),
		"넓은 세계: 이름 이름표는 열린 구역만(%d, 닫힌 곳은 자물쇠 동그라미), 덮개·단추 없음" % labels)
	# 누르기(QA 원인 1): 이름표 가운데를 누르면 그 구역, 끌기는 누름 칸 위에서 시작해도 됨, 잠긴 곳은 자물쇠
	var got: Array = []
	mv.picked.connect(func(id: String) -> void: got.append(id))
	var hit_label: bool = await mv.tap(lbl.get_rect().get_center())
	ok(hit_label and got == ["signal_tower"], "이름표 가운데 누름 -> 그 구역: " + str(got))
	var hit_near: bool = await mv.tap(lbl.get_rect().get_center() + Vector2(lbl.size.x * 0.5 + 6.0, 0))   # 이름표 바로 오른쪽(늘림 판정 12 안)
	ok(hit_near and got.size() == 2, "핀 둘레 반지름 90 안 누름도 그 구역")
	var lock_at := mv.zone_pos("area_beach")
	for c in mv.get_children():   # 잠긴 구역 자물쇠가 있으면 그 가운데
		if c.has_meta("closed"):
			lock_at = (c as Control).get_rect().get_center()
	var hit_lock: bool = await mv.tap(lock_at)
	ok(hit_lock and got.size() == 2, "잠긴 곳 누름: 자물쇠만(고르지 않음) " + str(got))
	var hit_none: bool = await mv.tap(Vector2(-500, -500))
	ok(not hit_none, "빈 곳은 누름 아님")
	var tower_ok := 0   # 실제 누름으로 이름표 가운데를 세 번(QA 원인 1): 매번 그 구역이 골라짐
	for i in 3:
		main.open_board("map", "")
		main.board._cmd({"page": ["map", ""]})   # 동네 지도 -> 도시 지도
		await get_tree().create_timer(0.3).timeout
		var mv3: MapView = main.board.map_view
		var lb: Control = null
		for c in mv3.get_children():
			if c.has_meta("label") and str((c.get_meta("node") as Dictionary)["id"]) == "city_gate":
				lb = c
		await _click(lb)
		await get_tree().create_timer(0.3).timeout
		if i == 0 and not (main.board.current_arg() == "city_gate"):
			print("    (이름표 %s, 고른 것 %s)" % [lb.get_global_rect(), main.board.current_arg()])
		tower_ok += 1 if main.board.current_arg() == "city_gate" and main.board._map_screen._sheet_up else 0
		main.board.close()
	ok(tower_ok == 3, "이름표 가운데 실제 누름 3번 모두 그 구역: %d/3" % tower_ok)
	main.open_board("map", "city_gate")
	await get_tree().process_frame
	var msa: MapScreen = main.board._map_screen
	var start_off := msa.size - msa.map_view.size   # 오른쪽 아래 끝으로 끌어 둔 채 이동(두 곳 다 화면 밖)
	msa._off = start_off
	msa._apply()
	main.run_cmd({"travel": "city_gate", "vehicle": "walk"})
	await get_tree().create_timer(0.1).timeout
	var ms2: MapScreen = main.board._map_screen
	ok(ms2 != null and not ms2._sheet_up and ms2.map_view.still, "이동: 시트가 먼저 내려가고 핀 둥실 멈춤")
	await get_tree().create_timer(0.5).timeout
	ok(ms2 != null and ms2._off.distance_to(start_off) > 50.0, "이동: 갈 곳이 화면 밖이면 카메라를 한 번 맞춤(그 뒤 핀)")
	await get_tree().create_timer(1.0).timeout
	ok(str(Game.state["district"]) == "city_gate" and not main.board.is_open, "지도 판에서 이동하면 핀이 미끄러진 뒤 판이 닫히고 그 구역")
	await drain_talk(LEAVE)
	Acts.travel(Game, "npc_alley", "walk")
	main.refresh(true)
	await drain_talk(LEAVE)
	# 장소 화면 행동 -> 훅 장면
	Game.state["hunger"] = 60
	var meals_before := Game.count("meal_count")   # 사장님 집세 이야기(boss_rent, QA B1 훅)에서 먼저 먹었을 수 있음
	await main.do_action("food.bread3")
	ok(main.talk.visible and main.talk.runner.scene_id == "meal_done_bread", "밥 뒤 meal_done_bread: " + str(main.talk.runner.scene_id))
	await drain_talk(LEAVE)
	ok(Game.count("meal_count") == meals_before + 1 and not Game.has_flag("chose_meal_bread"), "밥 횟수, 밥 플래그 지움")
	# QA 원인 2: 행동 직후(손맛 기다리는 동안) 아래 바 단추가 눌린다(실제 마우스 누름을 화면에 넣어 봄)
	main.do_action("food.bread3")
	await get_tree().process_frame
	await _click(main.frame.rail.button("map"))
	ok(main.frame.busy and main.board.is_open and main.board.owner_id == "map", "행동 직후 도구 줄 [지도]가 바로 눌림(투명 덮개 없음)")
	await get_tree().create_timer(1.0).timeout
	main.board.close()
	await drain_talk(LEAVE)
	Game.state["energy"] = 30.0
	Game.state["energy_at"] = Clock.now()
	await main.do_action("sleep")
	ok(main.talk.visible and main.talk.runner.scene_id == "day1_sleep", "첫 잠 day1_sleep")
	await drain_talk("잠들기")
	ok(Game.has_flag("day1_slept") and Game.has_flag("promised_dough"), "첫 잠 약속 플래그")
	Game.set_count("job_count", 5)
	await main.do_action("job.stall")
	ok(not main.talk.visible and Toast._current != null, "4번째부터 알바는 말풍선")
	Acts.travel(Game, "city_gate", "walk")
	await get_tree().process_frame
	ok(str(Game.state["district"]) == "city_gate" and str((Game.state["vars"] as Dictionary).get("last_move", "")) == "walk", "시티 게이트로 걸어감")
	Game.state["energy"] = 2.0
	Game.state["energy_at"] = Clock.now()
	Game.state["sleep_ready_at"] = 0.0
	var home_r := Acts.travel(Game, "npc_alley", "walk")
	await get_tree().process_frame
	ok(str(Game.state["district"]) == "npc_alley" and bool(home_r.get("arrived_zero", false)), "체력 2로 집까지 걸어옴(체력 0 도착)")
	ok(Rules.sleep_wait(Game.state, Clock.now()) > 0.0, "잠 차례가 돌아와 있으면 도착하자마자 잠듦")
	await drain_talk(LEAVE)
	Game.state["energy"] = 5.0
	Game.state["energy_at"] = Clock.now()
	Game.state["hunger"] = 20
	await main.do_action("job.stall")
	await get_tree().process_frame
	ok(main.talk.visible and main.talk.runner.scene_id == "collapse_outside", "쓰러지면 원고 collapse_outside: " + str(main.talk.runner.scene_id))
	var shown_card := ""
	for guard in 80:   # 쓰러짐 카드의 체력 숫자와 위 띠 체력이 같은지(9/10 어긋남 재현 확인)
		await get_tree().process_frame
		var ec: EventCard = _find(main, "EventCard") as EventCard
		if ec != null:
			await get_tree().create_timer(1.6).timeout
			for l in ec.find_children("*", "Label", true, false):
				if (l as Label).text.is_valid_int():
					shown_card = (l as Label).text
			break
		var tv0: TalkView = main.talk
		if tv0._box.has_choices:
			tv0._box.picked.emit(_choice_index(tv0, "일어나기"))
		elif tv0.visible and not tv0._waiting:
			tv0._advance()
	var bar_e := int(floor(Rules.energy_now(Game.state, Clock.now()) + 0.001))
	ok(shown_card != "" and int(shown_card) == bar_e, "쓰러짐 카드 체력 %s = 위 띠 체력 %d" % [shown_card, bar_e])
	print("  쓰러짐 카드 체력 %s, 위 띠 %d" % [shown_card, bar_e])
	var collapse_card := _find(main, "EventCard") != null
	await drain_talk("일어나기")
	ok(collapse_card and Game.count("collapse_count") == 1 and not Game.has_flag("collapsed_now"), "쓰러짐 카드(event_collapse)와 쓰러짐 수 한 번")
	Game.state["blocked_until"] = 0.0


## 동네 지도(기획 18번): 데이터, [지도] -> 동네, 실제 누름(열린 곳·닫힌 곳), 이름표 안 겹침, 공짜 걷기, 동네 보기 -> 탈것 [가기].
func town_flow() -> void:
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/map/town_spots.json"))
	for d in ["npc_alley", "city_gate"]:
		var ids: Array = Places.list(d).map(func(p: Variant) -> String: return str((p as Dictionary)["id"]))
		var keys: Array = (spots[d] as Dictionary).keys()
		ok(ids.size() == keys.size() and keys.all(func(k: Variant) -> bool: return ids.has(k)), "장소 = 그림 좌표(%s %d곳)" % [d, ids.size()])
		var acts: Array = []
		for p in Places.list(d):
			for a in (p as Dictionary).get("actions", []):
				acts.append(str(a["id"]))
		ok(Rules.district(d)["actions"].all(func(a: Variant) -> bool: return acts.has(str(a["id"]))), "구역 행동이 모두 장소에(%s)" % d)
	ok(not Places.has_town("signal_tower") and not Places.has_town("engine_room"), "그림 없는 동네는 동네 지도 없음")
	main.board.close()
	await drain_talk(LEAVE)
	Game.state["district"] = "npc_alley"
	Game.state["place"] = "bungeoppang_stall"
	Game.state["blocked_until"] = 0.0
	main.refresh(true)
	await _click(main.frame.rail.button("map"))
	await get_tree().create_timer(0.3).timeout
	var ms: MapScreen = main.board._map_screen
	ok(main.board.current() == "town" and ms._title.visible and ms.title_text() == "NPC 골목", "[지도] 실제 누름: NPC 골목 동네 지도")
	ui_sizes(main.board)
	var mv := ms.map_view
	var rects: Array = []
	var lb := {}
	for c in mv.get_children():
		if c.has_meta("label"):
			rects.append((c as Control).get_rect())
			lb[str((c.get_meta("node") as Dictionary)["id"])] = c
	var overlaps := 0
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			overlaps += 1 if (rects[i] as Rect2).intersects(rects[j]) else 0
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if (rects[i] as Rect2).intersects(rects[j]):
				print("  겹침: %s / %s" % [lb.keys()[i], lb.keys()[j]])
	ok(rects.size() == 14 and overlaps == 0, "이름표 14개, 겹침 %d(상가 줄 엇갈림)" % overlaps)
	ok(lb["pharmacy"].has_meta("closed") and not lb["gukbap"].has_meta("closed"), "닫힌 곳 흐린 이름표+자물쇠, 열린 곳 단색")
	var far := 0
	for id in lb:   # 이름표·자물쇠 가운데가 그 장소 자리(town_spots.json, 건물 입구 앞)에서 이름표 한 줄(48픽셀) 안
		var d := ((lb[id] as Control).get_rect().get_center() - mv.zone_pos(str(id))).length()
		if d > 48.0:
			far += 1
			print("  자리 어긋남: %s %.0f" % [id, d])
	ok(far == 0 and mv.zone_pos("gukbap").distance_to(Vector2(0.26, 0.25) * mv.size) < 1.0, "이름표가 그림 자리(town_spots.json)에: 어긋남 %d" % far)
	ok(ms._dock.todo.visible, "아무것도 안 고르면 지도 아래 이번 주 할 일 칸")
	await _click(lb["gukbap"])
	await get_tree().create_timer(0.4).timeout
	var dc: DetailCard = ms._dock.card
	ok(dc != null and dc.docked and dc.title_text() == "시장 국밥집" and _dock_gold(ms) != null and _dock_gold(ms).text == Data.text("town.go_free") and not ms._dock.todo.visible,
		"열린 곳 누름: 지도 아래 붙은 세부 카드(이름, 할 것, [가기 · 공짜]), 할 일 칸은 숨김")
	await _click(lb["pharmacy"])
	await get_tree().create_timer(0.4).timeout
	ok(ms._dock.card != null and ms._dock.card.title_text() == "골목 약국" and _dock_gold(ms) == null, "닫힌 곳 누름: 아직 문을 안 열었어요 카드(금빛 단추 없음)")
	ui_sizes(main.board)
	await _click(lb["gukbap"])
	await get_tree().create_timer(0.5).timeout
	var money := int(Game.state["money"])
	var hunger := int(Game.state["hunger"])
	await _click(_dock_gold(ms))
	await get_tree().create_timer(1.4).timeout
	ok(str(Game.state["place"]) == "gukbap" and not main.board.is_open and int(Game.state["money"]) == money and int(Game.state["hunger"]) == hunger
		and main.frame.bottom.label("here").text.contains("시장 국밥집"), "[가기]: 공짜로 국밥집, 아래 바 장소 칸")
	await drain_talk(LEAVE)
	main.open_board("work")
	await get_tree().process_frame
	var wl: Array = Pages.build("work", "")["data_list"]["rows"]
	ok(not wl.is_empty() and not Pages.build("work", "").has("head_sub") and wl.all(func(r: Dictionary) -> bool: return str(r["tag"]) != ""), "일 판: 머리 줄 없이(위쪽 줄과 겹치지 않게) 줄마다 장소 꼬리표")
	main.board.close()
	Game.state["hunger"] = 60
	await main.do_action("food.bread3")
	ok(str(Game.state["place"]) == "bungeoppang_stall", "다른 장소의 밥을 고르면 그 장소로 옮겨 가서 함")
	await drain_talk(LEAVE)
	main.open_board("map", "city_gate")
	await get_tree().process_frame
	ms = main.board._map_screen
	ok(ms._peek.visible, "세계 지도 구역 시트에 [동네 보기]")
	await _click(main.board._map_screen._peek)
	await get_tree().create_timer(0.3).timeout
	ms = main.board._map_screen
	ok(main.board.current() == "town" and main.board.current_arg() == "city_gate" and ms.title_text().contains("시티 게이트"), "[동네 보기] -> 시티 게이트 동네 지도(미리 봄)")
	var conv: Control = null
	for c in ms.map_view.get_children():
		if c.has_meta("label") and str((c.get_meta("node") as Dictionary)["id"]) == "convenience":
			conv = c
	await _click(conv)
	await get_tree().create_timer(0.4).timeout
	var gg := _dock_gold(ms)
	ok(gg != null and gg.text.begins_with("가기 · ") and gg.text != Data.text("town.go_free"), "다른 동 장소 [가기]에 탈것 값: " + (gg.text if gg else ""))
	await _click(ms._back)
	await get_tree().process_frame
	ok(main.board.current() == "map" and main.board.current_arg() == "city_gate", "미리 본 동의 [‹ 도시 지도] -> 그 구역이 골라진 세계 지도")
	main.board.close()
	Acts.travel(Game, "city_gate", "walk", "convenience")
	ok(str(Game.state["place"]) == "convenience", "동네 보기에서 고른 장소로 바로 도착")
	Acts.travel(Game, "npc_alley", "walk")
	ok(str(Game.state["place"]) == "bus_stop", "사장님을 만난 뒤 동 사이 이동은 입구(버스정류장)에 섬")
	main.refresh(true)
	await drain_talk(LEAVE)


## 대화가 끝날 때까지 넘긴다(사건 카드는 확인). 카드를 봤으면 true.
## 실제 손가락처럼 그 단추 가운데에 누름·뗌을 넣는다.
func _click(c: Control, at: Vector2 = Vector2(-1, -1)) -> void:
	var pos := c.get_global_rect().get_center() if at.x < 0.0 else at
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		get_viewport().push_input(e, true)   # 화면 안 좌표 그대로
		await get_tree().process_frame


func drain_talk(prefer: String) -> bool:
	var card_seen := false
	for guard in 80:
		await get_tree().process_frame
		var card: EventCard = _find(main, "EventCard") as EventCard
		if card != null:
			card_seen = true
			card.done.emit()
			card.queue_free()
			continue
		var tv: TalkView = main.talk
		if not tv.visible:
			break
		if tv._box.has_choices:
			tv._box.picked.emit(_choice_index(tv, prefer))
		elif not tv._waiting:
			tv._advance()
	return card_seen


func _choice_index(tv: TalkView, want: String) -> int:
	if want == LEAVE:
		return maxi(0, tv._box._choices.get_child_count() - 1)
	var i := 0
	for b in tv._box._choices.get_children():
		if str(b.get_meta("text", (b as Button).text)).begins_with(want):
			return i
		i += 1
	return 0


func _dock_gold(ms: MapScreen) -> Button:
	if ms._dock.card == null or not is_instance_valid(ms._dock.card):
		return null
	var g: Array = ms._dock.card._gold_buttons()
	return g[0] if not g.is_empty() else null


func _find(root: Node, cls: String) -> Node:
	for c in root.find_children("*", "", true, false):
		var sc: Script = c.get_script()
		if sc != null and sc.get_global_name() == cls:
			return c
	return null


## 판 설명서 안의 글자가 "board.xxx"처럼 키 그대로 남았는지(ui_ko.json에 빠진 키).
func raw_keys(v: Variant, where: String, out: Array) -> void:
	if v is Dictionary:
		for k in v:
			raw_keys(v[k], where, out)
	elif v is Array:
		for x in v:
			raw_keys(x, where, out)
	elif v is String and RegEx.create_from_string("^[a-z_]+\\.[a-z_.]+$").search(v) != null and not (v as String).begins_with("job.") and not (v as String).begins_with("food.") and not (v as String).begins_with("res://"):
		out.append(where + ":" + v)


## 위 상태 세부 카드(기획 19번, 2026-12-16 밤 화면 예시): 칸 누름 -> 카드, 다른 칸 누름 -> 바로 바꿔 엶, 같은 칸 -> 닫힘.
## 아래 바 칸은 판(지금 장소에서 할 수 있는 것), 행동은 판의 금빛 단추 하나로.
func home2_cards() -> void:
	await get_tree().create_timer(0.3).timeout
	ok(Game.has_flag("press_hint_seen"), "첫 돈 카드 뒤 누름 안내 한 번(press_hint_seen)")
	ok(ResultBox.make() != null, "방금 한 일: 결과 카드 숫자 상자(전 -> 후)")
	await _click(main.top.cell("today"))
	await get_tree().create_timer(0.25).timeout
	var c1 := _find(main.over, "DetailCard") as DetailCard
	var t1 := c1.title_text() if c1 != null else ""
	ok(c1 != null and t1 != "", "날씨·날짜 알약 -> 세부 카드")
	await _click(main.top.cell("stress"))
	await get_tree().create_timer(0.3).timeout
	var c2: DetailCard = main.cards.card
	ok(main.cards.is_open() and c2 != c1 and c2.title_text() != t1, "카드가 열린 채 다른 칸 -> 그 칸 카드로 바로(%s)" % (c2.title_text() if c2 else ""))
	await _click(main.top.cell("stress"))
	await get_tree().create_timer(0.3).timeout
	ok(not main.cards.is_open(), "같은 칸 다시 -> 닫힘")
	var money0 := int(Game.state["money"])
	await _click(main.frame.bottom.button("here"))
	await get_tree().create_timer(0.4).timeout
	ok(main.board.is_open and main.board.owner_id == "here" and int(Game.state["money"]) == money0, "아래 바 장소 칸 -> 이곳에서 할 수 있는 것 판(바로 하지 않음)")
	ok(main.frame.bottom.button("here").get_theme_stylebox("normal") != main.frame.bottom.button("work").get_theme_stylebox("normal"), "고른 칸은 밝게")
	main.board.close()
	await get_tree().create_timer(0.3).timeout
	await _click(main.frame.rail.button("ask"))
	await get_tree().create_timer(0.3).timeout
	ok(main.cards.is_open() and main.cards.card.title_text() == Data.text("ask.title"), "도구 줄 [묻기] -> 지금 할 만한 것 카드")
	main.cards.close()
	await get_tree().create_timer(0.2).timeout
	ok(main.place._bubble.visible and main.place._bubble._text.text != "", "홈: 서 있는 주민의 한마디는 말풍선")
	ok(main.place.stand_rect().size.y >= main.frame.stage.size.y * 0.5, "홈: 서 있는 주민이 화면 절반 이상")
	ui_sizes(main.frame.hud)


## 보이는 글자는 18 이상(2026-12-16 촘촘한 홈: 이름표 18~20), 보이는 단추는 높이 56 이상(제작노트 5번).
func ui_sizes(root: Node) -> void:
	var small := 0
	var low := 0
	for c in root.find_children("*", "", true, false):
		if not (c is Control) or not (c as Control).is_visible_in_tree():
			continue
		if c is Label and (c as Label).get_theme_font_size("font_size") < 18:
			small += 1
			print("  작은 글: " + (c as Label).text.left(20))
		if c is Button and (c as Button).size.y < 56.0 and (c as Button).size.y > 0.0:
			low += 1
			print("  낮은 단추: %s %.0f" % [(c as Button).text.left(20), (c as Button).size.y])
	ok(small == 0, "글자 18 이상(%s)" % root.name)
	ok(low == 0, "단추 높이 56 이상(%s)" % root.name)


## 개발판 [다음 날 05시]: 하루 초기화, 아침 알림, 그리고 장면 차례(돌아왔을 때 -> 아침 묶음 -> 사장님이 어제를 기억).
func next_day() -> void:
	ok(not Clock.when_text(Clock.now() - 2.0 * 86400.0).begins_with(Data.text("time.today")), "지난날 알림은 '오늘'이 아니라 날짜(QA B3): " + Clock.when_text(Clock.now() - 2.0 * 86400.0))
	ok((Data.dict("script/hooks")["hooks"]["here.npc_alley"] as Array).has("boss_rent"), "집세 이야기를 놓치면 골목에 다시 들 때(QA B1)")
	var seen: Array = []
	main.talk.scene_started.connect(func(id: String) -> void: seen.append(id))
	Game.state["sleep_ready_at"] = Clock.now() + 3600.0
	main.dev.run("next_day")
	await get_tree().process_frame
	ok(Game.day() == 2, "다음 날 05시로 넘김: %d일째" % Game.day())
	ok(Rules.sleep_wait(Game.state, Clock.now()) <= 0.0, "다음 날엔 잠 차례가 돌아옴")
	ok(Game.count("job_count_today") == 0, "하루 횟수 초기화")
	var morning := 0
	for n in Game.state.get("notices", []):
		if bool((n as Dictionary).get("morning", false)):
			morning += 1
	ok(morning >= 2, "아침 알림(날씨 등) %d개" % morning)
	# 새 날 첫 접속: 아침 묶음(welcome_back, day2_morning)은 알림에만 접고 오늘 카드 하나만(홈까지 누름 줄이기)
	ok(main.board.is_open and main.board.owner_id == "today" and not main.talk.visible, "새 날 첫 접속: 오늘 카드 하나만(묶음 대화창 없음)")
	ok(Game.has_flag("morning_seen") and Game.away.is_empty() and int(Game.state.get("today_card_day", 0)) == Game.today(), "아침 묶음 효과는 돌고(morning_seen) 돌아왔을 때 묶음 비움")
	var folded := false
	for n in Game.state.get("notices", []):
		if str((n as Dictionary).get("text", "")).begins_with("체력이"):
			folded = true
	ok(folded, "돌아왔을 때 줄은 휴대폰 알림으로")
	ok(not seen.has("welcome_back") and not seen.has("day2_morning"), "묶음 장면은 화면에 안 뜸: " + str(seen))
	main.board.close()   # 오늘 카드를 닫으면 남은 훅(사장님이 어제를 기억)
	await get_tree().process_frame
	ok(main.talk.visible and main.talk.runner.scene_id == "day2_remember", "오늘 카드를 닫으면 사장님 장면: " + str(main.talk.runner.scene_id))
	await drain_talk("다른 일")
	ok(Game.has_flag("boss_remembered") and Game.has_flag("morning_seen"), "둘째 날 플래그")
	main.show_place()
	await get_tree().process_frame
	ok(not (main.board.is_open and main.board.owner_id == "today"), "오늘 카드는 하루 한 번만")
	await drain_talk(LEAVE)
	main.board.close()
	# 일·밥·쉬기 표 줄 목록(2026-12-17 A): 장소 상관없이 한 목록, 다른 동은 지도 판, 같은 동은 바로 실행
	var away := PagesAway.cards("job", Game.state, Game.weather())
	var wrows: Array = Pages.build("work", "")["data_list"]["rows"]
	var far := wrows.filter(func(r: Dictionary) -> bool: return (r["cmd"] as Dictionary).has("ride"))
	var near := wrows.filter(func(r: Dictionary) -> bool: return (r["cmd"] as Dictionary).has("act"))
	ok(not away.is_empty() and far.size() == away.size() and not near.is_empty() and not Pages.build("work", "").has("tabs"), "일 목록: 여기 %d · 다른 동 %d 한 목록(칸 줄 없음)" % [near.size(), far.size()])
	ok(wrows.all(func(r: Dictionary) -> bool: return str(r["money_text"]).begins_with("+") and (r["fx"] as Array).size() >= 2), "일 줄: 수입 +값, 체력·배고픔 효과")
	main.open_board("work")
	await get_tree().process_frame
	main.run_cmd(far[0]["cmd"])
	ok(main.board.owner_id == "map" and main.board.current_arg() == str(far[0]["cmd"]["ride"]), "다른 동 줄 -> 지도 판(그 구역 골라 둠)")
	main.board.close()
	var rrows: Array = Pages.build("rest", "")["data_list"]["rows"]
	ok(rrows.size() == 1 and str(rrows[0]["id"]) == "sleep" and (rrows[0]["fx"] as Array).any(func(f: Dictionary) -> bool: return str(f["k"]) == "energy"), "쉬기 목록: 잠 줄(체력 효과)")
	var ja := Pages.build("app", "jobs")
	var first_here := {}
	for c in ja["cards"]:
		if (c["cmd"] as Dictionary).has("detail"):
			first_here = c
			break
	ok(not first_here.is_empty() and str((ja["cards"][0]["cmd"] as Dictionary).keys()[0]) == "detail", "일자리 앱: 여기 일이 먼저")
	main.open_board("phone", "", true)
	main.board.open_detail("app", "jobs")
	main.board._cmd(first_here["cmd"])
	ok(main.board.owner_id == "phone" and main.board.current() == "job", "앱의 여기 카드 -> 휴대폰 판 안에서 일 세부")
	main.board.back()
	ok(main.board.current() == "phone", "[‹]는 휴대폰으로(QA B7)")
	# 모스폰 기기(2026-12-16 진짜 휴대폰 모양)
	var pscr: PhoneScreen = main.board._phone
	ok(pscr != null and not main.board._panel.visible and pscr._home.visible and pscr._frame.texture != null, "휴대폰: 판 틀 대신 기기 그림, 홈 화면(배경화면 없음)")
	ui_sizes(main.board)
	Game.state["notices"] = []
	Game.state["unread"] = 0
	for i in 3:
		Game.notify("같은 소식")
	Game.notify("다른 소식")
	main.board.refresh()
	await get_tree().process_frame
	var badge: Control = pscr._bell.get_node("Badge")
	ok(badge.visible and (badge.get_child(0) as Label).text == "4", "종 위 새 알림 수 숫자(4)")
	var sum_l := pscr._home.find_child("summary", true, false) as Label
	ok(sum_l != null and sum_l.text == PagesPhone.summary(4), "시계 위젯 줄과 종 숫자가 같은 값: " + (sum_l.text if sum_l != null else "없음"))
	ok(not pscr._home.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return (l as Label).text == Data.text("phone.apps.news")), "독의 소식 앱 없음")
	var dev_c := (pscr._device.position.x * 2.0 + pscr._device.size.x) - pscr.size.x
	ok(absf(dev_c) <= 1.0, "휴대폰 가로 가운데(좌우 여백 같음): 차 %.1f" % dev_c)
	var nw := PagesPhone.news(Game.state)
	var texts: Array = (nw["news"] as Array).map(func(r: Dictionary) -> String: return str(r.get("text", "")) + str(r.get("same", "")))
	ok(texts.has("같은 소식×3") and texts.has("다른 소식"), "소식 목록: 같은 글은 한 줄 ×n " + str(texts))
	ok(str((nw["news"] as Array)[1].get("when", "")) == Data.text("time.now"), "소식 목록: 상대 시각(지금)")
	await click_node(pscr._bell)   # 실제 누름
	await get_tree().create_timer(0.4).timeout
	ok(pscr._notice.is_open and int(Game.state["unread"]) == 0 and not badge.visible, "종을 누르면 알림 목록이 내려오고 읽음 처리(종 숫자 없음)")
	sum_l = pscr._home.find_child("summary", true, false) as Label   # 읽음 처리 뒤 홈이 새로 그려짐(main_acts notices_read)
	ok(sum_l != null and sum_l.text == PagesPhone.summary(0) and pscr._notice._panel.position.y == 0.0, "열면 위젯 줄도 같이 0, 목록은 제자리(넘침 없음)")
	var rows := pscr._notice._body.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	ok(rows.size() >= 3, "알림 목록 줄 %d" % rows.size())
	var xb: Button = pscr._notice.find_child("Close", true, false)
	ok(xb != null and xb.size == Vector2(88, 88), "알림 목록 닫기 단추 Close 88")
	await click_node(xb)
	await get_tree().create_timer(0.4).timeout
	ok(not pscr._notice.is_open and not pscr._notice.visible, "닫기 누르면 알림 목록이 위로 올라가 사라짐")
	var gl: Control = pscr._close
	ok(gl != null and (gl as Control).size == Vector2(88, 88), "휴대폰 닫기 단추 Close 88")
	Game.notify("새 소식 하나")
	main.board.refresh()
	await get_tree().process_frame
	ok((pscr._bell.get_node("Badge").get_child(0) as Label).text == "1" and pscr._home.find_child("summary", true, false).text == PagesPhone.summary(1), "새 소식 1: 종과 위젯 같은 값")
	main.board._cmd({"detail": ["app", "news"]})
	await get_tree().process_frame
	ok(int(Game.state["unread"]) == 0 and pscr._app.visible, "소식 앱 쪽을 열면 새 알림 0, 앱 화면")
	pscr.home_pressed.emit()
	ok(main.board.current() == "phone" and pscr._home.visible, "홈 막대: 앱이면 홈 화면")
	pscr.home_pressed.emit()
	ok(not main.board.is_open, "홈 막대: 홈 화면이면 닫기")
	await get_tree().create_timer(0.3).timeout
	ok(not main.board.visible, "닫으면 넣는 움직임 뒤 숨김")


## 실제 누름(누름·뗌 두 번)을 단추 가운데에 넣는다(고도_코딩규칙 14번 끝 칸).
func click_node(n: Control) -> void:
	var p := n.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		get_viewport().push_input(e, true)
		await get_tree().process_frame


## 주간 정산: 첫 정산 일할 -> 모자라면 외상 장부 -> 첫 정산서 카드(카드만) -> 사장님 한마디. 두 번째는 다 내고 신용 +.
func settle_flow() -> void:
	var seen: Array = []
	main.talk.scene_started.connect(func(id: String) -> void: seen.append(id))
	Game.away.clear()
	Game.state["start_day"] = Game.today() - 3
	Game.state["money"] = 10000
	var owed0 := int(Game.state.get("owed", 0))
	Days.settle(Game, Game.today())
	ok(int(Game.state["money"]) == 0 and int(Game.state["owed"]) - owed0 == 17800, "첫 정산 2만 7,800 중 1만 내고 1만 7,800 외상: 외상 +%d" % (int(Game.state["owed"]) - owed0))
	var book: Array = Game.state.get("ledger", [])
	ok(not book.is_empty() and int((book[-1] as Dictionary)["n"]) == 17800, "외상 장부에 정산 모자람 기록")
	ok(Game.has_flag("settle_ready") and ScriptDB.hook_scene("here.any", Game) == "event_first_settle", "첫 정산서 차례: " + ScriptDB.hook_scene("here.any", Game))
	main.show_place()
	await get_tree().process_frame
	ok(_find(main, "EventCard") != null and not main.talk._box.visible, "첫 정산서는 대화창 없이 카드만")
	await drain_talk("고맙")
	ok(Game.has_flag("first_settled") and not Game.has_flag("settle_ready"), "첫 정산서를 보면 first_settled")
	ok(seen.has("settle_boss"), "골목에서 사장님 정산 한마디: " + str(seen))
	var credit0 := int(Game.state["credit"])
	Game.state["money"] = 1000000
	Days.settle(Game, Game.today())
	ok(int(Game.state["money"]) == 1000000 - 65000 and int(Game.state["credit"]) == credit0 + 10, "두 번째 정산 6만 5천 다 내고 신용 +10")
	ok(ScriptDB.hook_scene("here.any", Game) == "noti_settle_weekly", "두 번째부터는 정산 알림")
	await get_tree().process_frame
	# 앱 목록(동작만, 배치는 따로)
	var ph := PagesPhone.home(Game.state, "cloudy")
	ok((ph["apps"] as Array).size() == 2 and (ph["dock"] as Array).is_empty(), "1나 휴대폰: 격자 2개(맛집·일자리), 독 자리 없음(소식은 종 알림 목록)")
	var food := Menus.food_rows(Game.state, "cloudy")
	ok(not food.is_empty() and ((food[0] as Dictionary)["cmd"] as Dictionary).has("act"), "맛집: 지금 구역 집이 먼저, 바로 먹기")
	var has_ride := false
	for r in food:
		has_ride = has_ride or ((r as Dictionary)["cmd"] as Dictionary).has("ride")
	ok(has_ride, "맛집: 다른 구역 집은 가기")
	var jobs := Menus.job_rows(Game.state, "cloudy")
	var delivery := false
	for r in jobs:
		delivery = delivery or str(((r as Dictionary)["cmd"] as Dictionary).get("act", "")) == "job.delivery"
	ok(delivery, "일자리: 배달은 어디서나 바로")
	var led := Menus.ledger(Game.state)
	ok((led["lines"] as Array).size() == 4 and not (led["entries"] as Array).is_empty(), "외상 장부 쪽: 규칙 3줄 + 신용, 기록")


func save_check() -> void:
	var before := int(Game.state.get("money", 0))
	main.dev.run("m1000")
	ok(int(Game.state["money"]) == before + 10000000, "돈 +1,000만")
	Game.save_game()
	var saved := int(Game.state["money"])
	Game.state = {}
	ok(Game.load_game() and int(Game.state["money"]) == saved, "저장 읽기")
	SaveStore.write({"version": 1, "money": 5})
	ok(not Game.load_game(), "옛 저장(1단계 옛 규칙)은 읽지 않음")
