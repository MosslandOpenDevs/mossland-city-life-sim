class_name ScriptDB
extends RefCounted
## data/script/*.json 을 모두 읽는다. 파일 안의 키로 종류를 가린다:
##   "scenes": 장면들, "speakers": 화자, "hooks": 어느 때 어떤 장면을 틀지(hooks.json, 손으로 씀).
## 장면 형식은 data/README.md.

const DIR := "res://data/script/"
const SCREENS := ["intro", "place", "card", "phone", "toast", "sheet"]   # 원고 화면 칸(인트로, 장소, 카드, 폰, 토스트)
const DISPLAYS := ["dialogue", "intro", "card", "phone", "toast", "sheet"]
const MARKS := ["", "count_up", "count_down", "card_chip", "card_title", "card_row"]

static var _scenes: Dictionary = {}
static var _speakers: Dictionary = {}
static var _hooks: Dictionary = {}
static var _jump: Dictionary = {}   # 장면 -> {구간: true}: 선택지 next나 끼우기가 "장면#구간"으로 가리키는 구간
static var _loaded := false


static func load_all() -> void:
	_scenes.clear()
	_speakers.clear()
	_hooks.clear()
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".json"):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + f))
		if not parsed is Dictionary:
			push_error("대본 JSON 읽기 실패: " + f)
			continue
		var d: Dictionary = parsed
		var scenes: Dictionary = d.get("scenes", {})
		for id in scenes:
			if _scenes.has(id):
				push_error("장면 이름이 겹친다: %s (%s)" % [id, f])
			var sc: Dictionary = scenes[id]
			sc["id"] = str(id)
			sc["_file"] = f
			_scenes[id] = sc
		_speakers.merge(d.get("speakers", {}), true)
		_hooks.merge(d.get("hooks", {}), true)
	_find_jumps()
	_loaded = true


## 가리키는 곳이 있는 구간만 따로 도는 가지다. 아무도 가리키지 않는 구간 이름(예: tower_visit의 exchange)은
## 원고의 "가운데 대화" 같은 표시일 뿐이라 main 흐름에 그대로 둔다(원고와 맞춘 곳, data/README.md).
static func _find_jumps() -> void:
	_jump.clear()
	for id in _scenes:
		var sc: Dictionary = _scenes[id]
		var targets: Array = []
		for c in sc.get("choices", []):
			targets.append(str((c as Dictionary).get("next", "")))
		for ln in sc.get("lines", []):
			targets.append(str((ln as Dictionary).get("insert", "")))
		for tg in targets:
			var parts := str(tg).split("#")
			if parts.size() > 1:
				if not _jump.has(parts[0]):
					_jump[parts[0]] = {}
				(_jump[parts[0]] as Dictionary)[parts[1]] = true


## 처음부터 다시 돌아도 되는 장면인가(main 줄에 효과·끼우기가 없음).
static func replay_safe(id: String) -> bool:
	for ln in lines_of(id, "main"):
		if (ln as Dictionary).has("insert"):
			return false
		for cmd in str((ln as Dictionary).get("do", "")).split(";", false):   # 두 번 돌아도 같은 효과(ui show, flag)만 있으면 다시 돌 수 있음
			var c := cmd.strip_edges()
			if not (c.begins_with("ui show ") or c.begins_with("flag ")):
				return false
	return true


## 장면의 한 구간 줄들. main은 가리키는 곳이 없는 구간의 줄도 함께(원고 차례대로).
static func lines_of(id: String, sec: String) -> Array:
	var jumps: Dictionary = _jump.get(id, {})
	var out: Array = []
	for ln in scene(id).get("lines", []):
		var l_sec := str((ln as Dictionary).get("section", "main"))
		if l_sec == sec or (sec == "main" and not jumps.has(l_sec)):
			out.append(ln)
	return out


static func _ensure() -> void:
	if not _loaded:
		load_all()


## 장면 아이디 모두.
static func ids() -> Array:
	_ensure()
	return _scenes.keys()


static func scene(id: String) -> Dictionary:
	_ensure()
	var sc: Dictionary = _scenes.get(id, {})
	return sc


static func count() -> int:
	_ensure()
	return _scenes.size()


static func has_scene(id: String) -> bool:
	_ensure()
	return _scenes.has(id)


static func speaker(id: String) -> Dictionary:
	_ensure()
	var sp: Dictionary = _speakers.get(id, {})
	return sp


static func hooks() -> Dictionary:
	_ensure()
	return _hooks


## 그 훅의 목록 그대로(안의 목록은 말풍선 묶음).
static func hook_list(hook: String) -> Array:
	return hooks().get(hook, [])


## 그 훅(예: "after.job.stall")에서 지금 들어갈 수 있는 첫 장면. 없으면 "".
static func hook_scene(hook: String, game) -> String:
	return first_enterable(hooks().get(hook, []), game)


## 장면 머리의 조건(when), 간격(interval), 하루 상한(daily_limit)을 본다.
static func can_enter(id: String, facts: Dictionary, seen: Dictionary, today: int) -> bool:
	var sc := scene(id)
	if sc.is_empty() or not Rules.stage_ok(str(sc.get("part", ""))):
		return false   # 아직 오지 않은 판(1나 장면은 1가에서 틀지 않는다)
	if not CondExpr.test(str(sc.get("when", "")), facts):
		return false
	var info: Dictionary = seen.get(id, {})
	var interval: Variant = sc.get("interval", "-")
	if str(interval) == "once" and not info.is_empty():
		return false
	if (interval is float or interval is int) and not info.is_empty():
		if today - int(info.get("last", -9999)) < int(interval):
			return false
	var limit := int(sc.get("daily_limit", 0))
	if limit > 0 and int(info.get("day", -1)) == today and int(info.get("today", 0)) >= limit:
		return false
	return true


## 목록에서 들어갈 수 있는 첫 장면. 목록 안의 목록은 "가중치로 하나 고르기"(그날 날짜가 씨앗).
static func first_enterable(list: Array, game) -> String:
	var facts := Facts.build(game)
	var seen: Dictionary = game.state.get("seen", {})
	var today: int = game.today()
	for item in list:
		if item is Array:
			var pick := _weighted(item, facts, seen, today)
			if pick != "":
				return pick
		elif can_enter(str(item), facts, seen, today):
			return str(item)
	return ""


## 말풍선 묶음: 들어갈 수 있는 것 가운데 가장 최근에 본 것을 빼고 가중치로 하나(원고 7번 "최근 본 것을 빼고 하나").
static func _weighted(pool: Array, facts: Dictionary, seen: Dictionary, today: int) -> String:
	var ids: Array = []
	for id in pool:
		if can_enter(str(id), facts, seen, today):
			ids.append(str(id))
	if ids.size() > 1:
		var recent := ""
		var recent_at := -1.0
		for id in ids:
			var at := float((seen.get(id, {}) as Dictionary).get("at", -1.0))
			if at > recent_at:
				recent_at = at
				recent = str(id)
		if recent_at >= 0.0:
			ids.erase(recent)
	if ids.is_empty():
		return ""
	var total := 0.0
	for id in ids:
		total += _weight(scene(str(id)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([today, pool, seen.size()])
	var r := rng.randf() * total
	for id in ids:
		r -= _weight(scene(str(id)))
		if r <= 0.0:
			return str(id)
	return str(ids.back())


static func _weight(sc: Dictionary) -> float:
	var w: Variant = sc.get("weight", 1)
	return float(w) if (w is float or w is int) else 1.0


## 대본 검사: 화자·조건·효과·다음 장면·끼우기 대상이 맞는지. 문제 글 목록(비면 통과).
static func validate(nums: Dictionary) -> Array:
	_ensure()
	var probs: Array = []
	for id in _scenes:
		var sc: Dictionary = _scenes[id]
		var where := "%s(%s)" % [id, sc.get("_file", "")]
		for scr in str(sc.get("screen", "S04")).split("/"):
			if not SCREENS.has(scr):
				probs.append("%s: 모르는 화면 %s" % [where, scr])
		if not DISPLAYS.has(str(sc.get("display", "dialogue"))):
			probs.append("%s: 모르는 display %s" % [where, sc.get("display")])
		for key in ["when"]:
			_check_cond(probs, where, str(sc.get(key, "")))
		_check_fx(probs, where, str(sc.get("end", "")), nums)
		var sections := {"main": true}
		for ln in sc.get("lines", []):
			var l: Dictionary = ln
			sections[str(l.get("section", "main"))] = true
			_check_cond(probs, where, str(l.get("if", "")))
			_check_fx(probs, where, str(l.get("do", "")), nums)
			if not ["", "footer"].has(str(l.get("area", ""))):
				probs.append("%s: 모르는 area %s" % [where, l.get("area")])
			if not MARKS.has(str(l.get("mark", ""))):
				probs.append("%s: 모르는 표시 %s" % [where, l.get("mark")])
			if l.has("insert"):
				var t := str(l["insert"]).split("#")
				if not _scenes.has(t[0]) or lines_of(t[0], t[1] if t.size() > 1 else "main").is_empty():
					probs.append("%s: 끼울 장면·구간 없음 %s" % [where, l["insert"]])
			elif not _speakers.has(str(l.get("who", ""))):
				probs.append("%s: 모르는 화자 '%s'" % [where, l.get("who", "")])
		for c in sc.get("choices", []):
			var ch: Dictionary = c
			if not sections.has(str(ch.get("after", "main"))):
				probs.append("%s: 선택지 after 구간 없음 %s" % [where, ch.get("after")])
			_check_cond(probs, where, str(ch.get("if", "")))
			_check_fx(probs, where, str(ch.get("do", "")), nums)
			var nx := str(ch.get("next", "hub")).split("#")
			if nx[0] != "hub" and nx[0] != "after" and not nx[0].contains("{"):
				if not _scenes.has(nx[0]) or (nx.size() > 1 and lines_of(nx[0], nx[1]).is_empty()):
					probs.append("%s: 다음 장면·구간 없음 %s" % [where, ch.get("next")])
	for hk in _hooks:
		for item in _hooks[hk]:
			for sid in (item if item is Array else [item]):
				if not _scenes.has(str(sid)):
					probs.append("hooks.%s: 없는 장면 %s" % [hk, sid])
	return probs


static func _check_cond(probs: Array, where: String, src: String) -> void:
	var err := CondExpr.check(src)
	if err != "":
		probs.append("%s: %s" % [where, err])


static func _check_fx(probs: Array, where: String, src: String, nums: Dictionary) -> void:
	for e in EffectCmd.check(src, nums):
		probs.append("%s: 효과 %s" % [where, e])
