class_name CareerCalc
## 정규직 지원·승진·이직·퇴사의 미리보기와 실행. 시간이 흐르지 않고(면접·시험 없음), 돈도 들지 않는다.
## spec: {"t":"career","op":"apply|promote|quit","career":진로 id}. 이미 다른 진로에 재직 중인 apply는 이직이다.


static func preview(s: GameState, spec: Dictionary) -> Dictionary:
	var op := str(spec.get("op", ""))
	var c := Career.find(str(spec.get("career", Career.current(s).get("id", ""))))
	var p := PreviewBase.make(s, "", "", 0, 0, 0)
	p["kind"] = "career"
	p["op"] = op
	p["end"] = s.clock
	p["career_id"] = str(c.get("id", ""))
	if c.is_empty() and op != "quit":
		return PreviewBase.blocked("알 수 없는 진로", PreviewBase.PLACE, "없는 진로", "없는 진로야.")
	match op:
		"apply":
			_apply(s, c, p)
		"promote":
			_promote(s, p)
		"quit":
			_quit(s, p)
		_:
			PreviewBase.block(p, PreviewBase.PLACE, "알 수 없음", "알 수 없는 일이야.")
	return PreviewBase.finish(s, p)


static func _gate(s: GameState, k: Dictionary, p: Dictionary) -> void:
	if not Career.open(s):
		PreviewBase.block(p, PreviewBase.PLACE, "아직 안 열림", Career.text("need_open"))
		return
	if not bool(k["ab_ok"]):
		PreviewBase.block(p, PreviewBase.ABILITY, "%s %d 필요" % [JobNeed.ab(str(k["ability"])), int(k["ab_need"])], "%s이(가) %d 이상이어야 해. 지금 %s." % [JobNeed.ab(str(k["ability"])), int(k["ab_need"]), JobNeed.num(float(k["ab_have"]))])
	if not bool(k["h_ok"]):
		PreviewBase.block(p, PreviewBase.ABILITY, "%s 경력 부족" % k["group"], "%s 경력이 %s 필요해. 지금 %s." % [k["group"], Fmt.dur(int(k["h_need"])), Fmt.dur(int(k["h_have"]))])


static func _apply(s: GameState, c: Dictionary, p: Dictionary) -> void:
	var switching := Career.employed(s)
	var t := Career.tier(0)
	var name := Career.title(c, 0)
	p["title"] = ("이직 · " if switching else "지원 · ") + name
	p["rank"] = 0
	p["lines"].append(["일터", str(Db.place(str(c["place"])).get("name", ""))])
	p["lines"].append(["직책", "%s → %s → %s" % [Career.title(c, 0), Career.title(c, 1), Career.title(c, 2)]])
	p["lines"].append(["보수", "회당 %s" % Fmt.won(int(t["pay"]))])
	var sh: Dictionary = Career.data()["shift"]
	p["lines"].append(["근무", "매일 %s부터 %s" % [str(sh["start"]), Fmt.dur(int(sh["hours"]) * 60)]])
	for ln: String in Career.need_lines(s, c, 0):
		p["lines"].append(["조건", ln])
	if switching:
		for ln: String in Career.compare_lines(s, c):
			p["notes"].append(ln)
		if str(s.employment["career"]) == str(c["id"]):
			PreviewBase.block(p, PreviewBase.PLACE, "재직 중", "지금 일하는 곳이야.")
	if not bool(c.get("open", false)):
		PreviewBase.block(p, PreviewBase.PLACE, "모집 안 함", "지금은 이 직장이 사람을 뽑지 않아.")
	_gate(s, Career.check(s, c, 0), p)
	p["button"] = "%s 하기 · %s" % ["이직" if switching else "지원", name]


static func _promote(s: GameState, p: Dictionary) -> void:
	if not Career.employed(s):
		p["title"] = "승진"
		PreviewBase.block(p, PreviewBase.PLACE, "재직 아님", "정규직이 아니야.")
		return
	var c := Career.current(s)
	var nxt := Career.rank(s) + 1
	if nxt > Career.top_rank():
		p["title"] = "승진 · 최고 직책"
		PreviewBase.block(p, PreviewBase.PLACE, "최고 직책", "이미 가장 높은 직책이야.")
		return
	var t := Career.tier(nxt)
	p["title"] = "승진 · %s" % Career.title(c, nxt)
	p["rank"] = nxt
	p["lines"].append(["직책", "%s → %s" % [Career.current_title(s), Career.title(c, nxt)]])
	p["lines"].append(["보수", "회당 %s → %s" % [Fmt.won(int(Career.tier(nxt - 1)["pay"])), Fmt.won(int(t["pay"]))]])
	for ln: String in Career.need_lines(s, c, nxt):
		p["lines"].append(["조건", ln])
	_gate(s, Career.check(s, c, nxt), p)
	p["button"] = "승진 신청 · %s" % Career.title(c, nxt)


static func _quit(s: GameState, p: Dictionary) -> void:
	p["title"] = "퇴사"
	if not Career.employed(s):
		PreviewBase.block(p, PreviewBase.PLACE, "재직 아님", "정규직이 아니야.")
		return
	p["lines"].append(["지금 직장", "%s · %s" % [Career.current_title(s), str(Db.place(str(Career.current(s)["place"])).get("name", ""))]])
	p["notes"].append(Career.text("quit_note"))
	p["button"] = "퇴사하기"


static func execute(s: GameState, p: Dictionary) -> Dictionary:
	var op := str(p["op"])
	var c := Career.find(str(p["career_id"]))
	var rank_ := int(p.get("rank", 0))
	var res := {"kind": "career", "op": op, "title": "", "lines": [], "rewards": []}
	var kind := ""
	match op:
		"apply":
			kind = "switch" if Career.employed(s) else "hire"
			if kind == "hire" and Rewards._once(s, "hire"):   # 첫 입사는 무대 도장 한 번(1~3편 테스트 30)
				(res["rewards"] as Array).append({"id": "hire", "text": str(Db.file("main_ui")["stamps"]["hire"])})
			s.employment = {"career": str(c["id"]), "rank": 0, "since": s.clock, "shifts": 0}
			res["title"] = Career.fmt("switched_title" if kind == "switch" else "hired_title", {"직책": Career.title(c, 0)})
			res["lines"].append(Career.fmt("hired_line", {"시각": str(Career.data()["shift"]["start"])}))
			res["lines"].append(Career.summary(c, 0))
		"promote":
			kind = "promote"
			s.employment = {"career": str(c["id"]), "rank": rank_, "since": s.clock, "shifts": int(s.employment.get("shifts", 0))}
			res["title"] = Career.fmt("promoted_title", {"직책": Career.title(c, rank_)})
			res["lines"].append(Career.fmt("promote_line", {"직책": Career.title(c, rank_)}))
			res["lines"].append("보수 회당 %s" % Fmt.won(int(Career.tier(rank_)["pay"])))
		"quit":
			kind = "quit"
			c = Career.current(s)
			rank_ = Career.rank(s)
			s.employment = {}
			res["title"] = Career.text("quit_title")
			res["lines"].append(Career.text("quit_note"))
	if kind != "quit" and rank_ < Career.top_rank():
		var nk := Career.tier(rank_ + 1)
		res["lines"].append("다음 승진: %s (%s %d · %s 경력 %s)" % [Career.title(c, rank_ + 1), JobNeed.ab(str(c["ability"])), int(nk["need_ability"]), c["group"], Fmt.dur(int(nk["need_hours"]) * 60)])
	var rec := "%s: %s." % [{"hire": "입사", "switch": "이직", "promote": "승진", "quit": "퇴사"}[kind], Career.title(c, rank_)]
	Life.record(s, rec)
	var log := s.career_log.duplicate()
	log.append({"t": s.clock, "kind": kind, "career": str(c["id"]), "rank": rank_, "text": rec})
	s.career_log = log
	return res
