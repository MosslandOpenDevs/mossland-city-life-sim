## 글자 판 `준비` 명령: 시험용으로 상태 몇 가지를 바로 맞춘다(Codex가 하루 시간표 같은 사례를 같은 출발점에서 따라 해 보려는 용도).
## 규칙은 건드리지 않고 값만 바꾼다. 예: `준비 체력=56 포만=28 시각=06:00 기상=06:00 지력=14.5`
## 키: 체력, 포만, 행복, 현금, 시각, 기상(잠 간격 기준), 위치(장소 id), 횟수(일터id:횟수), 능력 이름(지력, 화술 ...).
## 시각은 `HH:MM`(지금 날짜) 또는 `일:HH:MM`(예: 2:06:00 = 2일 차 06:00).

const HELP := "`준비 키=값 ...` 시험용. 키: 체력 포만 행복 현금 시각 기상 위치 횟수 와 능력 이름(지력 등). 시각은 HH:MM 또는 일:HH:MM."


static func _minutes(s: GameState, v: String) -> int:
	var parts := v.split(":")
	if parts.size() == 2:
		return (Fmt.day_of(s.clock) - 1) * 1440 + int(parts[0]) * 60 + int(parts[1])
	if parts.size() == 3:
		return (int(parts[0]) - 1) * 1440 + int(parts[1]) * 60 + int(parts[2])
	return -1


static func apply(s: GameState, args: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	if args.is_empty():
		out.append(HELP)
		return out
	var abilities: Array = Db.file("characters")["abilities"]
	for a: String in args:
		var kv := a.split("=")
		if kv.size() != 2:
			return ["못 함: `%s`는 `키=값` 모양이어야 해. %s" % [a, HELP]]
		var k := kv[0]
		var v := kv[1]
		match k:
			"체력":
				s.hp = clampf(float(v), 0.0, s.hp_max)
			"포만":
				s.full = clampf(float(v), 0.0, s.full_max)
			"행복":
				s.happy = clampf(float(v), 0.0, s.happy_max)
			"현금":
				s.cash = int(v)
			"시각", "기상":
				var m := _minutes(s, v)
				if m < 0:
					return ["못 함: 시각은 HH:MM 또는 일:HH:MM으로 써 줘. (%s)" % a]
				if k == "시각":
					s.clock = m
				else:
					s.last_wake = m
			"횟수":   # 일터 근무 횟수를 바로 맞춤(예: 횟수=cafe:4)
				var pc := v.split(":")
				if pc.size() != 2 or FirstMonth.cfg(pc[0]).is_empty():
					return ["못 함: `횟수=일터id:횟수` 모양이어야 해(예: 횟수=cafe:4)."]
				s.place_counts[pc[0]] = int(pc[1])
				if int(pc[1]) >= FirstMonth.need():
					s.regulars[pc[0]] = s.clock
				if s.month_first.is_empty() and int(pc[1]) > 0:
					s.month_first = {"place": pc[0], "t": s.clock}
			"위치":
				if Db.place(v).is_empty():
					return ["못 함: `%s` 장소를 몰라." % v]
				s.location = v
			_:
				if not abilities.has(k):
					return ["못 함: `%s` 키를 몰라. %s" % [k, HELP]]
				s.abilities[k] = float(v)
	out.append("[준비] 시험용으로 바꿨어. 시각 %s · 체력 %d · 포만감 %d · 현금 %s" % [Fmt.when(s.clock), Fmt.stat(s.hp), Fmt.stat(s.full), Fmt.won(s.cash)])
	return out
