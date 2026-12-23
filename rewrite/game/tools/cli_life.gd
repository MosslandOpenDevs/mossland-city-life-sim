extends RefCounted
## 글자 판 7편(한 인생) 명령. 웹의 기록·앨범·은퇴 검토와 같은 core(Ending·Album·LifeCalc)를 쓴다.
##   인생                 나이·마지막 날·남은 시간, 지금까지의 사진과 성적표 미리 보기(끝나기 전 값)
##   앨범                 사진 네 칸(빈칸은 조건), 끝났으면 결말·성적표·지난 가게
##   은퇴 / 은퇴 확정     은퇴 검토(현재 순자산·미반영 비용·최종 예상액) / 이 인생 끝내기
##   마지막날             마지막 24시간 안에서만: 끝 시각까지 보내기
##   건너뛰기 <일>        시험용 빠른 길(웹 화면에는 없음): 그 일수만큼 일반 대기처럼 시간을 보낸다(포만·행복 감소·청구·가게 마감 그대로).
##                        끝 시각 한 시간 전에서 멈춘다(끝내기는 게임 규칙으로만).

const DAY := 1440


static func resolve(cmd: String, args: PackedStringArray) -> Dictionary:
	match cmd:
		"인생":
			return {"view": "life"}
		"앨범":
			return {"view": "album"}
		"은퇴":
			if not args.is_empty() and args[0] == "확정":
				return {"spec": {"t": "life", "op": "retire"}}
			return {"view": "retire"}
		"마지막날":
			return {"spec": {"t": "life", "op": "pass"}}
		"건너뛰기":
			if args.is_empty() or not args[0].is_valid_int():
				return {"err": "`건너뛰기 <일>`처럼 일수를 써."}
			return {"skip": int(args[0])}
	return {"err": "모르는 명령"}


static func view(s: GameState, what: String) -> Array[String]:
	if what == "retire":
		var p := Actions.preview(s, {"t": "life", "op": "retire"})
		var out: Array[String] = ["[%s]" % Ending.ui("retire_title")]
		for ln: Array in p.get("lines", []):
			out.append("%s: %s" % [ln[0], ln[1]])
		for n: String in p.get("notes", []):
			out.append(n)
		out.append(Ending.ui("retire_text"))
		out.append("%s  %s" % [Helper.who(), Helper.line("H31")])
		out.append("확정하려면 `은퇴 확정`.")
		return out
	if not s.ended.is_empty():
		return ended(s.ended)
	var out2: Array[String] = ["[인생] %s · %s" % [s.name, Ending.me_line(s)]]
	if Ending.last_day(s):
		out2.append("마지막 24시간: `마지막날`로 끝 시각까지 보낼 수 있어.")
	out2.append_array(photos(s.photos, false))
	if what == "life":
		var w := Ending.worth(s)
		var sc := Ending.scores(s, int(w["final"]))
		out2.append("지금 끝낸다면: 최종 순자산 %s · 총점 %.1f · 등급 %s" % [Fmt.won(int(w["final"])), float(sc["avg"]), sc["grade"]])
		for k: String in sc["fields"]:
			out2.append("  %s %.1f점 · %s" % [Ending.data()["ui"]["fields"][k], float(sc["fields"][k]), sc["why"][k]])
	return out2


static func photos(shots: Array, done: bool) -> Array[String]:
	var out: Array[String] = ["사진 (공개 업적 %d / 3)" % Album.scored_in(shots)]
	for d: Dictionary in Album.defs():
		var ph := Album.get_photo(shots, str(d["id"]))
		if ph.is_empty():
			out.append("  · %s: %s" % [d["name"], Ending.ui("empty_done") if done else str(d["need"])])
		else:
			out.append("  · %s: %s %d세 %s · 「%s」 · %s" % [d["name"], Fmt.when(int(ph["t"])), int(ph.get("age", 0)), ph.get("place_name", ""), ph.get("caption", ""), ", ".join(PackedStringArray(ph.get("who", [])))])
	return out


static func ended(e: Dictionary) -> Array[String]:
	var w: Dictionary = e.get("worth", {})
	var out: Array[String] = ["[결말] " + str(e.get("line", "")), "%s · 최종 순자산 %s · 총점 %.1f · 등급 %s" % [Fmt.when(int(e["t"])), Fmt.won(int(w.get("final", 0))), float(e.get("avg", 0.0)), e.get("grade", "")]]
	for k: String in e.get("scores", {}):
		out.append("  %s %.1f점 · %s" % [Ending.data()["ui"]["fields"][k], float(e["scores"][k]), e["why"][k]])
	out.append(Ending.ui("achieve_note"))
	if bool(e.get("old", false)):
		out.append(Ending.ui("old_happy").replace("{때}", Fmt.when(int(e.get("happy_from", 0)))))
	out.append_array(photos(e.get("photos", []), true))
	for p: Dictionary in e.get("shop_past", []):
		out.append("지난 가게: %s · 전체 결과 %s" % [p["name"], Fmt.signed_won(int(p["result"]))])
	if e.has("shop_now"):
		out.append("운영 중: %s · 통장 %s · 처분 예상가 %s" % [e["shop_now"]["name"], Fmt.won(int(e["shop_now"]["balance"])), Fmt.won(int(e["shop_now"]["salvage"]))])
	out.append("%s  %s" % [Helper.who(), Helper.line("H32")])
	return out


## 시험용 빠른 길: 하루씩 일반 대기(포만·행복·경계 처리)로 시간을 보낸다. 끝 시각 1시간 전에서 멈춘다.
static func skip(s: GameState, days: int) -> Array[String]:
	if not s.ended.is_empty():
		return ["못 함: 이 인생은 끝났어."]
	var target := mini(s.clock + days * DAY, Ending.end_at(s) - 60)
	var settles := 0
	while s.clock < target:
		var step := mini(DAY, target - s.clock)
		var p := PreviewBase.finish(s, PreviewBase.make(s, "건너뛰기", "", 0, step, 0))
		PreviewBase.apply(s, p)
		Ending.track(s)
		Happy.sync(s)
		if not s.pending_settlement.is_empty():
			settles += 1
			s.pending_settlement = {}
	return ["(시험용 빠른 길) %s까지 보냈어. 정산 %d번 · %s" % [Fmt.when(s.clock), settles, Ending.me_line(s)]]
