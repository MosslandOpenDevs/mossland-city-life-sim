class_name DialogueRunner
extends RefCounted
## 장면을 한 줄씩 돌린다. 화면 없이도 돈다(시험 스크립트도 이것을 쓴다).
## next_step()이 주는 것:
##   {"kind": "line", who, name, style, face, text, mark, area, count_to?}
##   {"kind": "choices", items: [{index, text, tap}]}
##   {"kind": "end", next: "hub" 또는 장면}
## 선택지를 고르면 choose(i): 효과 실행 -> 다음 장면으로 -> 그 첫 걸음을 돌려준다.
## 원고와 맞춘 규칙(data/README.md "원고와 다른 점"):
##   장면 끝 효과(end)는 main 줄이 다 끝난 뒤 한 번, 끼운 신호 장면의 end는 그 줄들이 끝날 때.
##   간격·하루 상한의 "봤다"는 장면을 떠날 때 센다(도중에 끄면 다시 볼 수 있게).

const TAP := "(탭)"

var game                 # 오토로드 Game(타입 없이: 함수를 동적으로 부름)
var scene_id := ""
var section := "main"
var _frames: Array = []  # {scene, lines, pos, inserted}
var _choices: Array = []
var _end_pending := false


func _init(g) -> void:
	game = g


func facts() -> Dictionary:
	return Facts.build(game)


func scene() -> Dictionary:
	return ScriptDB.scene(scene_id)


## "장면" 또는 "장면#구간"으로 들어간다. 같은 장면 안의 구간 이동은 조건·횟수를 다시 보지 않는다.
func begin(target: String) -> bool:
	var parts := target.split("#")
	var id := parts[0]
	var sec := parts[1] if parts.size() > 1 else "main"
	if ScriptDB.scene(id).is_empty():
		push_warning("없는 장면: " + target)
		return false
	if id != scene_id:
		var seen: Dictionary = game.state.get("seen", {})
		if not ScriptDB.can_enter(id, facts(), seen, game.today()):
			push_warning("들어갈 수 없는 장면(조건·간격·하루 상한): " + id)
			return false
		_leave()
		scene_id = id
		_end_pending = true
	section = sec
	_frames = [{"scene": id, "lines": ScriptDB.lines_of(id, sec), "pos": 0, "inserted": false}]
	_choices = []
	return true


## 지금 장면을 main 처음부터 다시 돈다(봤다고 세지 않음). 도시 신호가 늦게 와 첫 장면을 새 값으로 다시 그릴 때.
## 줄 효과(do)나 끼우기(insert)가 있는 장면은 두 번 돌면 안 되니 false.
func replay() -> bool:
	if scene_id == "" or not ScriptDB.replay_safe(scene_id):
		return false
	section = "main"
	_frames = [{"scene": scene_id, "lines": ScriptDB.lines_of(scene_id, "main"), "pos": 0, "inserted": false}]
	_choices = []
	_end_pending = true
	return true


## 장면을 떠난다(봤다고 센다).
func stop() -> void:
	_leave()
	_frames = []
	_choices = []


func next_step() -> Dictionary:
	while not _frames.is_empty():
		var fr: Dictionary = _frames.back()
		var lines: Array = fr["lines"]
		var pos := int(fr["pos"])
		if pos >= lines.size():
			_frames.pop_back()
			if bool(fr["inserted"]):
				_run_end(str(fr["scene"]))
			continue
		fr["pos"] = pos + 1
		var ln: Dictionary = lines[pos]
		var f := facts()
		if not CondExpr.test(str(ln.get("if", "")), f):
			continue
		if ln.has("insert"):
			_push_insert(str(ln["insert"]), f)
			continue
		if ln.has("do"):
			EffectCmd.run(str(ln["do"]), game, f["nums"])
			f = facts()
		return _line(ln, f, str(fr["scene"]))
	if _end_pending:
		_end_pending = false
		_run_end(scene_id)
	var f2 := facts()
	_choices = []
	for c in scene().get("choices", []):
		var ch: Dictionary = c
		if str(ch.get("after", "main")) != section:
			continue
		if not CondExpr.test(str(ch.get("if", "")), f2):
			var need := _lack(str(ch.get("if", "")), f2)   # 체력·돈만 모자라면 자리를 지키고 잠김
			if need == "":
				continue
			ch = ch.duplicate()
			ch["_locked"] = need
		_choices.append(ch)
	_choices = season_pick(_choices, Clock.season(Clock.now()))
	if _choices.all(func(c: Variant) -> bool: return (c as Dictionary).has("_locked")):
		_choices = []   # 다 잠겼으면 예전처럼(고를 것이 없음)
	if _choices.is_empty():
		var nxt := str(scene().get("then", "hub"))
		stop()
		return {"kind": "end", "next": nxt}
	var items: Array = []
	for i in _choices.size():
		var text := Fill.apply(str((_choices[i] as Dictionary).get("text", "")), f2)
		var tap := text.begins_with(TAP)
		var it := {"index": i, "text": text.trim_prefix(TAP).strip_edges() if tap else text, "tap": tap}
		var cd: Dictionary = _choices[i]
		if cd.has("_locked"):
			it["locked"] = str(cd["_locked"])
		var act := _act_of(str(cd.get("do", "")))
		if act != "":   # 대가 둘째 줄: 판 카드와 같은 "+5만 2천 · 체력 −20"
			var pv := Rules.preview(act, game.state, game.weather(), Clock.now())
			it["cost"] = ActionRow.preview_text({"money": pv.get("money", 0), "energy": pv.get("energy", 0), "hunger": pv.get("hunger", 0)})
		items.append(it)
	return {"kind": "choices", "items": items}


## 잠긴 선택지인가(누르면 안 됨).
func is_locked(i: int) -> bool:
	return i >= 0 and i < _choices.size() and (_choices[i] as Dictionary).has("_locked")


## 처음 고를 수 있는 선택지 번호(없으면 -1).
func first_open() -> int:
	for i in _choices.size():
		if not is_locked(i):
			return i
	return -1


const _LACK_RE := "\\b(stamina|money)\\s*>=\\s*(\\{[^}]+\\}|\\d+)"


## 조건이 체력·돈 문턱 때문에만 거짓이면 "체력 20 필요 · 지금 4"(문턱을 0으로 바꿔 참이 되는지 봄). 아니면 "".
static func _lack(cond: String, f: Dictionary) -> String:
	var re := RegEx.create_from_string(_LACK_RE)
	var ms := re.search_all(cond)
	if ms.is_empty():
		return ""
	if not CondExpr.test(re.sub(cond, "$1>=0", true), f):
		return ""
	var nums: Dictionary = f.get("nums", {})
	var vals: Dictionary = f.get("values", {})
	for m in ms:
		var key := m.get_string(1)
		var rhs := m.get_string(2)
		var need := int(nums.get(rhs.trim_prefix("{").trim_suffix("}"), 0)) if rhs.begins_with("{") else int(rhs)
		var now := int(vals.get(key, 0))
		if now < need:
			var show := func(n: int) -> String: return UiStyle.short_money(n) if key == "money" else str(n)
			return Data.text("dialogue.lack", {"what": Data.text("dialogue.lack_" + key), "need": show.call(need), "now": show.call(now)})
	return ""


static func _act_of(do_text: String) -> String:
	for part in do_text.split(";"):
		var t := str(part).strip_edges()
		if t.begins_with("act "):
			return t.trim_prefix("act ").strip_edges()
	return ""


func choose(i: int) -> Dictionary:
	if i < 0 or i >= _choices.size() or is_locked(i):
		return {"kind": "none"}
	var ch: Dictionary = _choices[i]
	_choices = []
	if ch.has("do"):
		EffectCmd.run(str(ch["do"]), game, facts()["nums"])
	var nxt := Fill.apply(str(ch.get("next", "hub")), facts())
	game.save_game()
	if nxt == "" or nxt == "hub" or nxt == "after" or not begin(nxt):   # after: 행동 뒤 after.<행동> 훅이 다음을 고른다(main)
		stop()
		game.save_game()
		return {"kind": "end", "next": "hub"}
	return next_step()


## 고른 것의 효과만 하고 장면을 끝낸다(다음 장면으로 가지 않음). 아침 묶음을 알림으로 접을 때(Morning).
func choose_only(i: int) -> void:
	if i >= 0 and i < _choices.size():
		var ch: Dictionary = _choices[i]
		if ch.has("do"):
			EffectCmd.run(str(ch["do"]), game, facts()["nums"])
	_choices = []
	stop()


## 지금 장면에서 area가 footer인 줄(고지 문구, 출처 줄)을 지금 값으로 미리 채워 돌려준다.
func footer_lines() -> Array:
	var out: Array = []
	var f := facts()
	for ln in ScriptDB.lines_of(scene_id, "main"):
		var l: Dictionary = ln
		if str(l.get("area", "")) == "footer" and CondExpr.test(str(l.get("if", "")), f):
			out.append(Fill.apply(str(l.get("text", "")), f))
	return out


func _push_insert(target: String, f: Dictionary) -> void:
	var t := target.split("#")
	var seen: Dictionary = game.state.get("seen", {})
	if not ScriptDB.can_enter(t[0], f, seen, game.today()):
		return
	game.mark_seen(t[0])
	_frames.append({"scene": t[0], "lines": ScriptDB.lines_of(t[0], t[1] if t.size() > 1 else "main"), "pos": 0, "inserted": true})


func _run_end(id: String) -> void:
	var fx := str(ScriptDB.scene(id).get("end", ""))
	if fx != "":
		EffectCmd.run(fx, game, facts()["nums"])


func _leave() -> void:
	if scene_id != "":
		game.mark_seen(scene_id)
	scene_id = ""


## scene은 그 줄이 나온 장면(끼운 장면이면 끼운 쪽, 예: 사건 카드).
func _line(ln: Dictionary, f: Dictionary, from_scene: String) -> Dictionary:
	var who := str(ln.get("who", "narration"))
	var sp := ScriptDB.speaker(who)
	var step := {
		"kind": "line",
		"who": who,
		"name": str(sp.get("name", "")),
		"style": str(sp.get("style", "talk")),
		"face": str(ln.get("face", "")),
		"text": Fill.apply(str(ln.get("text", "")), f),
		"mark": str(ln.get("mark", "")),
		"area": str(ln.get("area", "")),
		"scene": from_scene,
	}
	if step["mark"] == "count_up":
		_count_up(step, str(ln.get("text", "")), f)
	elif step["mark"] == "count_down":
		_count_down(step, str(ln.get("text", "")), f)
	return step


## 세어 오르는 줄: 글의 마지막 빈칸이 오를 값. "통장 0원 → {balance}" -> 머리 "통장 0원 →", 돈. "체력 0 → {stamina}" -> 수.
static func _count_up(step: Dictionary, raw: String, f: Dictionary) -> void:
	var at := raw.rfind("{")
	var close := raw.find("}", at)
	if at < 0 or close < 0:
		step["count_to"] = int(f["values"].get("balance", 0))
		step["count_kind"] = "money"
		return
	var key := raw.substr(at + 1, close - at - 1)
	var v: Variant = f["values"].get(key, f["nums"].get(key, 0))
	step["count_to"] = int(v)
	step["count_head"] = Fill.apply(raw.left(at), f).strip_edges()
	step["count_kind"] = "money" if key in ["balance", "money", "owed"] or Facts.is_money(key) else "num"


## 세어 내려가는 줄(정산서, 금빛 아님): "통장 {settle.before} → {balance}" -> 머리 "통장", 첫 빈칸에서 마지막 빈칸까지.
static func _count_down(step: Dictionary, raw: String, f: Dictionary) -> void:
	var a := raw.find("{")
	var a_end := raw.find("}", a)
	var b := raw.rfind("{")
	var b_end := raw.find("}", b)
	if a < 0 or a_end < 0 or b < 0 or b_end < 0:
		return
	var k1 := raw.substr(a + 1, a_end - a - 1)
	var k2 := raw.substr(b + 1, b_end - b - 1)
	step["count_from"] = int(f["values"].get(k1, f["nums"].get(k1, 0)))
	step["count_to"] = int(f["values"].get(k2, f["nums"].get(k2, 0)))
	step["count_head"] = Fill.apply(raw.left(a), f).strip_edges()
	step["count_kind"] = "money"


## 원고 8-5 "여름에는 노점 돕기 대신 카페"(개발이 계절로 거름): 사장님 권유에 base·alt 알바가 함께 보이면 하나만.
## data/numbers/jobs.json boss_pick_swap.
static func season_pick(choices: Array, season: String) -> Array:
	var by_job := {}
	for c in choices:
		var m := str((c as Dictionary).get("do", "")).find("act job.")
		if m >= 0:
			by_job[str((c as Dictionary)["do"]).substr(m + 8).get_slice(";", 0).strip_edges()] = c
	var out := choices.duplicate()
	for rule in Data.dict("numbers/jobs").get("boss_pick_swap", []):
		var r: Dictionary = rule
		var base := str(r.get("base", ""))
		var alt := str(r.get("alt", ""))
		if by_job.has(base) and by_job.has(alt):
			out.erase(by_job[base] if (r.get("seasons", []) as Array).has(season) else by_job[alt])
	return out
