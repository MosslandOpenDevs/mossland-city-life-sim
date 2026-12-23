extends RefCounted
## 글자 판 3편(내 집·은행·차) 명령. 웹의 [돈] 탭과 같은 core(Bank·MoneyCalc·ContractCalc)를 쓴다.
##   돈            지갑·집·모스은행·차를 한 번에(웹 [돈] 탭)
##   갚기 [전부]   대출 원금 100만 원(또는 전부+쌓인 이자) 갚기
##   차 사기 [id] / 차 팔기
##   이사 <집> [월세|전세|매매] [대출]   = 계약(집이 있으면 이사로 처리)

const CMDS := ["돈", "갚기", "차", "이사"]


static func view(s: GameState) -> Array[String]:
	var d := Bank.next_due(s)
	var out: Array[String] = ["[돈] 지금 쓸 돈 %s · 순자산 %s" % [Fmt.won(s.cash), Fmt.won(Bank.net_worth(s))]]
	out.append("다음 정산 %s · 예상 %s (월세 %s · 이자 %s · 차 %s · 미납 %s)" % [Fmt.when(s.next_settle), Fmt.won(int(d["total"])),
		Fmt.won(int(d["rent"])), Fmt.won(int(d["interest"])), Fmt.won(int(d["upkeep"])), Fmt.won(int(d["unpaid"]))])
	if s.contract.is_empty():
		out.append("집: %s · %s" % [Life.home_name(s), Goal.text(s)])
	else:
		var rel := Bank.release(s)
		out.append("집: %s %s · 지금 정리하면 %s" % [Life.home_name(s), Life.type_name(str(s.contract["type"])), Fmt.won(int(rel["value"]))])
	if Bank.has_loan(s):
		var p := int(s.loan["principal"])
		out.append("모스은행 대출: 원금 %s · 30일 이자 %s · 쌓인 이자 %s" % [Fmt.won(p), Fmt.won(Bank.interest_30d(p)), Fmt.won(int(round(Bank.interest_at(s, s.clock))))])
	else:
		out.append("모스은행 대출: 없음")
	if not s.stocks.is_empty():
		out.append("모스증권: 평가액 %s · 평가손익 %s (`증권`)" % [Fmt.won(Market.value(s)), Fmt.signed_won(Market.value(s) - Market.total_cost(s))])
	if Bank.has_car(s):
		var c := Bank.car_data(str(s.car["id"]))
		out.append("차: %s · 팔면 %s%s" % [c["name"], Fmt.won(Bank.car_sale_value(s)), "" if Bank.drives(s) else " · 벤치라 운행 안 함"])
	else:
		for c: Dictionary in Bank.cars():
			out.append("차: 없음 · %s [%s] %s, 30일 유지비 %s" % [c["name"], c["id"], Fmt.won(int(c["price"])), Fmt.won(int(c["upkeep"]))])
	return out


## 명령 → spec. 실패하면 {"err"}. "돈"은 보기라 {"view": true}.
static func resolve(s: GameState, cmd: String, args: PackedStringArray) -> Dictionary:
	match cmd:
		"돈":
			return {"view": true}
		"갚기":
			return {"spec": {"t": "bank", "op": "repay", "all": not args.is_empty() and args[0] == "전부"}}
		"차":
			if args.is_empty():
				return {"view": true}
			if args[0] == "팔기":
				return {"spec": {"t": "car", "op": "sell"}}
			if args[0] == "사기":
				var id := args[1] if args.size() > 1 else str(Bank.cars()[0]["id"])
				return {"spec": {"t": "car", "op": "buy", "id": id}}
			return {"err": "`차 사기 [id]` 또는 `차 팔기`."}
	return {"err": "몰라."}


## 계약 인자에서 '대출'을 빼고 최대 대출 원을 돌려준다(없으면 0).
static func take_loan_flag(args: PackedStringArray) -> Array:
	var rest := PackedStringArray()
	var want := false
	for a: String in args:
		if a == "대출":
			want = true
		else:
			rest.append(a)
	return [rest, want]
