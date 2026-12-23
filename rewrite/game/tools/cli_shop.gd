extends RefCounted
## 글자 판 5편(내 회사) 명령. 웹의 가게 화면과 같은 core(Shop·ShopCalc)를 쓴다. 게임 속 가상 가게·가상 돈이다.
##   가게                         가게가 없으면 세 후보(시설비·통장 입금·보통날·5일마다), 있으면 통장·다음 마감·장부(웹 가게 화면)
##   가게 열기 <가게>             개업(가게는 id나 이름: toast·토스트 노점·노점, cafe·카페, bakery·빵집)
##   가게 입금 <금액> / 가게 인출 <금액|전부>   금액은 원 숫자나 '50만'
##   가게 폐업

const CMDS := ["가게"]


static func view(s: GameState) -> Array[String]:
	var out: Array[String] = ["[%s] %s" % [Shop.ui("title"), Shop.ui("tag")]]
	if not Shop.has(s):
		out.append(Shop.ui("none"))
		for d: Dictionary in Shop.shops():
			var n1 := Shop.day_numbers(d, 1)
			var n5 := Shop.day_numbers(d, int(Shop.cfg()["slow_every"]))
			var n5r := Shop.day_numbers(d, int(Shop.cfg()["slow_every"]), true)
			var p := Actions.preview(s, {"t": "shop", "op": "open", "id": d["id"]})
			out.append("%s [%s] 시설비 %s(폐업하면 %s) · 통장 %s · 보통날 비용 %s · %s · 5일마다 %s · 비 오면 %s%s" % [d["name"], d["id"], Fmt.won(int(d["fee"])),
				Fmt.won(Shop.salvage_of(int(d["fee"]), Shop.salvage_rate_of(d))), Fmt.won(int(d["deposit"])), Fmt.won(int(n1["cost"])),
				Fmt.signed_won(int(n1["net"])), Fmt.signed_won(int(n5["net"])), Fmt.signed_won(int(n5r["net"])), "" if bool(p["ok"]) else " · 못 함: " + str(p["short"])])
		out.append(Shop.ui("rule"))
		for e: Dictionary in s.shop_past:
			out.append("지난 가게: %s · 영업 %d일 · 휴업 %d일 · 영업 손익 %s · 전체 결과 %s" % [e["name"], int(e["days"]), int(e["offs"]), Fmt.signed_won(int(e["net"])), Fmt.signed_won(int(e["result"]))])
		return out
	var d2 := Shop.mine(s)
	var nx := Shop.next_info(s)
	out.append("%s · %s" % [d2["name"], Shop.ui("status_off") if Shop.off_now(s) else Shop.ui("status_reopen") if Shop.reopening(s) else (Shop.ui("status_open") if Shop.started(s) else Shop.ui("status_wait").replace("{때}", Fmt.when(int(s.shop["start"]))))])
	out.append("가게 통장 %s · 개인 현금 %s · 폐업하면 %s(처분가 %s)" % [Fmt.won(Shop.balance(s)), Fmt.won(s.cash), Fmt.won(Shop.value(s)), Fmt.won(Shop.salvage(s))])
	var est := Shop.short_text(nx) if int(nx["short"]) > 0 else Shop.ui("next_est").replace("{손익}", Fmt.signed_won(int(nx["net"])))
	out.append("%s · %s" % [Shop.ui("next").replace("{때}", Fmt.when(int(nx["at"]))).replace("{날}", str(int(nx["day"]))), est])
	if bool(nx["then_slow"]):
		out.append(Shop.ui("then_slow").replace("{날}", str(int(nx["then_day"]))).replace("{손익}", Fmt.signed_won(int(nx["then_net"]))) + " · " + Shop.ui("next_rain").replace("{확률}", ShopCalc.chance()).replace("{손익}", Fmt.signed_won(int(nx["then_rain"]))))
	out.append("누계 영업 손익 %s · 가게 전체 결과 %s" % [Fmt.signed_won(Shop.total_net(s)), Fmt.signed_won(Shop.result_now(s))])
	var n := 0
	for i in range(s.shop_log.size() - 1, -1, -1):
		var e: Dictionary = s.shop_log[i]
		if int(e["t"]) < int(s.shop["opened"]):
			break
		match str(e["kind"]):
			"close":
				out.append("  %d일 영업%s · 매출 %s · 비용 %s · %s" % [int(e["day"]), " · 비" if e.get("rain", false) else "", Fmt.won(int(e["sales"])), Fmt.won(int(e["cost"])), Fmt.signed_won(int(e["net"]))])
			"off":
				out.append("  %d일 %s" % [int(e["day"]), Shop.ui("holiday_log").replace("{부족}", Fmt.won(int(e["short"])))])
			"in", "out":
				out.append("  %s %s %s" % [Fmt.when(int(e["t"])), Shop.ui("in_log") if str(e["kind"]) == "in" else Shop.ui("out_log"), Fmt.won(int(e["amount"]))])
			"open":
				out.append("  %s 개업 · 통장 %s" % [Fmt.when(int(e["t"])), Fmt.won(int(e["amount"]))])
		n += 1
		if n >= 8:
			break
	return out


static func find(word: String) -> String:
	for d: Dictionary in Shop.shops():
		if str(d["id"]) == word or str(d["name"]) == word or str(d["short"]) == word or str(d["short"]).ends_with(word):
			return str(d["id"])
	return ""


## '50만' · '500000' · '50만원' → 원
static func money(word: String) -> int:
	var w := word.replace(",", "").trim_suffix("원").strip_edges()
	if w.ends_with("만"):
		return int(w.trim_suffix("만")) * 10000
	return int(w)


## 명령 → spec. 실패하면 {"err"}. 인자가 없으면 보기 {"view": true}.
static func resolve(s: GameState, args: PackedStringArray) -> Dictionary:
	if args.is_empty():
		return {"view": true}
	match args[0]:
		"열기", "개업":
			if args.size() < 2:
				return {"err": "`가게 열기 <노점|카페|빵집>`."}
			var id := find(args[1])
			if id == "":
				return {"err": "`%s` 가게를 몰라. 노점·카페·빵집 중에서 골라." % args[1]}
			return {"spec": {"t": "shop", "op": "open", "id": id}}
		"입금", "인출":
			if args.size() < 2:
				return {"err": "`가게 %s <금액>`." % args[0]}
			var amt := Shop.balance(s) if args[1] == "전부" and args[0] == "인출" else money(args[1])
			return {"spec": {"t": "shop", "op": "in" if args[0] == "입금" else "out", "amount": amt}}
		"폐업":
			return {"spec": {"t": "shop", "op": "shut"}}
	return {"err": "`가게`, `가게 열기 <가게>`, `가게 입금|인출 <금액>`, `가게 폐업`."}
