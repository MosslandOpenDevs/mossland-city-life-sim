## 글자 판의 출력 글. 확인창(ConfirmSheet)과 결과 화면이 보이는 내용을 순수 글자로 만든다.
## 계산은 하지 않고 core의 미리보기·결과만 글로 옮긴다.


static func stats_line(s: GameState) -> String:
	return "체력 %d/%d · 포만감 %d/%d · 행복도 %d/%d" % [Fmt.stat(s.hp), int(s.hp_max), Fmt.stat(s.full), int(s.full_max), Fmt.stat(s.happy), int(s.happy_max)]


## 확인창과 같은 내용: 제목·시간·줄들·상태 변화·남는 현금·안내·막힘 이유.
static func preview(s: GameState, p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.append("[미리보기] %s  (상태는 바뀌지 않음)" % str(p.get("title", "")))
	var kind: String = p.get("kind", "")
	if kind != "contract" and kind != "work" and p.has("end"):
		var t := "%s → %s (%s)" % [Fmt.hhmm(s.clock), Fmt.rel(int(p["end"]), s.clock), Fmt.dur(int(p["end"]) - s.clock)]
		if int(p.get("travel", 0)) > 0 and kind != "move":
			t += " · 이동 %s 포함" % Fmt.dur(int(p["travel"]))
		out.append("시간: " + t)
	for ln: Array in p.get("lines", []):
		out.append(str(ln[1]) if str(ln[0]) == "" else "%s: %s" % [ln[0], ln[1]])
	if p.has("hp1"):
		var parts: Array[String] = []
		for k: Array in [["체력", "hp"], ["포만감", "full"], ["행복도", "happy"]]:
			var a := Fmt.stat(float(p[k[1] + "0"]))
			var b := Fmt.stat(float(p[k[1] + "1"]))
			parts.append("%s %d → %d (%+d)" % [k[0], a, b, b - a])
		out.append("상태: " + " · ".join(parts))
	var grow: Dictionary = p.get("grow", {})
	if not grow.is_empty() and kind != "work":
		out.append("성장: " + PreviewBase.grow_text(grow))
	if int(p.get("cost", 0)) > 0 and kind != "contract":
		out.append("남는 현금: %s (지금 %s)" % [Fmt.won(s.cash - int(p["cost"])), Fmt.won(s.cash)])
	for n: String in p.get("notes", []):
		out.append("안내: " + n)
	if p.has("confirm") or kind == "contract":
		out.append("확인창: 이 행동은 [취소][계속]을 한 번 묻는다")
	if p.has("expiry_warn"):
		out.append("주의: " + str(p["expiry_warn"]))
	if p.get("ok", false):
		out.append("실행하면: " + str(p.get("button", "실행")))
	else:
		if str(p.get("short", "")) != "":
			out.append("못 함(칸 안 글): " + str(p["short"]))
		for r: String in p.get("reasons", []):
			out.append("못 함: " + r)
	if kind == "work" and not p.get("today", true):
		out.append("(오늘 근무는 놓쳤어. 다음 근무는 명령 끝에 `다음`을 붙여 봐)")
	return out


## 실행 전후 값을 모아 둔다.
static func snapshot(s: GameState) -> Dictionary:
	return {"clock": s.clock, "cash": s.cash, "hp": Fmt.stat(s.hp), "full": Fmt.stat(s.full), "happy": Fmt.stat(s.happy),
		"loc": s.location, "home": s.home, "ab": s.abilities.duplicate(), "rec": s.records.size(), "unpaid": s.unpaid}


## 바뀐 값을 +/-로 보인다.
static func diff(b: Dictionary, s: GameState) -> Array[String]:
	var out: Array[String] = []
	out.append("시각: %s → %s" % [Fmt.when(int(b["clock"])), Fmt.when(s.clock)])
	var dc := s.cash - int(b["cash"])
	if dc != 0:
		out.append("현금: %s → %s (%s)" % [Fmt.won(int(b["cash"])), Fmt.won(s.cash), Fmt.signed_won(dc)])
	else:
		out.append("현금: %s (변화 없음)" % Fmt.won(s.cash))
	out.append("체력 %d → %d (%+d) · 포만감 %d → %d (%+d) · 행복도 %d → %d (%+d)" % [
		b["hp"], Fmt.stat(s.hp), Fmt.stat(s.hp) - int(b["hp"]), b["full"], Fmt.stat(s.full), Fmt.stat(s.full) - int(b["full"]),
		b["happy"], Fmt.stat(s.happy), Fmt.stat(s.happy) - int(b["happy"])])
	if str(b["loc"]) != s.location:
		out.append("위치: %s → %s" % [Db.place(str(b["loc"])).get("name", ""), Db.place(s.location).get("name", "")])
	if str(b["home"]) != s.home:
		out.append("거처: %s → %s" % [_home_of(str(b["home"])), Life.home_name(s)])
	var ab := PackedStringArray()
	for a: String in s.abilities:
		var d := float(s.abilities[a]) - float((b["ab"] as Dictionary).get(a, 0.0))
		if absf(d) > 0.00001:
			ab.append("%s %+.2f" % [a, d])
	if not ab.is_empty():
		out.append("능력: " + ", ".join(ab))
	if s.unpaid != int(b["unpaid"]):
		out.append("못 낸 주거비: %s → %s" % [Fmt.won(int(b["unpaid"])), Fmt.won(s.unpaid)])
	for i in range(int(b["rec"]), s.records.size()):
		var r: Dictionary = s.records[i]
		out.append("새 기록: %s %s" % [Fmt.when(int(r["t"])), r["text"]])
	return out


static func _home_of(h: String) -> String:
	if h == "bench":
		return "중앙공원 벤치"
	return str(Db.place(h).get("name", h))


## 행동 결과: 화면의 결과 줄과 같은 문구 + 바뀐 값 + 보상·사건 + 띠와 목표.
static func result(s: GameState, res: Dictionary, before: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.append("[결과] %s" % str(res.get("title", "")))
	for ln: String in res.get("lines", []):
		out.append("  " + ln)
	out.append_array(diff(before, s))
	for rw: Dictionary in res.get("rewards", []):
		out.append("  [보상] " + str(rw.get("text", "")))
	if res.has("event"):
		out.append("  [사건] " + str(res["event"].get("text", "")))
	if res.has("memory"):
		out.append("  " + str(res["memory"].get("line", "")))
	if res.has("collapse"):
		out.append("  [쓰러짐] " + str(PlaceMenu.band(s)["text"]))
	out.append("띠: %s · 목표: %s" % [str(PlaceMenu.band(s)["text"]), Goal.text(s)])
	return out


## 30일 정산 보고.
static func settlement(r: Dictionary, s: GameState) -> Array[String]:
	var out: Array[String] = []
	out.append("[%d번째 30일 정산] %s" % [int(r["number"]), Fmt.when(int(r["at"]))])
	out.append("입주: %s · 지금 거처: %s" % ["했어" if r["moved_in"] else "아직", r["residence"]])
	out.append("번 돈: %s" % Fmt.won(int(r["earned"])))
	out.append("쓴 돈(생활비): %s" % Fmt.won(int(r["spent"])))
	if int(r["deposit"]) > 0:
		out.append("목돈(보증금·집·차): %s" % Fmt.won(int(r["deposit"])))
	out.append("이번 주거비: %s (낸 돈 %s)" % [Fmt.won(int(r["rent"])), Fmt.won(int(r["paid"]))])
	if int(r.get("interest", 0)) > 0 or int(r.get("upkeep", 0)) > 0:
		out.append("대출 이자: %s · 차 유지비: %s" % [Fmt.won(int(r.get("interest", 0))), Fmt.won(int(r.get("upkeep", 0)))])
	if int(r["unpaid"]) > 0:
		out.append("못 낸 주거비: %s (다음 수입에서 먼저 갚는다)" % Fmt.won(int(r["unpaid"])))
	out.append("사용 가능 현금: %s" % Fmt.won(int(r["cash"])))
	out.append("반환 예정 보증금: %s (미납·미정산 월세 차감 후)" % Fmt.won(int(r.get("refund", 0))))
	for k: Array in [["big_shop_fee", "목돈 · 가게 시설비 -"], ["big_shop_sale", "목돈 · 시설 처분대금 +"], ["big_shop_in", "이체 · 가게 통장에 넣음 "], ["big_shop_out", "이체 · 가게 통장에서 돌려받음 "]]:
		if int(r.get(k[0], 0)) > 0:
			out.append("%s%s" % [k[1], Fmt.won(int(r[k[0]]))])
	if r.has("net_worth"):   # 합계 대신 정산 당시 순자산(돈 탭과 같은 식, 주식·가게 포함)
		out.append("정산 당시 순자산: %s (주식 %s · 가게 %s 포함)" % [Fmt.won(int(r["net_worth"])), Fmt.won(int(r.get("w_stock", 0))), Fmt.won(int(r.get("w_shop", 0)))])
	else:
		out.append("합계: %s" % Fmt.won(int(r["cash"]) + int(r.get("refund", 0))))
	if int(r.get("bonus", 0)) > 0:
		out.append("그중 단골 수당: %s (%d회, 기본급과 별도)" % [Fmt.won(int(r["bonus"])), int(r.get("bonus_n", 0))])
	for ln: String in r.get("month", []):
		out.append("첫 달 기록: " + ln)
	out.append("다음 목표: " + Goal.text(s))
	return out
