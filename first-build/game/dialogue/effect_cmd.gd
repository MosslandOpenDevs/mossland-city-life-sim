class_name EffectCmd
extends RefCounted
## 대본 효과 글을 실행한다(시나리오 작가 표의 효과 모양 그대로). 여러 개는 ; 로 잇는다.
##   act job.stall | act food.bread3 | act use.<물건>(장소 화면 행동을 그대로 한다: 체력·배고픔·돈·횟수·첫 돈 사건까지.
##     한 뒤 game.acted(결과)를 알려 화면이 홈 단추와 같은 반응(돈 튀기, after.<행동> 훅)을 붙인다)
##   ui show phone_button(오른쪽 줄 [휴대폰]이 빨간 1과 나타남) | money +{pay.stall} | debt +{price.bread3}
##   bar hunger -{food.bread3.hunger}(energy·hunger·stress) | like boss +2 | flag 이름 | flag_clear 이름 | var 이름="글"
##   count 이름 +1 | count 이름 =0 | travel 구역 탈것(이동) | ui open 이름(화면 열기) | ui highlight 이름(첫 판에서는 무시)
##   item add 물건(가방에 넣기, data/world/items.json의 count만큼)
## 수 자리에는 숫자나 {수치.이름}을 쓴다. 게임 쪽 함수는 game(오토로드 Game)에 있다.
## 알바·밥을 대본에서 시킬 때는 act를 쓴다(숨은 몫과 사건을 코드가 붙임). money/bar로 쓰면 적힌 만큼만 바뀐다.

const KINDS := ["act", "travel", "money", "debt", "bar", "like", "flag", "flag_clear", "var", "count", "ui", "end_day", "item"]


static func split(src: String) -> Array:
	var out: Array = []
	var cur := ""
	var in_quote := false
	for c in src:
		if c == "\"":
			in_quote = not in_quote
		if c == ";" and not in_quote:
			if cur.strip_edges() != "":
				out.append(cur.strip_edges())
			cur = ""
		else:
			cur += c
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out


static func run(src: String, game, nums: Dictionary) -> void:
	for cmd in split(src):
		var err := _one(str(cmd), game, nums, true)
		if err != "":
			push_error("대본 효과 오류: \"%s\" (%s)" % [cmd, err])
	if game != null:
		game.changed.emit()


## 검사용(실행하지 않고 모양만 본다). 오류 글 목록.
static func check(src: String, nums: Dictionary) -> Array:
	var errs: Array = []
	for cmd in split(src):
		var err := _one(str(cmd), null, nums, false)
		if err != "":
			errs.append("%s (%s)" % [cmd, err])
	return errs


static func _one(cmd: String, game, nums: Dictionary, apply: bool) -> String:
	var parts := cmd.split(" ", false)
	var head := parts[0]
	if not KINDS.has(head):
		return "모르는 효과"
	match head:
		"act":
			if parts.size() < 2:
				return "행동 아이디가 필요"
			var kind := parts[1].get_slice(".", 0)
			var key := parts[1].get_slice(".", 1)
			var items: Dictionary = Data.dict("world/items").get("items", {})
			if not (parts[1] == "sleep" or (kind == "job" and not Rules.job(key).is_empty()) or (kind == "food" and not Rules.food(key).is_empty())
					or (kind == "use" and items.has(key))):
				return "모르는 행동 " + parts[1]
			if apply:
				var r: Dictionary = Acts.use_item(game, key) if kind == "use" else Acts.do_action(game, parts[1])
				r["act"] = parts[1]
				if game.has_signal("acted"):
					game.acted.emit(r)
		"travel":
			if parts.size() < 3 or Rules.district(parts[1]).is_empty():
				return "travel 구역 탈것 모양이 아님"
			if apply:
				Acts.travel(game, parts[1], parts[2])
		"money", "debt":
			var n: Variant = _amount(parts, 1, nums)
			if n == null:
				return "수 자리가 틀림"
			if apply:
				if head == "money":
					game.add_money(int(n), "")
				else:
					game.add_debt(int(n))
		"bar", "like":
			if parts.size() < 3:
				return "이름과 수가 필요"
			var n: Variant = _amount(parts, 2, nums)
			if n == null:
				return "수 자리가 틀림"
			if apply:
				if head == "bar":
					game.add_bar(parts[1], int(n))
				else:
					game.add_like(parts[1], int(n))
		"flag", "flag_clear":
			if parts.size() < 2:
				return "플래그 이름이 필요"
			if apply:
				game.set_flag(parts[1], head == "flag")
		"var":
			var body := cmd.substr(4).strip_edges()
			var eq := body.find("=")
			if eq <= 0:
				return "var 이름=\"글\" 모양이 아님"
			if apply:
				game.set_var(body.left(eq).strip_edges(), body.substr(eq + 1).strip_edges().trim_prefix("\"").trim_suffix("\""))
		"count":
			if parts.size() < 3:
				return "이름과 수가 필요"
			var n: Variant = _amount(parts, 2, nums)
			if n == null:
				return "수 자리가 틀림"
			if apply:
				if parts[2].begins_with("="):
					game.set_count(parts[1], int(n))
				else:
					game.add_count(parts[1], int(n))
		"ui":
			if parts.size() < 3 or not ["highlight", "open", "show"].has(parts[1]):
				return "ui highlight|open|show 이름 모양이 아님"
			if apply and parts[1] == "open":
				game.ui_requests.append(parts[2])
			elif apply and parts[1] == "show":
				game.show_ui(parts[2])
		"item":
			if parts.size() < 3 or parts[1] != "add" or not (Data.dict("world/items").get("items", {}) as Dictionary).has(parts[2]):
				return "item add 물건 모양이 아님(items.json에 있는 물건)"
			if apply:
				game.add_item(parts[2])
		"end_day":
			pass
	return ""


## "+{like.talk}", "-3", "=0" -> 부호를 붙인 수. 틀리면 null.
static func _amount(parts: PackedStringArray, idx: int, nums: Dictionary) -> Variant:
	if idx >= parts.size():
		return null
	var t := parts[idx]
	var neg := false
	if t.begins_with("+") or t.begins_with("="):
		t = t.substr(1)
	elif t.begins_with("-") or t.begins_with("−"):
		neg = true
		t = t.substr(1)
	var v: float = 0.0
	if t.begins_with("{") and t.ends_with("}"):
		var key := t.substr(1, t.length() - 2)
		if not nums.has(key):
			return null
		v = float(nums[key])
	elif t.is_valid_float():
		v = t.to_float()
	else:
		return null
	return int(round(-v if neg else v))
