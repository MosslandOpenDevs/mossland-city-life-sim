class_name CondExpr
extends RefCounted
## 대본 조건 글을 풀어 참/거짓을 낸다(시나리오 작가 표의 조건 모양 그대로).
## 예: "flag:seen_tower and (btc_pct>=3.0 or !market_ok)", "energy>={act.job.energy}", "weather_id==storm"
## - 왼쪽 낱말은 값 이름(facts.values), 오른쪽 맨 낱말은 글자 값(storm, stall 같은 아이디).
## - flag:이름 은 플래그, {수치.이름} 은 수치(facts.nums). 값이 없으면 비교는 거짓(!= 만 참).

static var _cache: Dictionary = {}
const STOP := [" ", "\t", "(", ")", "=", "!", ">", "<", "{", "\""]


static func test(src: String, facts: Dictionary) -> bool:
	var s := src.strip_edges()
	if s == "":
		return true
	var ast: Variant = parse(s)
	if ast == null:
		return false
	return truthy(_eval(ast, facts))


## 글 -> 풀이 나무(배열). 틀리면 오류를 알리고 null.
static func parse(src: String) -> Variant:
	if _cache.has(src):
		return _cache[src]
	var toks := _tokenize(src)
	var p := {"t": toks, "i": 0, "err": ""}
	var ast: Variant = null
	if not toks.is_empty() and str(toks[0][0]) == "err":
		p["err"] = str(toks[0][1])
	else:
		ast = _or(p)
		if str(p["err"]) == "" and int(p["i"]) < toks.size():
			p["err"] = "남은 글 '%s'" % str(toks[int(p["i"])][1])
	if str(p["err"]) != "":
		push_error("조건 글 오류: \"%s\" (%s)" % [src, p["err"]])
		ast = null
	_cache[src] = ast
	return ast


## 검사용: 오류 글(없으면 "").
static func check(src: String) -> String:
	if src.strip_edges() == "":
		return ""
	return "" if parse(src.strip_edges()) != null else "조건 글 오류: " + src


static func truthy(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return v
		TYPE_INT, TYPE_FLOAT:
			return v != 0
		TYPE_STRING:
			return v != ""
	return true


static func _tokenize(s: String) -> Array:
	var out: Array = []
	var i := 0
	var n := s.length()
	while i < n:
		var c := s[i]
		var two := s.substr(i, 2)
		if c == " " or c == "\t":
			i += 1
		elif c == "(" or c == ")":
			out.append([c, c])
			i += 1
		elif two in ["==", "!=", ">=", "<="]:
			out.append(["op", two])
			i += 2
		elif c == ">" or c == "<":
			out.append(["op", c])
			i += 1
		elif c == "!":
			out.append(["not", c])
			i += 1
		elif c == "{" or c == "\"":
			var close := "}" if c == "{" else "\""
			var j := s.find(close, i + 1)
			if j < 0:
				return [["err", "닫는 %s 없음" % close]]
			out.append(["nref" if c == "{" else "str", s.substr(i + 1, j - i - 1).strip_edges()])
			i = j + 1
		elif c.is_valid_int() or ((c == "-" or c == ".") and i + 1 < n and s[i + 1].is_valid_int()):
			var j := i + 1
			while j < n and (s[j].is_valid_int() or s[j] == "."):
				j += 1
			out.append(["num", s.substr(i, j - i).to_float()])
			i = j
		else:
			var j := i
			while j < n and not STOP.has(s[j]):
				j += 1
			if j == i:
				return [["err", "알 수 없는 글자 '%s'" % c]]
			var w := s.substr(i, j - i)
			if w == "and" or w == "or":
				out.append([w, w])
			elif w == "not":
				out.append(["not", w])
			else:
				out.append(["word", w])
			i = j
	return out


static func _peek(p: Dictionary) -> String:
	var toks: Array = p["t"]
	var i := int(p["i"])
	return str(toks[i][0]) if i < toks.size() else ""


static func _or(p: Dictionary) -> Variant:
	var left: Variant = _and(p)
	while _peek(p) == "or":
		p["i"] = int(p["i"]) + 1
		left = ["or", left, _and(p)]
	return left


static func _and(p: Dictionary) -> Variant:
	var left: Variant = _unary(p)
	while _peek(p) == "and":
		p["i"] = int(p["i"]) + 1
		left = ["and", left, _unary(p)]
	return left


static func _unary(p: Dictionary) -> Variant:
	var k := _peek(p)
	if k == "not":
		p["i"] = int(p["i"]) + 1
		return ["not", _unary(p)]
	if k == "(":
		p["i"] = int(p["i"]) + 1
		var e: Variant = _or(p)
		if _peek(p) != ")":
			p["err"] = "닫는 괄호 없음"
		else:
			p["i"] = int(p["i"]) + 1
		return e
	var left: Variant = _operand(p, true)
	if _peek(p) == "op":
		var toks: Array = p["t"]
		var op := str(toks[int(p["i"])][1])
		p["i"] = int(p["i"]) + 1
		return ["cmp", op, left, _operand(p, false)]
	return ["val", left]


static func _operand(p: Dictionary, is_left: bool) -> Variant:
	var toks: Array = p["t"]
	var i := int(p["i"])
	if i >= toks.size():
		p["err"] = "값이 와야 하는데 글이 끝남"
		return null
	p["i"] = i + 1
	var kind := str(toks[i][0])
	var v: Variant = toks[i][1]
	match kind:
		"num", "str", "nref":
			return [kind, v]
		"word":
			var w := str(v)
			if w.begins_with("flag:"):
				return ["flag", w.substr(5)]
			if w.begins_with("item:"):   # 가방에 그 물건이 1개 이상(2026-12-16 대본 문법)
				return ["item", w.substr(5)]
			if w == "true" or w == "false":
				return ["lit", w == "true"]
			return ["id", w] if is_left else ["str", w]
	p["err"] = "값이 와야 할 자리에 '%s'" % str(v)
	return null


static func _eval(node: Variant, f: Dictionary) -> Variant:
	if not node is Array:
		return null
	var a: Array = node
	match str(a[0]):
		"or":
			return truthy(_eval(a[1], f)) or truthy(_eval(a[2], f))
		"and":
			return truthy(_eval(a[1], f)) and truthy(_eval(a[2], f))
		"not":
			return not truthy(_eval(a[1], f))
		"val":
			return _value(a[1], f)
		"cmp":
			return _compare(str(a[1]), _value(a[2], f), _value(a[3], f))
	return null


static func _value(o: Variant, f: Dictionary) -> Variant:
	if not o is Array:
		return null
	var a: Array = o
	match str(a[0]):
		"num", "str", "lit":
			return a[1]
		"id":
			var vals: Dictionary = f.get("values", {})
			return vals.get(str(a[1]), null)
		"flag":
			var flags: Dictionary = f.get("flags", {})
			return bool(flags.get(str(a[1]), false))
		"item":
			var bag: Dictionary = f.get("bag", {})
			return int(bag.get(str(a[1]), 0)) > 0
		"nref":
			var nums: Dictionary = f.get("nums", {})
			if not nums.has(str(a[1])):
				push_warning("수치 이름 없음: {%s}" % a[1])
			return nums.get(str(a[1]), null)
	return null


static func _is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


static func _compare(op: String, l: Variant, r: Variant) -> bool:
	if l == null or r == null:
		return op == "!="
	if _is_num(l) and _is_num(r):
		var x := float(l)
		var y := float(r)
		match op:
			"==": return is_equal_approx(x, y)
			"!=": return not is_equal_approx(x, y)
			">=": return x >= y or is_equal_approx(x, y)
			"<=": return x <= y or is_equal_approx(x, y)
			">": return x > y and not is_equal_approx(x, y)
			"<": return x < y and not is_equal_approx(x, y)
		return false
	if op == "==":
		return str(l) == str(r)
	if op == "!=":
		return str(l) != str(r)
	return false
