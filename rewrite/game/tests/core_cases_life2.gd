extends "res://tests/core_case_base.gd"
## 시험 묶음 15: 7편 마무리(codex 3e57fcf, notes/playtest-chapter-7.md).
## 업적 100점 환산 · 미반영 0원 숨김 · 은퇴 안내 문구 · 마지막 사진(약속 친구·동률·독사진·은퇴 이름) · 남은 시간 글 ·
## 끝 시각 넘는 칸의 이유 줄 · 옛 저장의 끼니 사진 복원(동행 끼니 인정)과 기록 날짜.

const DAY := 1440


func run() -> void:
	t_achieve()
	t_retire_lines()
	t_last_photo()
	t_left_text()
	t_over_line()
	t_old_dinner()


func _new() -> GameState:
	var s := Life.new_state("somi")
	s.seed = 4242
	return s


func t_achieve() -> void:
	eq(snappedf(Ending.achieve_score(0), 0.01), 0.0, "업적 0장 0점")
	eq(snappedf(Ending.achieve_score(1), 0.01), 33.33, "업적 1장 33.3점")
	eq(snappedf(Ending.achieve_score(3), 0.01), 100.0, "업적 3장 100점")
	var s := _new()
	s.photos = [{"id": "dinner"}, {"id": "home"}, {"id": "calendar"}, {"id": "last"}]
	eq(snappedf(float(Ending.scores(s, 0)["fields"]["achieve"]), 0.01), 100.0, "마지막 사진은 업적에서 뺀다")
	eq(int(Ending.data()["score"]["honor"]["top"]), 75, "명예 상한 75")


func t_retire_lines() -> void:
	var s := _new()
	var p := Actions.preview(s, {"t": "life", "op": "retire"})
	var names: Array = []
	for ln: Array in p["lines"]:
		names.append(str(ln[0]))
	ok(not names.has(Ending.ui("worth_extra")), "미반영 0원이면 줄 숨김")
	ok(names.has(Ending.ui("worth_now")) and names.has(Ending.ui("worth_final")), "현재 순자산·최종 예상액")
	eq((p["notes"] as Array).size(), 0, "이미 뺀 비용 설명 줄 없음")
	ok(Ending.ui("retire_text").contains("성적표와 지난 가게 기록은 앨범에 남아"), "은퇴 안내 새 문구")
	ok(not Ending.ui("retire_text").contains("칭호"), "칭호·꾸미기 안내 뺌")


func t_last_photo() -> void:
	var s := _new()
	Album.take_last(s, "natural")
	var ph := Album.get_photo(s.photos, "last")
	eq((ph["who"] as Array).size(), 1, "약속 친구 없으면 독사진")
	eq(str(ph["caption"]), str(Album.def("last")["caption"]), "독사진 문구")
	var t := _new()
	t.bonds = {"yunseo": {"friend": 10, "promise": 500}, "dohyun": {"friend": 10, "promise": 900}, "bom": {"friend": 10}}
	eq(Album.last_mate(t), "dohyun", "약속 기록일이 가장 늦은 친구")
	t.bonds["yunseo"] = {"friend": 10, "promise": 900}
	eq(Album.last_mate(t), "yunseo", "동률이면 연락처 앞 순서")
	Album.take_last(t, "natural")
	var p2 := Album.get_photo(t.photos, "last")
	eq((p2["who"] as Array).size(), 2, "약속 친구와 둘")
	eq(str(p2["caption"]), str(Album.def("last")["caption_pair"]), "둘 문구")
	var r := _new()
	var res := {"lines": [], "rewards": []}
	Ending.finish(r, "retire", res)
	var p3 := Album.get_photo(r.ended["photos"], "last")
	eq(str(p3["name"]), str(Album.def("last")["retire"]["name"]), "은퇴는 은퇴 사진 이름")
	ok(str(p3["name"]) != str(Album.def("last")["name"]), "은퇴 이름이 자연사와 다름")


func t_left_text() -> void:
	eq(Ending.left_text(DAY), "24시간", "남은 24시간은 '24시간'")
	eq(Ending.left_text(DAY - 5), "23시간 55분", "23시간 55분")
	eq(Ending.left_text(DAY * 2 + 120), "2일 2시간", "이틀 넘으면 일·시간")
	var s := _new()
	s.clock = Ending.end_at(s) - DAY + 30
	var p := Actions.preview(s, {"t": "life", "op": "pass"})
	ok(str((p["lines"] as Array)[0][1]).begins_with("23시간 30분이 지나면"), "보내기 확인 남은 시간 정확히 (%s)" % str((p["lines"] as Array)[0][1]))


func _over_preview(s: GameState) -> Dictionary:
	for j: Dictionary in Db.jobs():
		var p := Actions.preview(s, {"t": "work", "id": str(j["id"])})
		if bool(p.get("over_end", false)) and (p["blocks"] as Array).size() >= 2:
			return p
	return {}


func t_over_line() -> void:
	var s := _new()
	s.clock = Ending.end_at(s) - 120
	var p := _over_preview(s)
	ok(not p.is_empty(), "끝 시각 넘고 다른 이유도 걸린 공고가 있다")
	if p.is_empty():
		return
	var line := PreviewBase.why_line(p)
	ok(line.begins_with("! " + Ending.ui("over_short")), "이유 줄 앞에 '! 마지막 날 넘음' (%s)" % line)
	ok(line.contains(" · "), "다른 이유도 함께 (%s)" % line)
	var q := {"short": "체력 부족", "blocks": [{"prio": 5, "short": "체력 부족"}]}
	eq(PreviewBase.why_line(q), "체력 부족", "끝과 무관하면 그대로")


func t_old_dinner() -> void:
	var s := _new()
	s.clock = 30 * DAY
	s.ledger = [{"t": 2 * DAY, "kind": "income", "amount": 60000, "text": "카페 근무"},
		{"t": 3 * DAY, "kind": "expense", "amount": -5000, "text": "시장 국밥 · 윤서와"}]
	s.bond_log = [{"t": 3 * DAY + 60, "course": "gukbap", "with": "yunseo"}]
	s.first_room = 31 * DAY - 1440
	var d := s.to_dict()
	for k: String in ["life_id", "hm", "photos"]:
		d.erase(k)
	var o := GameState.from_dict(d)
	var ph := Album.get_photo(o.photos, "dinner")
	ok(not ph.is_empty(), "옛 저장: 장부의 동행 국밥으로 저녁 사진 복원")
	if ph.is_empty():
		return
	eq(int(ph["t"]), 3 * DAY, "사진 날짜 = 장부 날짜")
	ok((ph["who"] as Array).size() == 2, "같이 먹은 사람도 사진에")
	var rec_t := -1
	for r: Dictionary in o.records:
		if str(r["text"]).contains(str(ph["name"])):
			rec_t = int(r["t"])
	eq(rec_t, 3 * DAY, "기록 날짜도 사진 날짜와 같다")
