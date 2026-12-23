class_name Barks
extends RefCounted
## 주민 "요즘 한마디"(원고 press-texts.md 5번 -> text/press_ko.json barks): 조건이 맞는 줄만, 우선 가장 큰 모음에서,
## 최근 본 줄을 빼고 하나(scenes.md 7번 돌림과 같다). 미리 쓴 줄을 고를 뿐 실시간으로 만들지 않는다.
## 홈 그림 카드 아래 대사 한 줄과 인물 카드가 같은 줄을 쓴다(같은 시간 칸 안에서는 같은 줄, 깜박이지 않게).

static var _last := {}       # 화자 -> 마지막 고른 글
static var _hold := {}       # 화자 -> [시간 칸, 글]


static func lines_of(who: String) -> Array:
	return ((Data.dict("text/press_ko").get("barks", {}) as Dictionary).get(who, []) as Array)


## 지금 고를 줄(없으면 ""). 10분 칸 안에서는 같은 줄.
static func pick(who: String) -> String:
	var all := lines_of(who)
	if all.is_empty() or Game.state.is_empty():
		return ""
	var slot := int(Clock.now() / 600.0)
	var held: Array = _hold.get(who, [])
	var f := Facts.build(Game)
	var ok: Array = all.filter(func(l: Dictionary) -> bool: return CondExpr.test(str(l.get("if", "")), f))
	if ok.is_empty():
		return ""
	var top := 0
	for l in ok:
		top = maxi(top, int(l.get("prio", 1)))
	var best: Array = ok.filter(func(l: Dictionary) -> bool: return int(l.get("prio", 1)) == top)
	var texts: Array = best.map(func(l: Dictionary) -> String: return str(l.get("text", "")))
	if held.size() == 2 and int(held[0]) == slot and texts.has(held[1]):
		return str(held[1])
	var fresh: Array = texts.filter(func(s: String) -> bool: return s != str(_last.get(who, "")))
	var got := str((fresh if not fresh.is_empty() else texts)[slot % (fresh.size() if not fresh.is_empty() else texts.size())])
	_last[who] = got
	_hold[who] = [slot, got]
	return got


## 박오마이갓처럼 "이해관계 있음" 표시가 붙는 줄인가.
static func marked(who: String, text: String) -> String:
	for l in lines_of(who):
		if str((l as Dictionary).get("text", "")) == text:
			return str(l.get("mark", ""))
	return ""


## 말풍선 꼬리표 글(이름 옆 주황 알약, 주민 말의 속사정 표시). 줄에 bubble_tag가 있으면 그 글, 없으면 mark의 이름표(h2.<mark>). 없으면 "".
static func tag(who: String, text: String) -> String:
	for l in lines_of(who):
		if str((l as Dictionary).get("text", "")) == text:
			if str(l.get("bubble_tag", "")) != "":
				return str(l["bubble_tag"])
			return Data.maybe("h2." + str(l.get("mark", ""))) if str(l.get("mark", "")) != "" else ""
	return ""
