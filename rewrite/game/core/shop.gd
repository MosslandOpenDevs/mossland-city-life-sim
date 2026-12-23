class_name Shop
## 5편 내 회사: 가게 장부 하나(GAME_DESIGN 2026-12-22 첫 절 '5 내 회사', DECISIONS 2026-12-22 '5 내 회사').
## 새 규칙 하나(ROADMAP 5편): 자리를 비워도 매출에서 비용을 뺀 손익이 사업 통장에 쌓인다.
## 개업 시각 이상인 첫 06시에 영업을 시작하고, 다음 날 06시부터 매일 직전 영업일을 한 번 마감한다.
## 휴업도 센 가게 일차가 5의 배수면 손님 적은 날(매출 70%), 그중 20% 확률로 비가 와서 50%(인생 시드와 그날의 절대 날짜로 추첨,
## 그날 06시에 공개). 재료비는 실제 매출의 40%. 시설 처분율은 개업 때 가게별로 정한다(노점 80%·카페 65%·빵집 40%, 옛 가게는 60%). 비용 합계가 사업 잔액 이하면 매출-비용을 반영하고,
## 모자라면 그날은 휴업(매출·비용 0)이다. 생활비를 자동으로 넣지 않는다. 게임 시간으로만 마감한다(미접속 영업 없음).
## 모두 게임 속 가상 가게·가상 돈이다. 화면과 떨어진 계산만 한다. 수치는 data/shops.json(시험값).
##   s.shop = {"id", "opened"(분), "start"(첫 영업 06시, 분), "done"(마감한 영업일 수), "balance"(원), "fee"(원), "salvage"(처분가, 원),
##            "net"(영업 손익 합계, 원), "days"(영업한 날), "offs"(휴업한 날), "off"(마지막 마감이 휴업)}
##   s.shop_past = [{"id", "name", "opened", "closed", "days", "offs", "net", "fee", "salvage", "returned", "result"}] 지난 가게(개업 건별, 7편 앨범이 읽는다)
##   s.shop_log = [{"t", "shop", "kind": open|close|off|in|out|shut, "day", "n", "sales", "cost", "net", "short", "amount", "balance"}]

const DAY := 1440


static func cfg() -> Dictionary:
	return Db.file("shops")["rules"]


static func ui(key: String) -> String:
	return str(Db.file("shops")["ui"][key])


static func shops() -> Array:
	return Db.file("shops")["list"]


static func shop(id: String) -> Dictionary:
	for d: Dictionary in shops():
		if str(d["id"]) == id:
			return d
	return {}


static func has(s: GameState) -> bool:
	return not s.shop.is_empty()


static func mine(s: GameState) -> Dictionary:
	return shop(str(s.shop.get("id", ""))) if has(s) else {}


static func balance(s: GameState) -> int:
	return int(s.shop.get("balance", 0))


## t 이상인 첫 06시(분).
static func start_of(t: int) -> int:
	var h := int(cfg()["open_hour"]) * 60
	return int(ceil(float(t - h) / DAY)) * DAY + h


## n번째 가게 일차(1부터)의 숫자. 실제 매출 기준 재료비. rain이면(손님 적은 날에만) 매출 50%.
static func day_numbers(d: Dictionary, n: int, rain: bool = false) -> Dictionary:
	var c := cfg()
	var slow := n > 0 and n % int(c["slow_every"]) == 0
	var wet := slow and rain
	var rate := float(c["rain_rate"]) if wet else (float(c["slow_rate"]) if slow else 1.0)
	var sales := int(round(int(d["sales"]) * rate))
	var material := int(round(sales * float(c["material_rate"])))
	var cost := material + int(d["labor"]) + int(d["rent"])
	return {"slow": slow, "rain": wet, "sales": sales, "material": material, "labor": int(d["labor"]), "rent": int(d["rent"]), "cost": cost, "net": sales - cost}


## 비 추첨: 인생 시드와 그날의 절대 게임 날짜로 따로 정한다(업종·재접속·시간 건너뛰기와 무관).
static func rain_on(s: GameState, date: int) -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = hash("shop_rain:%d:%d" % [s.seed, date])
	return r.randf() < float(cfg()["rain_chance"])


## 지금 가게의 n번째 일차가 시작하는 시각(06시, 분)과 그날 숫자(비 포함).
static func day_start(s: GameState, n: int) -> int:
	return int(s.shop["start"]) + (n - 1) * DAY


static func day_at(s: GameState, n: int) -> Dictionary:
	return day_numbers(mine(s), n, rain_on(s, Fmt.day_of(day_start(s, n))))


## 가게별 처분율(개업 때 확정). 데이터에 없으면 기본값.
static func salvage_rate_of(d: Dictionary) -> float:
	return float(d.get("salvage_rate", cfg()["salvage_rate"]))


## 시설 처분가(폐업하면 받는 시설 값) = 시설비 × 처분율.
static func salvage_of(fee: int, rate: float = -1.0) -> int:
	return int(round(fee * (float(cfg()["salvage_rate"]) if rate < 0.0 else rate)))


## 지금 가게 처분가: 개업 때 정한 값. 옛 저장(값 없음)은 종전 60%.
static func salvage(s: GameState) -> int:
	if not has(s):
		return 0
	return int(s.shop["salvage"]) if s.shop.has("salvage") else salvage_of(int(s.shop.get("fee", 0)))


## 시설 손실 = 시설비 - 처분가(개업 순간 순자산이 줄어드는 몫).
static func loss(s: GameState) -> int:
	return int(s.shop.get("fee", 0)) - salvage(s) if has(s) else 0


## 순자산에 더하는 값: 사업 잔액 + 처분가(GAME_DESIGN 5).
static func value(s: GameState) -> int:
	return balance(s) + salvage(s) if has(s) else 0


## 다음 마감 시각(분). 가게가 없으면 -1.
static func next_close_at(s: GameState) -> int:
	if not has(s):
		return -1
	return int(s.shop["start"]) + (int(s.shop["done"]) + 1) * DAY


## 다음 마감 미리 보기 {"at", "n", "day", "slow", "known", "rain", "net", "net_rain", "cost", "short", "then_*"}. short > 0이면 지금 잔액으론 휴업.
## 손님 적은 날의 비는 그날 06시(영업 시작)에 공개한다. 그 전에는 두 예상(비 없음·비)과 확률만 보인다: 첫 영업 전의 대상일,
## 그리고 그다음 일차(then_*)가 손님 적은 날일 때. 부족액은 공개 뒤엔 실제 비용, 미공개 부진일은 비 없음(short)·비(short_rain) 둘로 센다.
## 재개(reopening)는 더 큰 쪽(비 없음)까지 채워졌을 때만이다.
static func next_info(s: GameState) -> Dictionary:
	if not has(s):
		return {}
	var n := int(s.shop["done"]) + 1
	var md := mine(s)
	var known := s.clock >= day_start(s, n)
	var d := day_at(s, n) if known else day_numbers(md, n)
	var at := next_close_at(s)
	var nx := day_numbers(md, n + 1)   # 그다음 일차(아직 06시 전이라 비는 모름): 손님 적은 날이면 두 예상을 미리 보인다
	return {"at": at, "n": n, "day": Fmt.day_of(at - DAY), "slow": bool(d["slow"]), "known": known, "rain": bool(d["rain"]),
		"net": int(d["net"]), "net_rain": int(day_numbers(md, n, true)["net"]), "cost": int(d["cost"]),
		"short": maxi(0, int(d["cost"]) - balance(s)),
		"short_rain": maxi(0, int(day_numbers(md, n, true)["cost"]) - balance(s)) if (not known and bool(d["slow"])) else -1,
		"then_slow": bool(nx["slow"]), "then_day": Fmt.day_of(at), "then_net": int(nx["net"]), "then_rain": int(day_numbers(md, n + 1, true)["net"])}


## 다음 마감 부족 안내 한 줄(없으면 ""). 미공개 부진일은 비 안 옴·비 옴 두 경우, 비 오는 쪽이 0이면 '영업 가능'.
static func short_text(nx: Dictionary) -> String:
	if int(nx.get("short", 0)) <= 0:
		return ""
	if int(nx.get("short_rain", -1)) >= 0:
		var b := ui("next_ok_rain") if int(nx["short_rain"]) == 0 else Fmt.won(int(nx["short_rain"])) + " 부족"
		return ui("next_short_two").replace("{부족}", Fmt.won(int(nx["short"]))).replace("{비부족}", b)
	return ui("next_short").replace("{부족}", Fmt.won(int(nx["short"])))


## 휴업 중이지만 입금으로 다음 마감 비용이 채워졌나(셔터를 올리고 '다음 마감에 다시 열어').
static func reopening(s: GameState) -> bool:
	return has(s) and bool(s.shop.get("off", false)) and int(next_info(s)["short"]) == 0


## 지금 휴업으로 보일까(휴업했고 아직 부족).
static func off_now(s: GameState) -> bool:
	return has(s) and bool(s.shop.get("off", false)) and not reopening(s)


## 영업을 시작했나(첫 06시가 지났나).
static func started(s: GameState) -> bool:
	return has(s) and s.clock >= int(s.shop["start"])


# ---------- 마감(Life.pass_boundaries가 부른다) ----------

## at 시각의 마감 하나: 직전 영업일을 정산한다. s.clock은 부르는 쪽이 at으로 맞춰 둔다.
static func close_one(s: GameState) -> Dictionary:
	var sh := s.shop.duplicate()
	var d := mine(s)
	var n := int(sh["done"]) + 1
	var at := next_close_at(s)
	var num := day_at(s, n)
	var e := {"t": at, "shop": str(d["id"]), "n": n, "day": Fmt.day_of(at - DAY), "sales": 0, "cost": 0, "net": 0, "short": 0}
	var first := not s.met.has("first:shop_close")
	var c0 := counts(s)
	sh["days"] = int(c0["days"])
	sh["offs"] = int(c0["offs"])
	if int(num["cost"]) <= int(sh["balance"]):
		e["kind"] = "close"
		e["sales"] = int(num["sales"])
		e["cost"] = int(num["cost"])
		e["net"] = int(num["net"])
		e["slow"] = bool(num["slow"])
		e["rain"] = bool(num["rain"])
		sh["days"] = int(sh["days"]) + 1
		sh["balance"] = int(sh["balance"]) + int(num["net"])
		sh["net"] = int(sh.get("net", 0)) + int(num["net"])
		sh["off"] = false
		if first:
			s.met = s.met + ["first:shop_close"]
			Life.record(s, str(d["first_close"]))
			Helper.note(s, "H27")
			e["first"] = true
	else:
		e["kind"] = "off"
		e["short"] = int(num["cost"]) - int(sh["balance"])   # 그날 실제 비용(비 포함) 기준으로 고정(2026-12-22 5·6편 재측정)
		sh["offs"] = int(sh["offs"]) + 1
		sh["off"] = true
		if not s.met.has("first:shop_off"):
			s.met = s.met + ["first:shop_off"]
			Helper.note(s, "H28")
		Life.record(s, "%s %d일: %s" % [d["name"], int(e["day"]), ui("holiday_log").replace("{부족}", Fmt.won(int(e["short"])))])
	sh["done"] = n
	e["balance"] = int(sh["balance"])
	s.shop = sh
	log_add(s, e)
	return e


static func log_add(s: GameState, e: Dictionary) -> void:
	var lg := s.shop_log.duplicate()
	lg.append(e)
	var keep := int(cfg()["log_keep"])
	if lg.size() > keep:
		lg = lg.slice(lg.size() - keep)
	s.shop_log = lg


## a(포함)~b(제외) 사이 마감 합계 {"net", "sales", "cost", "days", "off"}. 정산 보고용.
static func window(s: GameState, a: int, b: int) -> Dictionary:
	var out := {"net": 0, "sales": 0, "cost": 0, "days": 0, "off": 0}
	for e: Dictionary in s.shop_log:
		var t := int(e["t"])
		if t < a or t >= b:
			continue
		match str(e["kind"]):
			"close":
				out["net"] = int(out["net"]) + int(e["net"])
				out["sales"] = int(out["sales"]) + int(e["sales"])
				out["cost"] = int(out["cost"]) + int(e["cost"])
				out["days"] = int(out["days"]) + 1
			"off":
				out["off"] = int(out["off"]) + 1
	return out


## 이 가게를 연 뒤 지금까지의 영업 손익 합계(장부 줄을 줄여도 맞게 가게에 따로 쌓는다).
static func total_net(s: GameState) -> int:
	return int(s.shop.get("net", 0)) if has(s) else 0


## 행동 하나가 지나며 생긴 마감(n0번째 장부 줄 뒤)을 결과에 붙인다: 띠 글과 무대 반응.
static func result(s: GameState, n0: int, res: Dictionary) -> void:
	if s.shop_log.size() <= n0:
		return
	var net := 0
	var closes := 0
	var off: Dictionary = {}
	var first: Dictionary = {}
	var last: Dictionary = {}
	for i in range(n0, s.shop_log.size()):
		var e: Dictionary = s.shop_log[i]
		if str(e["kind"]) == "close":
			net += int(e["net"])
			closes += 1
			last = e
			if e.get("first", false):
				first = e
		elif str(e["kind"]) == "off":
			off = e
	if closes == 0 and off.is_empty():
		return
	var d := shop(str((last if not last.is_empty() else off)["shop"]))
	var text := ""
	if not off.is_empty():
		text = ui("holiday_band").replace("{가게}", str(d["short"])).replace("{부족}", Fmt.won(int(off["short"])))
	elif not first.is_empty():
		text = str(d["first_close"])
	else:
		text = ui("close_band").replace("{가게}", str(d["short"])).replace("{날}", str(int(last["day"]))).replace("{손익}", Fmt.signed_won(net))
	if not res.has("rewards"):
		res["rewards"] = []
	var pop := Fmt.signed_short(net) if closes > 0 else ""
	if not first.is_empty() and off.is_empty():   # 첫 마감은 돈이 개인 현금이 아니라 가게 통장에 쌓인다고 한 번 말한다
		pop = ui("first_pop").replace("{손익}", pop)
	(res["rewards"] as Array).append({"id": "shop", "text": text, "pop": pop, "net": net, "off": not off.is_empty(), "shop": str(d["id"])})
	(res["lines"] as Array).append(text)


# ---------- 영업·휴업 일수와 지난 가게 ----------

## 지금 가게의 영업한 날·휴업한 날. 옛 저장(세지 않던 판)은 개업 뒤 장부 줄로 센다.
static func counts(s: GameState) -> Dictionary:
	if not has(s):
		return {"days": 0, "offs": 0}
	if s.shop.has("days") and s.shop.has("offs"):
		return {"days": int(s.shop["days"]), "offs": int(s.shop["offs"])}
	var out := {"days": 0, "offs": 0}
	for e: Dictionary in s.shop_log:
		if str(e["shop"]) != str(s.shop["id"]) or int(e["t"]) <= int(s.shop["opened"]):
			continue
		if str(e["kind"]) == "close":
			out["days"] = int(out["days"]) + 1
		elif str(e["kind"]) == "off":
			out["offs"] = int(out["offs"]) + 1
	return out


## 가게 전체 결과 = 누계 영업 손익 - 시설 손실(이체 제외, 폐업 때 손실을 다시 빼지 않는다).
static func result_now(s: GameState) -> int:
	return total_net(s) - loss(s)


## 폐업 직전에 부른다: 지난 가게 기록 하나를 남긴다(개업 건별, 최신이 뒤).
static func keep_past(s: GameState) -> Dictionary:
	var d := mine(s)
	var c := counts(s)
	var rec := {"id": str(d["id"]), "name": str(d["name"]), "opened": int(s.shop["opened"]), "closed": s.clock,
		"days": int(c["days"]), "offs": int(c["offs"]), "net": total_net(s), "fee": int(s.shop["fee"]), "salvage": salvage(s),
		"returned": balance(s), "result": result_now(s)}
	s.shop_past = s.shop_past + [rec]
	return rec
