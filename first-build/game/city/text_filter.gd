class_name TextFilter
extends RefCounted
## 공개 상태 문장 거르기(02_아침장면과_도시신호.md 3번). 규칙과 낱말은 data/city/filter.json.
## 영어가 섞임 / 자산 이름과 값 / 권유 말이면 보여 주지 않는다.

static var _latin: RegEx = null
static var _value: RegEx = null


static func cfg() -> Dictionary:
	return Data.dict("city/filter")


## 걸린 까닭("empty", "latin", "banned", "asset_value"). 통과하면 "".
static func reason(text: String) -> String:
	var t := text.strip_edges()
	if t == "":
		return "empty"
	var c := cfg()
	if _latin == null:
		_latin = RegEx.create_from_string("[A-Za-z]")
		_value = RegEx.create_from_string(str(c.get("value_regex", "$^")))
	var bare := t
	for w in c.get("latin_allow", []):
		bare = bare.replace(str(w), "")
	if _latin.search(bare) != null:
		return "latin"
	for w in c.get("banned_words", []):
		if t.contains(str(w)):
			return "banned"
	if _value.search(t) != null:
		for a in c.get("asset_names", []):
			if t.contains(str(a)):
				return "asset_value"
	return ""


static func ok(text: String) -> bool:
	return reason(text) == ""


## 출처 이름을 한글로(영어 출처를 그대로 보이지 않게).
static func source_name(src: String) -> String:
	var names: Dictionary = cfg().get("source_names", {})
	if names.has(src):
		return str(names[src])
	if src != "" and ok(src):
		return src
	return str(cfg().get("source_unknown", ""))
