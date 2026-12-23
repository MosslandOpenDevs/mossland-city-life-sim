class_name MainMoves
extends RefCounted
## main.gd에서 떼어 낸 "판 맞춤·이동·돈 반응" 길(2026-12-16 UI 점검 회의 다-1·다-2).
## - 장소가 바뀌는 길은 모두 한 함수(go_place): 짧은 어둠 -> 장소 칩 바뀜 -> 한 줄. 동네 안 걷기, 다른 장소의 일·밥·잠도 같다.
## - 동 사이 이동(travel)은 핀이 미끄러진 뒤 같은 어둠 -> 장소 -> 한 줄.
## - 돈이 바뀌면 어느 길이든 위 띠가 세어 오르내리고, 일어난 자리에서 숫자가 튄다(money_moved 하나로 모음).

var m   # main(타입 없이: main의 함수·변수를 부름)
var _money_acc := 0
var _money_pending := false


func _init(main_node) -> void:
	m = main_node


## 판이 열린 채 안내 대화가 나오면 판을 대화창 밖으로 줄인다(대화창이 위면 판 위 끝을, 아래면 판 아래 끝을).
func fit_board() -> void:
	var talk: TalkView = m.talk
	var board: Board = m.board
	var t := float(UiStyle.num("hud_top_h"))   # 위 상태 두 줄 아래(셋째 줄 타이머 알약은 판이 덮어도 됨: 지도 칸을 줄이지 않게)
	var b := float(UiStyle.num("bar_h"))
	if board._map_screen != null:   # 지도는 아래 바까지 덮는 큰 판(동네 지도 그림이 잘려 장소가 안 보이지 않게)
		b = 0.0
	var box: Control = talk._box
	if talk.visible and box.visible and board.is_open:
		var need := (box as DialogueBox).extent() + float(UiStyle.num("margin")) * 2.0
		if talk._box_top:
			t += need
		else:
			b += need
	if board.top_inset != t or board.bottom_inset != b:
		board.top_inset = t
		board.bottom_inset = b
		board._layout()


## 토스트 자리: 위 상태 바로 아래, 도구 줄 왼쪽까지(2026-12-16 밤 화면 예시 스타일).
func place_toast() -> void:
	var top: TopBar = m.top
	Toast.top_y = maxf(top.get_global_rect().position.y + top.bottom_y() + 8.0, m.place.board_bottom() + 8.0 if m.place.board_bottom() > 0.0 else 0.0)   # 상황 판 제목을 칩이 가리지 않게
	Toast.right_x = m.frame.rail.get_global_rect().position.x - 12.0


## 돈이 바뀜(Game.money_moved): 한 틀 안의 변화를 모아 한 번 튄다(일당과 외상 갚기가 한 숫자로).
func on_money(delta: int) -> void:
	m.top.refresh()
	_money_acc += delta
	if not _money_pending:
		_money_pending = true
		_flush_money.call_deferred()


## 튀는 자리: 판이면 금빛 단추 위, 대화 중이면 주민 머리 위(없으면 대화창 위), 그 밖은 장면의 말풍선·주민 자리.
func _flush_money() -> void:
	_money_pending = false
	var d := _money_acc
	_money_acc = 0
	if d == 0 or Game.state.is_empty():
		return
	var board: Board = m.board
	var talk: TalkView = m.talk
	if board.is_open and board._map_screen == null and board._phone == null:
		board.pop_money(d)
	elif talk.visible and talk._mode != "intro":
		talk.pop_money(d)
	else:
		m.place.pop_money(d)


## 장소 바꾸기 한 길: 짧은 어둠 -> apply(상태 바꿈) -> 장소 칩 바뀜 -> 어둠 걷힘 -> 한 줄. apply가 false면 어둠만 걷는다.
func go_place(apply: Callable, line: String) -> bool:
	var frame: HomeFrame = m.frame
	await frame.dim_out()
	var ok: bool = apply.call()
	m.refresh(true)
	frame.slide_in_place()
	if ok and line != "":
		Toast.show_text(line)
	return ok


## 다른 장소의 일·밥·잠: 그 장소로 걸어가는 같은 전환을 먼저(누름 수 그대로).
func walk_for_action(at: String) -> void:
	var name := str(Places.find(str(Game.state.get("district", "")), at).get("name", ""))
	await go_place(func() -> bool:
		Game.state["place"] = at
		return true, Data.text("town.walk", {"place": name}))


## 동네 안 걷기(공짜): 핀이 곧게 미끄러지고, 같은 전환. 들어서면 그 동 훅(here.<구역>)을 한 번 본다.
func walk_to(pid: String) -> void:
	if m._sliding:
		return
	m._sliding = true
	await m.board.slide_to(pid)
	m.board.close()
	var r := {}   # 람다는 값을 복사해 잡으니 사전을 채운다(다시 대입하면 밖에서 안 보임)
	var ok: bool = await go_place(func() -> bool:
		r.merge(Acts.walk_to(Game, pid), true)
		return bool(r.get("ok", false)), "")
	m._sliding = false
	if not ok:
		Sfx.play("fail")
		Toast.show_text(str(r.get("reason", "")))
		return
	Toast.show_text(Data.text("town.walk", {"place": str(r["name"])}))
	if not m.talk.visible:
		m._play_hook("here." + str(Game.state.get("district", "")))


## 동 사이 이동(지도 판의 [이동]): 핀이 길을 따라 미끄러진 뒤 어둠 -> Acts.travel(-> on_traveled에서 장소·한 줄).
func travel(cmd: Dictionary) -> void:
	if m._sliding:
		return
	var board: Board = m.board
	if board.is_open and board.map_view != null:
		m._sliding = true
		await board.slide_to(str(cmd["travel"]))
		await m.frame.dim_out()
		m._sliding = false
	var r := Acts.travel(Game, str(cmd["travel"]), str(cmd.get("vehicle", "walk")), str(cmd.get("place", "")))
	if not bool(r.get("ok", true)):
		m.frame.slide_in_place()   # 못 갔으면 어둠만 걷음
		Sfx.play("fail")
		Toast.show_text(str(r.get("reason", "")))


func on_traveled(r: Dictionary) -> void:
	m.board.close()
	m._auto_phone = false
	if m.talk.visible:
		m.frame.slide_in_place()   # 대화 중 이동: 어둠은 바로 걷는다(연출은 대화 뒤)
		m._travel = r
		return
	travel_juice(r)


## 이동 연출: 어둠이 걷히며 장소, 위에 "걷기 · 체력 −6" 한 줄. 집에 체력 0으로 닿으면 원고 home_zero_sleep.
func travel_juice(r: Dictionary) -> void:
	var cost := ActionRow.preview_text(r)
	Toast.show_text(Data.text("toast.travel", {"vehicle": str(r["name"]), "cost": cost}) if cost != "" else Data.text("toast.travel_free", {"vehicle": str(r["name"])}))
	if r.has("slept"):
		await m.frame.sleep_fade()
	if Game.has_flag("home_zero"):
		m._play_hook("after.travel")
		if Game.has_flag("home_zero"):
			Game.set_flag("home_zero", false)
			Toast.show_text(Data.text("toast.slept_on_arrive" if r.has("slept") else "toast.arrive_zero"))
	m.refresh(true)
	m.frame.slide_in_place()
	for e in Game.events:
		m._hooks.append(e)
	Game.events.clear()
	if not m._hooks.is_empty():
		m._run_hooks()
		return
	if m._play_hook("here.any") or m._play_hook("here." + str(r["to"])):
		return
	if not bool(r.get("arrived_zero", false)):
		m._play_hook("after.travel")
