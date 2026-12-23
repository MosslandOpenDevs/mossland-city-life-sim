class_name Data
extends RefCounted
## data/ 아래 JSON을 읽어 둔다(한 번 읽으면 기억). 수치·글은 모두 여기서 꺼낸다.

const ROOT := "res://data/"

static var _cache: Dictionary = {}


## "numbers/jobs" -> res://data/numbers/jobs.json 의 내용(사전). 없거나 깨지면 빈 사전.
static func dict(rel: String) -> Dictionary:
	if _cache.has(rel):
		return _cache[rel]
	var path := ROOT + rel + ".json"
	var out: Dictionary = {}
	if not FileAccess.file_exists(path):
		push_error("데이터 파일 없음: " + path)
	else:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			out = parsed
		else:
			push_error("JSON 읽기 실패: " + path)
	_cache[rel] = out
	return out


## 화면 글. "menu.work" 처럼 점으로 내려간다. 빈칸은 vals로 채운다.
## text/ui_ko.json에 없으면 누름 카드 글(text/press_ko.json의 text, 원고 press-texts.md에서 변환)에서 찾는다.
static func text(key: String, vals: Dictionary = {}) -> String:
	var node: Variant = _find(key)
	if node == null:
		push_warning("화면 글 없음: " + key)
		return key
	var s := str(node)
	for k in vals:
		s = s.replace("{" + str(k) + "}", str(vals[k]))
	return s


static func has_text(key: String) -> bool:
	return _find(key) != null


## 원고 글(소개 한 줄 등)이 있으면 그 글, 없으면 "" (빈 줄은 숨김).
static func maybe(key: String, vals: Dictionary = {}) -> String:
	return text(key, vals) if has_text(key) else ""


static func _find(key: String) -> Variant:
	for root in [dict("text/ui_ko"), dict("text/press_ko").get("text", {})]:
		var node: Variant = root
		var ok := true
		for part in key.split("."):
			if node is Dictionary and (node as Dictionary).has(part):
				node = (node as Dictionary)[part]
			else:
				ok = false
				break
		if ok and not node is Dictionary:
			return node
	return null


static func clear_cache() -> void:
	_cache.clear()
