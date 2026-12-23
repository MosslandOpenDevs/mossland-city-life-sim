extends RefCounted
## cli_compare 결과를 마크다운 표로 만든다(export/cli/sim_life_compare.md).

const LABEL := {"life": "life(기준선)", "work": "근무만", "bakery": "빵집", "stock3": "주식(세 종목)", "stock1": "주식(한 종목)", "bond": "인연 전념", "min": "최소", "greedy": "욕심", "bench": "벤치알바(참고)"}
const FIELDS := ["asset", "happy", "honor", "network", "achieve"]
const WINDOWS := [[0, 100], [100, 200], [200, 400], [400, 800], [800, 1800]]


static func _won(v: int) -> String:
	return Fmt.won(v)


static func _end_text(r: Dictionary) -> String:
	var sn: Dictionary = r["snap"]
	if bool(sn["ended"]):
		return "%d일 차 · %s · %d세" % [int(r["end_day"]), "자연사" if str(sn["reason"]) == "natural" else str(sn["reason"]), int(sn["age"])]
	return "미종료(%s)" % str(r["halt"])


static func _bad(r: Dictionary) -> bool:
	var sn: Dictionary = r["snap"]
	return not bool(sn["ended"]) or str(sn["reason"]) != "natural" or str(sn["grade"]) == "C"


static func build(chars: Array, results: Dictionary, secs: Dictionary) -> Array[String]:
	var out: Array[String] = ["# 한 인생 전략 비교 (1,800일, 8명 같은 인생 시드)", ""]
	out.append("목적: 한 가지 방법만 써도 되는가, 다른 전략이 의미 있게 이기거나 지는가. 규칙·데이터·화면은 그대로이고 전략(자동 행동 순서)만 다르다. 게임 속 돈은 모두 가상이다.")
	out.append("규칙: 20세 시작, 1,801일 06시 자연사, 성적표 다섯 분야 각 20%, 80 S · 75 A · 55 B. 시드 `sim:<캐릭터>`는 모든 전략이 같다(근무 사건·시세·비·친구 추첨이 같은 날 같은 값).")
	out.append("")
	out.append_array(_main_table(chars, results))
	out.append_array(_summary(chars, results))
	out.append_array(_matrix(chars, results))
	out.append_array(_special(chars, results))
	out.append_array(_checkpoints(chars, results))
	out.append_array(_approx())
	return out


static func _main_table(chars: Array, results: Dictionary) -> Array[String]:
	var out: Array[String] = ["## 1. 전략 x 캐릭터 결과", "",
		"| 전략 | 캐릭터 | 끝 | 최종 순자산 | 자산 | 행복 | 명예 | 인맥 | 업적 | 총점 | 등급 | 쓰러짐 | 정산 못 냄 | 행동 수 | 휴일 | 친구 | 약속 |",
		"|---|---|---|---:|---:|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|"]
	for st: String in results:
		for r: Dictionary in results[st]:
			var sn: Dictionary = r["snap"]
			var sc: Dictionary = sn["scores"]
			var cells := PackedStringArray([LABEL[st], str(r["name"]), _end_text(r), _won(int(sn["final"]))])
			for k: String in FIELDS:
				cells.append("%.1f" % float(sc.get(k, 0.0)))
			cells.append("%.1f" % float(sn["avg"]))
			cells.append(str(sn["grade"]))
			cells.append("%d" % int(r["collapse"]))
			cells.append("%d/%d" % [int(r["unpaid_settles"]), int(r["settles"])])
			cells.append(str(r["steps"]))
			cells.append(str(r["holidays"]))
			cells.append(str(sn["friends"]))
			cells.append(str(sn["promises"]))
			out.append("| " + " | ".join(cells) + " |")
	out.append("")
	out.append("정산 못 냄 = 월 정산에서 미납이 있었던 횟수 / 전체 정산 횟수. 휴일 = 코스를 간 횟수(휴일 기록 수). 친구·약속은 인생 끝 시점.")
	out.append("")
	return out


static func _avg(arr: Array) -> float:
	var t := 0.0
	for v: Variant in arr:
		t += float(v)
	return t / maxi(1, arr.size())


static func _summary(chars: Array, results: Dictionary) -> Array[String]:
	var out: Array[String] = ["## 2. 전략별 요약", "",
		"| 전략 | 평균 총점 | 최저~최고 | S | A | B | C | 평균 순자산 | 평균 자산점 | 평균 행복 | 평균 명예 | 평균 인맥 | 평균 업적 | 쓰러짐 합계 | 정산 못 낸 인생 | 평균 휴일 | 평균 친구 | 미종료 |",
		"|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|"]
	for st: String in results:
		var avgs: Array = []
		var nws: Array = []
		var g := {"S": 0, "A": 0, "B": 0, "C": 0}
		var f := {}
		for k: String in FIELDS:
			f[k] = []
		var col := 0
		var unp := 0
		var hol: Array = []
		var fr: Array = []
		var open := 0
		for r: Dictionary in results[st]:
			var sn: Dictionary = r["snap"]
			avgs.append(float(sn["avg"]))
			nws.append(int(sn["final"]))
			g[str(sn["grade"])] = int(g.get(str(sn["grade"]), 0)) + 1
			for k: String in FIELDS:
				(f[k] as Array).append(float((sn["scores"] as Dictionary).get(k, 0.0)))
			col += int(r["collapse"])
			unp += 1 if int(r["unpaid_settles"]) > 0 else 0
			hol.append(int(r["holidays"]))
			fr.append(int(sn["friends"]))
			open += 0 if bool(sn["ended"]) else 1
		out.append("| %s | %.1f | %.1f ~ %.1f | %d | %d | %d | %d | %s | %.1f | %.1f | %.1f | %.1f | %.1f | %d | %d/%d | %.0f | %.1f | %d |" % [LABEL[st], _avg(avgs), avgs.min(), avgs.max(),
			int(g["S"]), int(g["A"]), int(g["B"]), int(g["C"]), _won(int(_avg(nws))), _avg(f["asset"]), _avg(f["happy"]), _avg(f["honor"]), _avg(f["network"]), _avg(f["achieve"]), col, unp, chars.size(), _avg(hol), _avg(fr), open])
	out.append("")
	return out


static func _matrix(chars: Array, results: Dictionary) -> Array[String]:
	var out: Array[String] = ["## 3. 캐릭터별 총점 행렬과 전략 사이 차이", ""]
	var head := "| 캐릭터 |"
	var sep := "|---|"
	for st: String in results:
		head += " %s |" % LABEL[st]
		sep += "---:|"
	head += " 최고 | 최저 | 차이 | 최고 전략 | 최저 전략 |"
	sep += "---:|---:|---:|---|---|"
	out.append(head)
	out.append(sep)
	var best_gap := -1.0
	var worst_gap := 1e9
	var gaps: Array = []
	var gaps7: Array = []   # 요청한 7전략만(참고용 벤치알바 제외)
	for i in chars.size():
		var row := "| %s |" % str(results["life"][i]["name"])
		var hi := -1.0
		var lo := 1e9
		var hs := ""
		var ls := ""
		var hi7 := -1.0
		var lo7 := 1e9
		for st: String in results:
			var v := float((results[st][i]["snap"] as Dictionary)["avg"])
			row += " %s%.1f%s |" % [str(results[st][i]["snap"]["grade"]) + " ", v, ""]
			if v > hi:
				hi = v
				hs = LABEL[st]
			if v < lo:
				lo = v
				ls = LABEL[st]
			if st != "bench":
				hi7 = maxf(hi7, v)
				lo7 = minf(lo7, v)
		gaps.append(hi - lo)
		gaps7.append(hi7 - lo7)
		best_gap = maxf(best_gap, hi - lo)
		worst_gap = minf(worst_gap, hi - lo)
		row += " %.1f | %.1f | %.1f | %s | %s |" % [hi, lo, hi - lo, hs, ls]
		out.append(row)
	out.append("")
	out.append("캐릭터마다 전략 사이 총점 차이: 최대 %.1f · 최소 %.1f · 평균 %.1f (참고 전략 벤치알바 뺀 7전략만이면 최대 %.1f · 최소 %.1f · 평균 %.1f). 칸의 글자는 등급, 숫자는 총점." % [best_gap, worst_gap, _avg(gaps), (gaps7 as Array).max(), (gaps7 as Array).min(), _avg(gaps7)])
	out.append("")
	return out


static func _special(chars: Array, results: Dictionary) -> Array[String]:
	var out: Array[String] = ["## 4. S 등급이 나온 경우와 나쁜 인생(C 이하·조기 종료)", ""]
	var s_rows: Array[String] = []
	var bad_rows: Array[String] = []
	var top_row := ""
	var top := -1.0
	for st: String in results:
		for r: Dictionary in results[st]:
			var sn: Dictionary = r["snap"]
			var sc: Dictionary = sn["scores"]
			var line := "%s · %s: 총점 %.1f %s (자산 %.1f / 행복 %.1f / 명예 %.1f / 인맥 %.1f / 업적 %.1f) · 순자산 %s · 휴일 %d · 친구 %d · 약속 %d · 가게 %s" % [LABEL[st], r["name"], float(sn["avg"]), sn["grade"],
				float(sc.get("asset", 0)), float(sc.get("happy", 0)), float(sc.get("honor", 0)), float(sc.get("network", 0)), float(sc.get("achieve", 0)), _won(int(sn["final"])),
				int(r["holidays"]), int(sn["friends"]), int(sn["promises"]), "있음" if str(sn["shop"]) != "" or int(sn["shop_past"]) > 0 else "없음"]
			if str(sn["grade"]) == "S":
				s_rows.append("- " + line)
			if _bad(r):
				bad_rows.append("- %s · %s" % [line, _end_text(r)])
			if float(sn["avg"]) > top:
				top = float(sn["avg"])
				top_row = line
	out.append("S가 나온 경우: %d건" % s_rows.size())
	out.append_array(s_rows)
	out.append("가장 높은 총점: " + top_row)
	out.append("")
	out.append("나쁜 인생(C 등급이거나 자연사 전에 끝남): %d건" % bad_rows.size())
	out.append_array(bad_rows)
	out.append("")
	return out


static func _checkpoints(chars: Array, results: Dictionary) -> Array[String]:
	var out: Array[String] = ["## 5. life 전략의 시점별 순자산과 새로 열린 것", "",
		"순자산은 돈 탭 순자산(현금 + 집 정리 값 + 차 + 주식 + 가게). 1,800일 칸은 최종 순자산(성적표 기준).", "",
		"| 캐릭터 | 100일 | 200일 | 400일 | 800일 | 1,800일(끝) |", "|---|---:|---:|---:|---:|---:|"]
	var sums := {100: 0, 200: 0, 400: 0, 800: 0, 1800: 0}
	for r: Dictionary in results["life"]:
		var cp: Dictionary = r["cp"]
		var cells := PackedStringArray([str(r["name"])])
		for d: int in [100, 200, 400, 800]:
			var v := int((cp.get(d, {}) as Dictionary).get("nw", 0))
			sums[d] = int(sums[d]) + v
			cells.append(_won(v))
		sums[1800] = int(sums[1800]) + int(r["snap"]["final"])
		cells.append(_won(int(r["snap"]["final"])))
		out.append("| " + " | ".join(cells) + " |")
	var n := maxi(1, chars.size())
	out.append("| **평균** | %s | %s | %s | %s | %s |" % [_won(int(sums[100]) / n), _won(int(sums[200]) / n), _won(int(sums[400]) / n), _won(int(sums[800]) / n), _won(int(sums[1800]) / n)])
	out.append("")
	out.append("구간별로 새로 생긴 것(일 차 기준, `이름 (몇 명, 평균 일 차)`). 모든 인생이 같은 길을 가므로 '뒤로 갈수록 새 사건이 있는가'를 본다.")
	out.append("")
	out.append("| 구간 | 새로 열린 것 |")
	out.append("|---|---|")
	for w: Array in WINDOWS:
		var agg: Dictionary = {}
		for r: Dictionary in results["life"]:
			for k: String in r["first"]:
				var d := int(r["first"][k])
				if d > int(w[0]) and d <= int(w[1]):
					if not agg.has(k):
						agg[k] = []
					(agg[k] as Array).append(d)
		var items := PackedStringArray()
		for k: String in agg:
			var a: Array = agg[k]
			items.append("%s (%d명, %d일)" % [k, a.size(), int(_avg(a))])
		items.sort()
		out.append("| %d~%d일 | %s |" % [int(w[0]), int(w[1]), ", ".join(items) if not items.is_empty() else "(없음)"])
	out.append("")
	var late := 0
	for r: Dictionary in results["life"]:
		for k: String in r["first"]:
			if int(r["first"][k]) > 800 and not str(k).begins_with("사진: last"):
				late += 1
	out.append("800일 뒤 새로 생긴 항목(마지막 사진 제외) 수: %d (8명 합계)." % late)
	out.append("")
	return out


static func _approx() -> Array[String]:
	return ["## 6. 전략을 어떻게 근사했는가", "",
		"- life: 기존 `cli_strategies`의 life 그대로(월세 → 정규직 지원·승진 → 노점 개업 → 안부·이틀에 한 번 휴일). 기준선.",
		"- 근무만: 기존 career 전략(월세·식사·잠·정규직 지원·승진·알바). 가게·주식·안부·휴일 없음. 마지막 24시간에 끝까지 보내기만 더함(전략 공통, 인생을 끝내는 규칙 행동).",
		"- 빵집: life와 같은 순서·같은 개업 기준(여유돈 = 현금 - 다음 정산 - 30만 원이 시설비 + 통장 입금 1,200만 원 이상)에 가게만 온뜰 작은 빵집으로. 폐업하지 않는다. 휴일·안부는 life와 같음.",
		"- 주식(세 종목): career 근무 + 첫 방 계약 뒤 여유돈(현금 - 정산 - 30만 원)의 절반씩 거듭, 산 돈이 가장 적은 종목부터 산다(사실상 여유돈 전부, 10만 원 미만이면 멈춤). 정산 하루 전 현금이 모자라면 가장 비싼 보유분을 팔아 채운다. 안부·가게·휴일 없음.",
		"- 주식(한 종목): 위와 같되 모든 돈을 첫 종목 한 곳에만.",
		"- 인연 전념: 집 계약까지는 알바, 그 뒤 승진·정규직 없이, 매일(휴일 기록의 마지막 날과 하루 이상 차이) 06~22시 체력 40 이상이면 휴일 코스(약속 없는 친구 → 친구 돌아가며 → 혼자) · 안부. 코스 비용을 내고도 현금이 다음 정산 + 10만 원 이상 남아야 간다. 현금이 다음 정산 + 70만 원 미만으로 내려가면 알바(basic)로 생계만 번다. 넉넉하고 코스를 못 가는 시간은 잠·쉬기·오가기로 보낸다. 가게·주식 없음. '생계에 필요한 만큼만 일하기'는 현금 임계(70만 원)로 근사했다.",
		"- 최소: 집 계약·일 없이 무료 급식과 잠(벤치)만. 시간이 남으면 쉬기·공원 오가기. 가장 게으른 길의 근사다.",
		"- 욕심: 근무(정규직 승진) + 빵집 + 안부·휴일을 날마다(간격 1일, 06~22시, 체력 50 이상). 주식은 넣지 않았다(요청에 없음). 빵집 개업은 life와 같은 자금 기준이라 근무 수입으로 시설비가 모이는 때를 기다린다.",
		"- 벤치알바(참고): 기존 bench 전략(집 계약 없이 벤치·무료 급식, 시간당 보수 높은 알바). 최소와 다른 점은 일을 하는 것뿐이라 표에 참고로 더했다. 총점 차이 요약의 '7전략'에서는 뺐다.",
		"- 공통: 마지막 24시간 안에서는 끝 시각까지 보내기(마지막 날 행동). 전략 행동이 막히면 기존 fallback(잠 → 쉬기 → 오가기)으로 시간을 보낸다. 무작위는 쓰지 않는다. 같은 인생 시드라 시세·비·근무 사건이 전략마다 같은 날 같은 값이다(다만 근무 사건은 근무 횟수에 따라 달라진다)."]
