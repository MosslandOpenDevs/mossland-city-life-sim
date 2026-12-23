extends RefCounted
## 5편 자동 시뮬 전략 shop: 일 고르기는 career(정규직 지원·승진) 그대로, 가게 결정만 더한다(시간이 안 드는 장부 일, 결정적).
## 첫 방을 계약한 뒤 여유돈(현금 - 다음 정산 예상 - 생활비 여유)으로 개업비가 되면 그 사람의 가게(SHOP_OF, 없으면 노점)를 연다.
## 가게 통장이 최초 입금 + 여유를 넘으면 넘는 만큼 꺼낸다. 다음 정산에 개인 현금이 모자라면 모자란 만큼 꺼낸다. 폐업하지 않는다.
## 비교: 같은 캐릭터·같은 인생 시드로 career 전략(근무만)을 같은 날수 돌린 순자산. 결과는 sim_shop.md.

const KEEP := 300000          ## 생활비 여유(전략의 습관, 기획 수치 아님)
const SPARE_IN_SHOP := 300000 ## 가게 통장에 최초 입금 말고 더 남겨 둘 돈(전략의 습관)
const SHOP_OF := {}           ## 캐릭터별 가게(비면 모두 노점). 기획이 정하지 않아 가장 싼 첫 사업으로 통일한다


static func shop_for(s: GameState) -> String:
	return str(SHOP_OF.get(s.char_id, "toast"))


static func pick(s: GameState) -> Dictionary:
	if s.contract.is_empty():
		return {}
	var due := int(Bank.next_due(s)["total"])
	if not Shop.has(s):
		if s.met.has("first:shop"):
			return {}   # 한 번 연 가게를 접은 뒤 다시 열지 않는다(이 전략은 폐업하지 않음)
		var d := Shop.shop(shop_for(s))
		if s.cash - due - KEEP >= int(d["fee"]) + int(d["deposit"]):
			return {"t": "shop", "op": "open", "id": d["id"]}
		return {}
	var extra := Shop.balance(s) - int(Shop.mine(s)["deposit"]) - SPARE_IN_SHOP
	if extra >= 10000:
		return {"t": "shop", "op": "out", "amount": extra}
	var short := due - s.cash
	if short > 0 and s.next_settle - s.clock <= 1440 and Shop.balance(s) > 0:
		return {"t": "shop", "op": "out", "amount": mini(short, Shop.balance(s))}
	return {}


## 끝 상태 요약.
static func snap(s: GameState) -> Dictionary:
	var r := {"open_t": -1, "closes": 0, "offs": 0, "rain": 0, "net": 0, "out": 0, "in": 0, "first_off": -1, "id": str(s.shop.get("id", ""))}
	for e: Dictionary in s.shop_log:
		match str(e["kind"]):
			"open":
				r["open_t"] = int(e["t"])
				r["id"] = str(e["shop"])
			"close":
				r["closes"] = int(r["closes"]) + 1
				r["rain"] = int(r["rain"]) + (1 if e.get("rain", false) else 0)
				r["net"] = int(r["net"]) + int(e["net"])
			"off":
				r["offs"] = int(r["offs"]) + 1
				if int(r["first_off"]) < 0:
					r["first_off"] = int(e["t"])
			"out":
				r["out"] = int(r["out"]) + int(e["amount"])
			"in":
				r["in"] = int(r["in"]) + int(e["amount"])
	if Shop.has(s):
		r["open_t"] = int(s.shop["opened"])
	r["balance"] = Shop.balance(s)
	r["salvage"] = Shop.salvage(s)
	r["net_worth"] = Bank.net_worth(s)
	r["cash"] = s.cash
	return r


## 규칙만으로 본 가게별 연속 영업(이체·휴업 없음). 처분율은 가게별(노점 80%·카페 65%·빵집 40%).
## 비 없이: 최초 회수일(누계 영업 손익 >= 시설 손실)과 같은 날 열어 N일에 접을 때 전체 결과(누계 - 시설 손실).
static func fixed_lines() -> Array[String]:
	var out: Array[String] = ["", "## 가게별 연속 영업 (규칙만, 비·이체·휴업 없음)", "",
		"| 가게 | 개업비(시설비+통장) | 처분가 | 시설 손실 | 보통날 | 손님 적은 날 | 비 오는 날 | 30회 손익 | 최초 회수 | 60일 폐업 결과 | 95일 | 200일 |", "|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for d: Dictionary in Shop.shops():
		var loss := int(d["fee"]) - Shop.salvage_of(int(d["fee"]), Shop.salvage_rate_of(d))
		var sum := 0
		var back := -1
		var at := {}
		for n in range(1, 201):
			sum += int(Shop.day_numbers(d, n)["net"])
			if back < 0 and sum >= loss:
				back = n
			if [30, 60, 95, 200].has(n):
				at[n] = sum
		out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [d["name"], Fmt.won(int(d["fee"]) + int(d["deposit"])), Fmt.won(int(d["fee"]) - loss), Fmt.won(loss),
			Fmt.signed_won(int(Shop.day_numbers(d, 1)["net"])), Fmt.signed_won(int(Shop.day_numbers(d, 5)["net"])), Fmt.signed_won(int(Shop.day_numbers(d, 5, true)["net"])),
			Fmt.signed_won(int(at[30])), "%d일" % back if back > 0 else "-", Fmt.signed_won(int(at[60]) - loss), Fmt.signed_won(int(at[95]) - loss), Fmt.signed_won(int(at[200]) - loss)])
	out.append_array(weather_lines())
	return out


## 비 포함(시뮬 8명의 인생 시드, 2일 차 06시 개업, 이체·휴업 없음): 같은 규칙의 실제 추첨으로 최초 회수일과 N일 폐업 결과의 범위.
static func weather_lines() -> Array[String]:
	var out: Array[String] = ["", "## 비 포함 (8명 인생 시드, 2일 차 06시 개업, 이체·휴업 없음)", "",
		"| 가게 | 200일 중 비 | 최초 회수(최소~최대, 평균) | 60일 폐업 결과 | 95일 | 200일 |", "|---|---|---|---|---|---|"]
	var ids: Array = []
	for c: Dictionary in Db.characters():
		ids.append(str(c["id"]))
	for d: Dictionary in Shop.shops():
		var loss := int(d["fee"]) - Shop.salvage_of(int(d["fee"]), Shop.salvage_rate_of(d))
		var wets: Array = []
		var backs: Array = []
		var res := {60: [], 95: [], 200: []}
		for id: String in ids:
			var s := Life.new_state(id)
			s.seed = absi(hash("sim:" + id))   # cli_sim과 같은 시드
			s.shop = {"id": str(d["id"]), "start": DAY_START}
			var sum := 0
			var back := -1
			var wet := 0
			for n in range(1, 201):
				var x := Shop.day_at(s, n)
				sum += int(x["net"])
				wet += 1 if bool(x["rain"]) else 0
				if back < 0 and sum >= loss:
					back = n
				if res.has(n):
					(res[n] as Array).append(sum - loss)
			wets.append(wet)
			backs.append(back)
		out.append("| %s | %s | %s | %s | %s | %s |" % [d["name"], _span(wets, false), _span(backs, false, "일"), _span(res[60], true), _span(res[95], true), _span(res[200], true)])
	out.append("")
	out.append("비는 손님 적은 날(5일마다, 200일 중 40번)에만 20% 확률. 비 한 번마다 노점 -4.8만·카페 -8.4만·빵집 -12만(손님 적은 날 대비).")
	return out


const DAY_START := 1440 + 360   ## 2일 차 06:00(분)


static func _span(a: Array, money: bool, unit: String = "번") -> String:
	var lo: int = a.min()
	var hi: int = a.max()
	var sum := 0
	for v: int in a:
		sum += v
	var avg := int(round(sum / float(a.size())))
	if money:
		return "%s ~ %s (평균 %s)" % [Fmt.signed_won(lo), Fmt.signed_won(hi), Fmt.signed_won(avg)]
	return "%d~%d%s (평균 %d%s)" % [lo, hi, unit, avg, unit]


static func table(days: int, results: Array, base: Array) -> Array[String]:
	var out: Array[String] = ["# 5편 시뮬: shop 전략 · %d일 (시험값, 같은 core 규칙, 게임 속 가상 돈)" % days, ""]
	out.append("전략: career(정규직 지원·승진)로 일하고, 첫 방 계약 뒤 여유돈(현금 - 다음 정산 예상 - %s)으로 개업비가 되면 모아장 토스트 노점(420만 원)을 연다. 가게 통장이 최초 입금보다 %s 넘게 쌓이면 넘는 만큼 꺼내고, 정산 하루 전 개인 현금이 모자라면 모자란 만큼 꺼낸다. 폐업하지 않는다." % [Fmt.won(KEEP), Fmt.won(SPARE_IN_SHOP)])
	out.append("비교 '근무만': 같은 캐릭터·같은 인생 시드로 career 전략만 %d일." % days)
	out.append("")
	out.append("| 캐릭터 | 개업 | 마감 | 비 | 휴업 | 영업 손익 | 꺼낸 돈 | 가게 통장 | 처분가 | 근무 | 순자산 | 근무만 순자산 | 차이 | 근무만 근무 | 막힘 | 근무만 막힘 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var opened := 0
	var sum_diff := 0
	for i in results.size():
		var r: Dictionary = results[i]
		var b: Dictionary = base[i] if i < base.size() else {}
		var e: Dictionary = r.get("shop_end", {})
		var nw := int(e.get("net_worth", 0))
		var bnw := int(b.get("net_worth", 0))
		if int(e.get("open_t", -1)) >= 0:
			opened += 1
		sum_diff += nw - bnw
		out.append("| %s | %s | %d번 | %d번 | %d번 | %s | %s | %s | %s | %d회 | %s | %s | %s | %d회 | %d | %d |" % [r["name"], "%d일" % Fmt.day_of(int(e["open_t"])) if int(e.get("open_t", -1)) >= 0 else "-",
			int(e.get("closes", 0)), int(e.get("rain", 0)), int(e.get("offs", 0)), Fmt.signed_won(int(e.get("net", 0))), Fmt.won(int(e.get("out", 0))), Fmt.won(int(e.get("balance", 0))), Fmt.won(int(e.get("salvage", 0))),
			int(r["shifts"]), Fmt.won(nw), Fmt.won(bnw), Fmt.signed_won(nw - bnw), int(b.get("shifts", 0)), int(r["stuck"]), int(b.get("stuck", 0))])
	out.append("")
	out.append("개업 %d명 / %d명 · 순자산 차이 합계 %s" % [opened, results.size(), Fmt.signed_won(sum_diff)])
	for r: Dictionary in results:
		if str(r.get("halt", "")) != "":
			out.append("- %s: %s" % [r["name"], r["halt"]])
	out.append_array(fixed_lines())
	out.append("")
	out.append("읽는 법: 날짜는 일 차. 영업 손익 = 06시 마감분 합계(이체 제외). 순자산 = 현금 + 집 정리 값 + 차 + 주식 + 가게 통장 + 처분가. '차이' = 가게를 연 순자산 - 근무만 순자산(같은 근무 전략이라 근무 횟수는 거의 같다).")
	return out
