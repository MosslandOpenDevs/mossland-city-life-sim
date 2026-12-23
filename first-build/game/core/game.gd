extends Node
## 게임 상태(오토로드 Game). 저장 자료 하나(state)와 지금 도시 신호(city)를 쥔다.
## 행동(일·밥·잠·이동)은 Acts가 이 상태를 바꾸고, 대본 효과(EffectCmd)는 아래 함수들로 바꾼다.
## 화면에 알릴 일은 events(저장 안 함)에 쌓고, main이 차례로 꺼내 사건 카드·장면으로 보인다.
## 시간 흐름(새 날, 정산, 돌아왔을 때)은 Days(core/days.gd).

signal changed
signal money_moved(delta: int)
signal noticed(notice: Dictionary)
signal traveled(result: Dictionary)
signal acted(result: Dictionary)   # 대본 효과 act로 한 행동(main이 홈 단추와 같은 반응을 붙임)
signal ui_shown(what: String)      # 대본 효과 ui show <이름>

const SAVE_VERSION := 2
const KEEP_NOTICES := 40
const KEEP_LOG := 60

var state: Dictionary = {}
var last_result: Dictionary = {}   # 방금 한 행동 전·후(결과 카드 숫자 상자, 기획 19번 R1~R3). 저장하지 않는다
var city: Dictionary = {}
var events: Array = []   # {"hook": 훅 이름, "fallback": 장면이 없을 때 낼 개발 카드, "shake": bool}
var ui_requests: Array = []   # 대본 효과 ui open <이름>(이름·나이 서류, travel:<구역>). 화면 쪽이 꺼내 쓴다.
var dev_weather := ""         # 개발판에서 고른 날씨(비어 있으면 도시 신호). 저장 안 함
var away: Dictionary = {}     # 돌아왔을 때 묶음 {hours, settles, total, owed}(저장 안 함). welcome_back 뒤 main이 비운다.


func load_game() -> bool:
	var d: Dictionary = SaveStore.read()
	if d.is_empty() or int(d.get("version", 0)) != SAVE_VERSION:
		return false   # 옛 저장(1단계 옛 규칙)은 읽지 않고 새로 시작한다
	state = d
	Clock.dev_offset = float(state.get("dev_offset", 0.0))
	if not state.has("bag"):   # 가방 전에 만든 저장: 방을 얻었으면 열쇠
		state["bag"] = {"room_key": 1} if has_flag("day1_roomed") else {}
	return true


func new_game(p_name: String, age: int) -> void:
	var s := Rules.start()
	var t := Clock.today()
	var now := Clock.now()
	state = {
		"version": SAVE_VERSION, "created": now,
		"start_day": t, "last_day": t,
		"player": {"name": p_name, "age": age},
		"money": int(s.get("money", 0)), "owed": 0,
		"energy": float(s.get("energy", 100)), "energy_at": now,
		"hunger": int(s.get("hunger", 0)), "stress": int(s.get("stress", 0)), "sick": 0,
		"district": str(s.get("start_district", "city_gate")),
		"home": str(s.get("home_district", "npc_alley")), "room": str(s.get("home_room", "jjokbang")), "car": "",
		"sleep_ready_at": 0.0, "blocked_until": 0.0,
		"flags": {}, "counts": {}, "vars": {}, "likes": {}, "seen": {},
		"day_counts": {}, "day_weather": {}, "yesterday": {},
		"notices": [], "unread": 0, "log": [], "last_pay": 0, "ledger": [], "bag": {},
		"credit": int(Data.dict("numbers/bank").get("credit_start", 600)), "settles": 0, "last_active": now,
		"dev_offset": Clock.dev_offset, "city_cache": city,
	}
	events.clear()
	ui_requests.clear()
	away.clear()
	note_weather()
	notify(Data.text("notice.room", {"name": p_name}), {"travel": str(s.get("home_district", "npc_alley"))})
	state["unread"] = 0   # 첫 알림은 도착 장면(day1_arrive)이 직접 보여 준다
	save_game()
	changed.emit()


## 이민 서류(이름·나이). 시작 때 기본값으로 만든 상태에 덮어쓴다.
func set_player(p_name: String, age: int) -> void:
	state["player"] = {"name": p_name, "age": age}
	var list: Array = state.get("notices", [])
	if not list.is_empty():
		(list[0] as Dictionary)["text"] = Data.text("notice.room", {"name": p_name})
	save_game()
	changed.emit()


func wipe() -> void:
	SaveStore.remove()
	state = {}
	events.clear()
	ui_requests.clear()
	away.clear()
	Clock.dev_offset = 0.0


func save_game() -> void:
	if not state.is_empty():
		state["dev_offset"] = Clock.dev_offset
		SaveStore.write(state)


func today() -> int:
	return Clock.today()


## 도착한 날이 1.
func day() -> int:
	return today() - int(state.get("start_day", today())) + 1


func player_name() -> String:
	return str((state.get("player", {}) as Dictionary).get("name", Data.text("player.default_name")))


func set_city(c: Dictionary) -> void:
	city = c
	if str(c.get("source", "")) == "live":
		Clock.sync_to(str(c.get("generated_at", "")))
		if not state.is_empty():
			state["city_cache"] = c
	note_weather()
	changed.emit()


func weather() -> String:
	return dev_weather if dev_weather != "" else str(city.get("weather", "cloudy"))


## 흐른 시간만큼 체력을 채우고 지나간 오전 5시를 처리한다(Days). 넘긴 날 수.
func catch_up() -> int:
	var n := Days.catch_up(self)
	if n > 0:
		save_game()
		changed.emit()
	return n


# ---- 대본 효과와 Acts가 부르는 것들 ----

## 돈을 넣거나 뺀다. what은 장부(은행 앱 거래 내역)에 남는 이름.
func add_money(n: int, what: String = "") -> void:
	if n == 0:
		return
	state["money"] = int(state.get("money", 0)) + n
	var book: Array = state["log"]
	book.append({"t": Clock.now(), "n": n, "what": what})
	while book.size() > KEEP_LOG:
		book.pop_front()
	money_moved.emit(n)
	changed.emit()


## 외상 장부(이자 없음). n이 +면 적고 -면 갚는다. what은 장부 줄 이름.
func add_debt(n: int, what: String = "") -> void:
	var before := int(state.get("owed", 0))
	state["owed"] = maxi(0, before + n)
	var real := int(state["owed"]) - before
	if real != 0:
		var book: Array = state.get("ledger", [])
		book.append({"t": Clock.now(), "n": real, "what": what})
		while book.size() > int(Data.dict("numbers/bank").get("ledger_keep", 30)):
			book.pop_front()
		state["ledger"] = book
	changed.emit()


func add_bar(bar: String, n: int) -> void:
	if bar == "energy" or bar == "stamina":   # 원고는 체력을 stamina라 쓴다
		var now := Clock.now()
		state["energy"] = clampf(Rules.energy_now(state, now) + n, 0.0, Rules.energy_max(state))
		state["energy_at"] = now
	elif bar == "hunger" or bar == "stress":
		state[bar] = clampi(int(state.get(bar, 0)) + n, 0, 100)
	elif bar == "sick":
		state["sick"] = clampi(int(state.get("sick", 0)) + n, 0, 10)
	else:
		push_error("모르는 막대: " + bar)
		return
	changed.emit()


func add_like(who: String, n: int) -> void:
	var likes: Dictionary = state["likes"]
	likes[who] = int(likes.get(who, 0)) + n


func set_flag(flag_name: String, on: bool) -> void:
	var flags: Dictionary = state["flags"]
	if on:
		flags[flag_name] = true
	else:
		flags.erase(flag_name)


## 가방(data/world/items.json). 대본 item add로 들어오고, 먹으면 하나 없어진다.
func add_item(id: String, n: int = 0) -> void:
	var bag: Dictionary = state.get("bag", {})
	var it: Dictionary = (Data.dict("world/items").get("items", {}) as Dictionary).get(id, {})
	var c := int(bag.get(id, 0)) + (n if n != 0 else int(it.get("count", 1)))
	if c > 0:
		bag[id] = c
	else:
		bag.erase(id)
	state["bag"] = bag
	changed.emit()


func item_count(id: String) -> int:
	return int((state.get("bag", {}) as Dictionary).get(id, 0))


func has_flag(flag_name: String) -> bool:
	return (state.get("flags", {}) as Dictionary).has(flag_name)


func set_var(var_name: String, value: String) -> void:
	var vars: Dictionary = state["vars"]
	vars[var_name] = value


## 횟수. 하루별로도 센다(어제 가장 많이 한 알바를 고르려고).
func add_count(count_name: String, n: int) -> void:
	var counts: Dictionary = state["counts"]
	counts[count_name] = int(counts.get(count_name, 0)) + n
	var dc: Dictionary = state["day_counts"]
	var key := str(today())
	if not dc.has(key):
		dc[key] = {}
	var todays: Dictionary = dc[key]
	todays[count_name] = int(todays.get(count_name, 0)) + n


func set_count(count_name: String, n: int) -> void:
	var counts: Dictionary = state["counts"]
	counts[count_name] = n


func count(count_name: String) -> int:
	return int((state.get("counts", {}) as Dictionary).get(count_name, 0))


func mark_seen(scene_id: String) -> void:
	var seen: Dictionary = state["seen"]
	var info: Dictionary = seen.get(scene_id, {})
	var t := today()
	var today_n := int(info.get("today", 0)) if int(info.get("day", -1)) == t else 0
	seen[scene_id] = {"last": t, "times": int(info.get("times", 0)) + 1, "day": t, "today": today_n + 1, "at": Clock.now(), "first": float(info.get("first", info.get("at", Clock.now())))}


## 휴대폰 알림. go는 [가기] 단추가 할 일(예: {"travel": "npc_alley"}). morning이면 오늘 아침 묶음.
## 대본 효과 ui show <이름>: 화면 조각을 나타나게 한다(저장되는 플래그 ui_<이름>). phone_button = 오른쪽 줄 [휴대폰].
func show_ui(what: String) -> void:
	set_flag("ui_" + what, true)
	ui_shown.emit(what)


func notify(text: String, go: Dictionary = {}, morning: bool = false) -> void:
	var n := {"t": Clock.now(), "text": text, "go": go, "day": today(), "morning": morning}
	var list: Array = state["notices"]
	list.append(n)
	while list.size() > KEEP_NOTICES:
		list.pop_front()
	state["unread"] = int(state.get("unread", 0)) + 1
	noticed.emit(n)
	changed.emit()


func read_notices() -> void:
	state["unread"] = 0
	changed.emit()


func latest_notice() -> Dictionary:
	var list: Array = state.get("notices", [])
	return list.back() if not list.is_empty() else {}


func push_event(e: Dictionary) -> void:
	events.append(e)


func pop_event() -> Dictionary:
	return events.pop_front() if not events.is_empty() else {}


# ---- 안쪽 ----

func note_weather() -> void:
	if state.is_empty() or city.is_empty():
		return
	var dw: Dictionary = state["day_weather"]
	dw[str(today())] = weather()
