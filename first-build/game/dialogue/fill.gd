class_name Fill
extends RefCounted
## 대본 글의 빈칸 {이름}을 실제 값으로 바꾼다(글자 끼우기일 뿐, AI 아님).
## 찾는 순서: texts(화면 글 모양) -> nums(숫자) -> values(조건 값). 못 찾으면 그대로 두고 알린다.

static var _re: RegEx = null


static func apply(text: String, facts: Dictionary) -> String:
	if not text.contains("{"):
		return text
	if _re == null:
		_re = RegEx.create_from_string("\\{([^{}]+)\\}")
	var texts: Dictionary = facts.get("texts", {})
	var nums: Dictionary = facts.get("nums", {})
	var values: Dictionary = facts.get("values", {})
	var out := text
	for m in _re.search_all(text):
		var key := m.get_string(1).strip_edges()
		var v: Variant = null
		if texts.has(key):
			v = texts[key]
		elif nums.has(key):
			v = nums[key]
		elif values.has(key):
			v = values[key]
		if v == null:
			push_warning("빈칸 값 없음: {%s}" % key)
			continue
		out = out.replace(m.get_string(0), str(v))
	return out
