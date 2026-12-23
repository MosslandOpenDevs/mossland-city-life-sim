class_name Fmt
extends RefCounted
## 숫자를 화면 글로. 빼기는 U+2212(−)를 쓴다(글꼴 Pretendard에 있음).

const MINUS := "−"


## 1240000 -> "124만 원", 425000 -> "42만 5천 원", 3000 -> "3천 원", 0 -> "0원"
@warning_ignore("integer_division")
static func money(n: int) -> String:
	var a := absi(n)
	var man := a / 10000
	var rest := a % 10000
	var s := ""
	if man > 0:
		s = commas(man) + "만"
		if rest > 0:
			if rest % 1000 == 0:
				s += " %d천" % (rest / 1000)
			else:
				s += " " + commas(rest)
		s += " 원"
	elif a > 0 and a % 1000 == 0:
		s = "%d천 원" % (a / 1000)
	else:
		s = commas(a) + "원"
	return (MINUS if n < 0 else "") + s


## 세어 오르는 돈의 단위: 처음·끝값이 모두 천(백, 십) 단위면 그 단위로 센다(세는 중 표기가 끝 표기와 같은 모양).
static func money_step(from: int, to: int) -> int:
	for s in [1000, 100, 10]:
		if from % s == 0 and to % s == 0:
			return s
	return 1


static func commas(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## 1.234 -> "+1.2%", -0.39 -> "−0.4%"
static func pct(v: float) -> String:
	var r := snappedf(v, 0.1)
	var head := ""
	if r > 0.0:
		head = "+"
	elif r < 0.0:
		head = MINUS
	return "%s%.1f%%" % [head, absf(r)]


static func arrow(v: float) -> String:
	if v > 0.0:
		return "↑"
	if v < 0.0:
		return "↓"
	return ""
