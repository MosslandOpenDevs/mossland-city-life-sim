extends RefCounted
## 4편 자동 시뮬 전략 invest: 일 고르기는 career(정규직 지원·승진) 그대로, 돈 결정 하나만 더한다(시간이 안 드는 모스폰 거래, 결정적).
## 첫 방을 계약한 뒤 여유돈(현금 - 다음 정산 예상 - 생활비 여유)이 BUY_MIN 이상이면 그 절반을 세 종목에 똑같이 나눠 산다. 팔지 않는다.
## 시세는 게임 시간 규칙(06·18시) 그대로이고 인생 시드는 시뮬마다 같다(cli_sim). 결과는 sim_invest.md.
## ROADMAP 2026-12-22 1번: 고정 100만 원 상당 보유의 회차별 절대 변동액 중앙값, 30·120일 손익 분포, 일반 회차 등락 폭도 같이 적는다.

const KEEP := 300000      ## 생활비 여유(전략의 습관, 기획 수치 아님)
const BUY_MIN := 100000   ## 이보다 여유가 적으면 사지 않는다(전략의 습관)
const FIXED := 1000000    ## 고정 보유 측정: 시작가로 세 종목에 똑같이 나눠 산 100만 원어치
const EXTRA_SEEDS := 92   ## 고정 보유 분포용 인생 시드 수(8명 시드에 더함)


static func spare(s: GameState) -> int:
	return s.cash - int(Bank.next_due(s)["total"]) - KEEP


## 다음 주식 주문 하나(없으면 빈 사전). 세 종목 중 산 돈이 가장 적은 것부터 채운다.
static func pick(s: GameState) -> Dictionary:
	if s.contract.is_empty() or spare(s) < BUY_MIN:
		return {}
	var budget := spare(s) / 2
	var best := ""
	for st: Dictionary in Market.stocks():
		var id := str(st["id"])
		if best == "" or Market.cost(s, id) < Market.cost(s, best):
			best = id
	var qty := (budget / 3) / maxi(1, Market.price(s, best))
	if qty <= 0:
		return {}
	var spec := {"t": "stock", "op": "buy", "id": best, "qty": qty}
	return spec if bool(Actions.preview(s, spec).get("ok", false)) else {}


static func snap(s: GameState) -> Dictionary:
	return {"cost": Market.total_cost(s), "value": Market.value(s), "net": Bank.net_worth(s), "cash": s.cash}


static func _p(seed: int, id: String, k: int) -> int:
	return maxi(1, int(round(Market.price_f_seed(seed, id, k))))


## 고정 보유(시작가로 산 100만 원어치)의 회차별 평가액 목록.
static func _fixed_values(seed: int, last_k: int) -> PackedInt64Array:
	var out := PackedInt64Array()
	var qs := {}
	for st: Dictionary in Market.stocks():
		qs[str(st["id"])] = (FIXED / Market.stocks().size()) / int(st["base"])
	for k in last_k + 1:
		var v := 0
		for id: String in qs:
			v += int(qs[id]) * _p(seed, id, k)
		out.append(v)
	return out


static func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	a.sort()
	var n := a.size()
	return float(a[n / 2]) if n % 2 == 1 else (float(a[n / 2 - 1]) + float(a[n / 2])) / 2.0


## 일반 회차(사건 아님) 등락률이 0.15% 또는 0.55%에서 반올림 오차 안인지 센다(미반올림 값 기준).
static func _step_check(seeds: Array, last_k: int) -> Dictionary:
	var c := Market.cfg()
	var a := absf(float(c["stock_step"]) - float(c["common_step"]))
	var b := float(c["stock_step"]) + float(c["common_step"])
	var good := 0
	var bad := 0
	var ev := 0
	for seed: int in seeds:
		for st: Dictionary in Market.stocks():
			var id := str(st["id"])
			for k in range(1, last_k + 1):
				var r := absf(Market.price_f_seed(seed, id, k) / Market.price_f_seed(seed, id, k - 1) - 1.0)
				var e := Market.event_at(seed, k)
				if not e.is_empty() and str(e["id"]) == id:
					ev += 1
					continue
				if absf(r - a) < 1e-9 or absf(r - b) < 1e-9:
					good += 1
				else:
					bad += 1
	return {"good": good, "bad": bad, "events": ev}


static func fixed_lines(results: Array, days: int) -> Array[String]:
	var seeds: Array = []
	for r: Dictionary in results:
		seeds.append(int(r.get("seed", 0)))
	for i in EXTRA_SEEDS:
		seeds.append(absi(hash("sim:fixed:%d" % i)))
	var k30 := Market.tick_at(Market.start_clock() + 30 * 1440)
	var kend := Market.tick_at(Market.start_clock() + days * 1440)
	var moves: Array = []
	var p30: Array = []
	var pend: Array = []
	for seed: int in seeds:
		var v := _fixed_values(seed, kend)
		for k in range(1, v.size()):
			moves.append(absi(v[k] - v[k - 1]))
		p30.append(v[k30] - v[0])
		pend.append(v[kend] - v[0])
	var chk := _step_check(seeds.slice(0, 8), kend)
	var out: Array[String] = ["", "## 고정 100만 원 상당 보유 (시작가에 세 종목 똑같이, 팔지 않음, 인생 시드 %d개)" % seeds.size(), ""]
	out.append("- 회차(06·18시)별 평가액 절대 변동 중앙값 %s · 가장 큰 변동 %s" % [Fmt.won(int(_median(moves.duplicate()))), Fmt.won(int(moves.max()))])
	out.append("- 30일 평가손익: 최저 %s · 중앙 %s · 최고 %s" % [Fmt.signed_won(int(p30.min())), Fmt.signed_won(int(_median(p30.duplicate()))), Fmt.signed_won(int(p30.max()))])
	out.append("- %d일 평가손익: 최저 %s · 중앙 %s · 최고 %s" % [days, Fmt.signed_won(int(pend.min())), Fmt.signed_won(int(_median(pend.duplicate()))), Fmt.signed_won(int(pend.max()))])
	out.append("- 일반 회차 등락 폭(8명 시드, 미반올림): 0.15%%·0.55%% 일치 %d회 · 벗어남 %d회 · 사건 회차 %d회" % [int(chk["good"]), int(chk["bad"]), int(chk["events"])])
	return out


static func table(days: int, results: Array) -> Array[String]:
	var out: Array[String] = ["# 4편 시뮬: invest 전략 · %d일 (시험값, 같은 core 규칙, 가상 돈 · 투자 조언 아님)" % days, ""]
	out.append("전략: career(정규직 지원·승진)로 일하고, 첫 방 계약 뒤 여유돈(현금 - 다음 정산 예상 - %s)이 %s 이상이면 그 절반을 네이놈·쿠빵·농담에 똑같이 나눠 산다. 팔지 않는다." % [Fmt.won(KEEP), Fmt.won(BUY_MIN)])
	out.append("시세: 게임 시간 규칙(06·18시 갱신, 공통 ±0.20%·종목 ±0.35%, 5일마다 한 종목 ±1.5%). 인생 시드는 캐릭터마다 고정. 미접속·기기 시각은 영향 없음.")
	out.append("")
	out.append("| 캐릭터 | 첫 매수 | 매수 횟수 | 30일 산 돈 | 30일 평가손익 | 60일 평가손익 | %d일 산 돈 | %d일 평가액 | 평가손익 | 손익률 | 현금 | 순자산 | 주식 없었다면 | 근무 | 막힘 |" % [days, days])
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var sum_pl := 0
	var sum_cost := 0
	for r: Dictionary in results:
		var e: Dictionary = r.get("inv_end", {})
		var d30: Dictionary = r.get("inv30", {})
		var d60: Dictionary = r.get("inv60", {})
		var pl := int(e.get("value", 0)) - int(e.get("cost", 0))
		sum_pl += pl
		sum_cost += int(e.get("cost", 0))
		var rate := "-" if int(e.get("cost", 0)) == 0 else Market.pct_text(float(pl) / int(e["cost"]))
		out.append("| %s | %s | %d번 | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %d회 | %d |" % [r["name"], r.get("inv_first", "-"), int(r.get("inv_n", 0)),
			Fmt.won(int(d30.get("cost", 0))), Fmt.signed_won(int(d30.get("value", 0)) - int(d30.get("cost", 0))), Fmt.signed_won(int(d60.get("value", 0)) - int(d60.get("cost", 0))),
			Fmt.won(int(e.get("cost", 0))), Fmt.won(int(e.get("value", 0))), Fmt.signed_won(pl), rate, Fmt.won(int(e.get("cash", 0))), Fmt.won(int(e.get("net", 0))), Fmt.won(int(e.get("net", 0)) - pl), int(r["shifts"]), int(r["stuck"])])
	out.append("")
	out.append("합계: 산 돈 %s · 평가손익 %s (%s)" % [Fmt.won(sum_cost), Fmt.signed_won(sum_pl), "-" if sum_cost == 0 else Market.pct_text(float(sum_pl) / sum_cost)])
	out.append_array(fixed_lines(results, days))
	out.append("")
	out.append("읽는 법: 날짜는 그 일을 한 날(일 차). 평가액 = 보유 수량 x 그때 값, 평가손익 = 평가액 - 산 돈(팔기 전엔 현금이 아니다). '주식 없었다면' = 순자산 - 평가손익(같은 행동을 했다고 본 값).")
	return out
