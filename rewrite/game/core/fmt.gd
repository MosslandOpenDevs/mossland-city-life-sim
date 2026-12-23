class_name Fmt
## 시각·돈·시간 길이를 글로 바꾼다.

const DAY := 1440


static func day_of(m: int) -> int:
	return int(floor(m / float(DAY))) + 1


static func hhmm(m: int) -> String:
	var r := posmod(m, DAY)
	return "%02d:%02d" % [r / 60, r % 60]


static func when(m: int) -> String:
	return "%d일 차 %s" % [day_of(m), hhmm(m)]


## 지금(now) 기준으로 같은 날이면 시각만, 다음 날이면 '내일'을 붙인다.
static func rel(m: int, now: int) -> String:
	var dd := day_of(m) - day_of(now)
	if dd == 0:
		return hhmm(m)
	if dd == 1:
		return "내일 " + hhmm(m)
	return when(m)


static func dur(mins: int) -> String:
	if mins <= 0:
		return "0분"
	var h := mins / 60
	var mm := mins % 60
	if h == 0:
		return "%d분" % mm
	if mm == 0:
		return "%d시간" % h
	return "%d시간 %d분" % [h, mm]


static func comma(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## 원 -> "660만 원", "7,500원", "1억 2,000만 원"
static func won(n: int) -> String:
	var neg := n < 0
	var v := absi(n)
	var eok := v / 100000000
	var man := (v % 100000000) / 10000
	var rest := v % 10000
	var parts: Array[String] = []
	if eok > 0:
		parts.append("%s억" % comma(eok))
	if man > 0:
		parts.append("%s만" % comma(man))
	var s := ""
	if rest > 0:
		parts.append("%s원" % comma(rest))
		s = " ".join(parts)
	elif parts.is_empty():
		s = "0원"
	else:
		s = " ".join(parts) + " 원"
	return ("-" if neg else "") + s


## 좁은 자리(상단 현금·튀는 변화량)용 줄인 금액. 100만 원 미만은 그대로, 1억 미만은 '1,095만 원', 1억 이상은 '1.2억 원'(소수 한 자리 버림).
## 원 단위 원액은 [나]에서 본다(SCREEN_PLAN 1~3편 테스트 2).
static func won_short(n: int) -> String:
	var v := absi(n)
	var sign := "-" if n < 0 else ""
	if v < 1000000:
		return won(n)
	if v < 100000000:
		return "%s%s만 원" % [sign, comma(v / 10000)]
	var tenth := v / 10000000   # 0.1억 단위
	if tenth % 10 == 0:
		return "%s%s억 원" % [sign, comma(tenth / 10)]
	return "%s%s.%d억 원" % [sign, comma(tenth / 10), tenth % 10]


static func signed_short(n: int) -> String:
	return ("+" if n > 0 else "") + won_short(n)


static func signed_won(n: int) -> String:
	return ("+" if n > 0 else "") + won(n)


static func stat(v: float) -> int:
	return int(floor(v + 0.0001))


## 받침에 맞는 조사. pair는 "으로/로", "과/와", "이/가", "을/를", "은/는".
static func josa(word: String, pair: String) -> String:
	var ab := pair.split("/")
	if word.is_empty():
		return word + ab[1]
	var c := word.unicode_at(word.length() - 1)
	if c < 0xAC00 or c > 0xD7A3:
		return word + ab[1]
	var jong := (c - 0xAC00) % 28
	if pair == "으로/로":
		return word + ("로" if jong == 0 or jong == 8 else "으로")
	return word + (ab[1] if jong == 0 else ab[0])
