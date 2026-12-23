class_name MarketParse
extends RefCounted
## 1단계 내부 시험용 임시 방법(11_시장데이터.md 2번): 신문·핫이슈 글 "비트코인 ↓ −0.41%"에서 변화율을 읽는다.
## 공개 상태에 숫자 칸이 생기면 이 파일은 그 칸을 읽도록 바꾼다. 웹 공개에는 쓰지 않는다.
## 주의: 이 숫자는 시그널 타워의 짧은 구간 변화일 수 있다(직전 마감 기준이 아닐 수 있음).

static var _res: Dictionary = {}


## 자산 이름(예: "비트코인 (KRW)")의 변화율(%). 이름은 글 맨 앞과 정확히 맞아야 한다. 못 찾으면 null.
static func find(texts: Array, asset_name: String) -> Variant:
	if not _res.has(asset_name):
		_res[asset_name] = RegEx.create_from_string(
			"^" + escape(asset_name) + "\\s*([↑↓]?)\\s*([+\\-−]?)([0-9]+(?:\\.[0-9]+)?)\\s*%")
	var re: RegEx = _res[asset_name]
	for t in texts:
		var m := re.search(str(t).strip_edges())
		if m == null:
			continue
		var v := m.get_string(3).to_float()
		var sign_txt := m.get_string(2)
		if sign_txt == "-" or sign_txt == "−" or (sign_txt == "" and m.get_string(1) == "↓"):
			v = -v
		return v
	return null


## 정규식 특수 글자(괄호 등)를 글자 그대로 읽게.
static func escape(t: String) -> String:
	var out := ""
	for ch in t:
		if "\\^$.|?*+()[]{}".contains(ch):
			out += "\\"
		out += ch
	return out


## 공개 상태에서 읽을 글 목록: 신문 제목들 + 핫이슈("시그널 타워 — 코스피 ↓ −0.32%"의 뒤쪽).
static func texts_of(titles: Array, hot_issue: String) -> Array:
	var out: Array = titles.duplicate()
	var split := str(TextFilter.cfg().get("hot_issue_split", "—"))
	var parts := hot_issue.split(split)
	if parts.size() > 1:
		out.append(parts[parts.size() - 1].strip_edges())
	return out
