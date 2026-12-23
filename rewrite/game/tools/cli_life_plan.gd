extends RefCounted
## 7편 시뮬 표(--sim life --days 1800): 전략 life(근무·정규직·월세·노점·안부·휴일, 마지막 24시간엔 끝까지 보내기)로
## 8명이 자연사까지 한 인생을 산다. 끝나는 시점, 성적표 다섯 분야와 등급 분포, 사진 네 장 달성률을 본다.


static func snap(s: GameState) -> Dictionary:
	var e := s.ended
	var shots: Dictionary = {}
	var mate := "-"
	for ph: Dictionary in e.get("photos", s.photos):
		shots[str(ph["id"])] = Fmt.day_of(int(ph["t"]))
		if str(ph["id"]) == "last":
			mate = str((ph.get("who", []) as Array).slice(1).front()) if (ph.get("who", []) as Array).size() > 1 else "혼자"
	return {"ended": not e.is_empty(), "reason": str(e.get("reason", "-")), "t": int(e.get("t", s.clock)), "age": Life.age(s),
		"final": int((e.get("worth", {}) as Dictionary).get("final", Bank.net_worth(s))), "scores": e.get("scores", {}), "avg": float(e.get("avg", 0.0)),
		"grade": str(e.get("grade", "-")), "shots": shots, "past": s.shop_past.size(), "shop_now": e.has("shop_now"),
		"rank": Career.rank(s) if Career.employed(s) else -1, "friends": Bond.contacts(s).filter(func(p: Dictionary) -> bool: return Bond.is_friend(s, str(p["id"]))).size(),
		"notes": s.life_notes.duplicate(), "mate": mate, "pending": s.pending_settlement.is_empty()}


static func table(days: int, results: Array) -> Array[String]:
	var out: Array[String] = ["# 7편 전 생애 시뮬 (전략 life, %d일)" % days, "",
		"규칙(7편 시험값): 20세 시작, 30일에 한 살, 1,801일 06시(80세) 자연사. 마지막 24시간엔 [마지막 날까지 보내기]. 성적표 다섯 분야 각 20%, 80 S · 75 A · 55 B(codex 3e57fcf). 업적 = 사진 앞 세 장 달성 수 × 100 ÷ 3.",
		"전략 life: 월세 → 정규직(지원·승진) → 노점 개업 → 안부·이틀에 한 번 휴일. 5·6편 조정(행복 −2/−1, 국밥 +5, 해변 재방문 +10) 반영.", "",
		"| 캐릭터 | 끝 | 사유 | 나이 | 최종 순자산 | 자산 | 행복 | 명예 | 인맥 | 업적 | 총점 | 등급 | 저녁 | 입주 | 납부 | 마지막 | 함께 | 예고 | 행동 수 | 멈춤 |",
		"|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|---|---|---|---|---|---:|---|"]
	var grades := {}
	var shot_n := {"dinner": 0, "home": 0, "calendar": 0, "last": 0}
	var sum_avg := 0.0
	var ended := 0
	for r: Dictionary in results:
		var L: Dictionary = r.get("life", {})
		var sc: Dictionary = L.get("scores", {})
		var sh: Dictionary = L.get("shots", {})
		for k: String in shot_n:
			if sh.has(k):
				shot_n[k] = int(shot_n[k]) + 1
		if bool(L.get("ended", false)):
			ended += 1
			grades[str(L["grade"])] = int(grades.get(str(L["grade"]), 0)) + 1
			sum_avg += float(L["avg"])
		var cells := PackedStringArray([str(r["name"]), Fmt.when(int(L.get("t", 0))), str(L.get("reason", "-")), str(L.get("age", 0)), Fmt.won(int(L.get("final", 0)))])
		for k: String in ["asset", "happy", "honor", "network", "achieve"]:
			cells.append("%.1f" % float(sc.get(k, 0.0)))
		cells.append("%.1f" % float(L.get("avg", 0.0)))
		cells.append(str(L.get("grade", "-")))
		for k: String in ["dinner", "home", "calendar", "last"]:
			cells.append("%d일" % int(sh[k]) if sh.has(k) else "-")
		cells.append(str(L.get("mate", "-")))
		cells.append(",".join(PackedStringArray(L.get("notes", []))))
		cells.append(str(r["steps"]))
		cells.append(str(r["halt"]) if str(r["halt"]) != "" else "-")
		out.append("| " + " | ".join(cells) + " |")
	out.append("")
	var gl := PackedStringArray()
	for g: String in ["S", "A", "B", "C"]:
		gl.append("%s %d" % [g, int(grades.get(g, 0))])
	var n := maxi(1, results.size())
	out.append("끝난 인생 %d/%d · 등급 %s · 평균 총점 %.1f" % [ended, results.size(), " · ".join(gl), sum_avg / maxi(1, ended)])
	out.append("사진 달성률: 저녁 %d%% · 입주 %d%% · 납부 %d%% · 마지막 %d%%" % [100 * int(shot_n["dinner"]) / n, 100 * int(shot_n["home"]) / n, 100 * int(shot_n["calendar"]) / n, 100 * int(shot_n["last"]) / n])
	out.append("")
	out.append("읽는 법: 끝은 종료 시각(1,801일 차 06:00이면 자연사 정각). 최종 순자산은 돈 탭 순자산에서 아직 빠지지 않은 발생 비용만 뺀 값. 행복은 인생 전체 게임 시간 평균. 명예는 첫 정규직 근무·첫 개업 25, 첫 승진 50, 최고 직책 75. 인맥은 친구 10 + 약속 15(상한 100). 업적은 사진 앞 세 장 달성 수 × 100 ÷ 3(마지막 사진 제외). 사진 칸은 찍힌 날, 함께는 마지막 사진 속 약속 친구(없으면 혼자). 예고 d30·d1은 30일 전·하루 전 기록.")
	return out
