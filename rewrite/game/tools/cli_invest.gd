extends RefCounted
## 글자 판 4편(투자) 명령. 웹의 모스증권 화면과 같은 core(Market·StockCalc)를 쓴다. 게임 속 가상 회사·가상 돈이다.
##   증권                         세 종목의 지금 값·전일 대비·뉴스와 내 보유(웹 모스증권 화면)
##   주식 사기 <종목> [수량]      지금 값에 사기(수량 없으면 1주). 종목은 id나 이름(네이놈·쿠빵·농담)
##   주식 팔기 <종목> [수량|전부]

const CMDS := ["증권", "주식"]


static func view(s: GameState) -> Array[String]:
	var out: Array[String] = ["[%s] %s · %s" % [Market.ui("title"), Market.ui("tag"), Market.basis_text(s)]]
	for st: Dictionary in Market.stocks():
		var id := str(st["id"])
		var ch := Market.change(s, id)
		out.append("%s [%s] %s · %s %s %s · %s" % [st["name"], id, Fmt.won(Market.price(s, id)), Market.change_label(s), Market.arrow(ch), Market.pct_text(ch), st["where"]])
		var nw := Market.news(s, id)
		if not nw.is_empty():
			var k := int(nw["tick"])
			out.append("  %s · %s" % [Market.ui("news").replace("{날}", str(Market.tick_day(k))).replace("{시}", "%02d" % Market.tick_hour(k)).replace("{글}", str(nw["text"])),
				Market.ui("news_move").replace("{표}", Market.arrow(float(nw["move"]))).replace("{율}", Market.pct_text(float(nw["move"])))])
		var q := Market.held(s, id)
		if q > 0:
			out.append("  내 보유 %d주 · 평가손익 %s" % [q, Fmt.signed_won(Market.pl(s, id))])
	out.append("보유 평가액 %s" % Fmt.won(Market.value(s)))
	out.append(Market.ui("pl_note"))
	out.append(Market.ui("advice"))
	return out


static func find(word: String) -> String:
	for st: Dictionary in Market.stocks():
		if str(st["id"]) == word or str(st["name"]) == word:
			return str(st["id"])
	return ""


## 명령 → spec. 실패하면 {"err"}. "증권"은 보기라 {"view": true}.
static func resolve(s: GameState, cmd: String, args: PackedStringArray) -> Dictionary:
	if cmd == "증권" or args.is_empty():
		return {"view": true}
	if args.size() < 2 or not (args[0] == "사기" or args[0] == "팔기"):
		return {"err": "`주식 사기 <종목> [수량]` 또는 `주식 팔기 <종목> [수량|전부]`."}
	var id := find(args[1])
	if id == "":
		return {"err": "`%s` 종목을 몰라. 네이놈·쿠빵·농담 중에서 골라." % args[1]}
	var qty := 1
	if args.size() > 2:
		qty = Market.held(s, id) if args[2] == "전부" else int(args[2].trim_suffix("주"))
	return {"spec": {"t": "stock", "op": "buy" if args[0] == "사기" else "sell", "id": id, "qty": qty}}
