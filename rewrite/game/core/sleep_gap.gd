class_name SleepGap
## 잠 간격(2026-12-21 단순화 A1, 후속 결정 3c32582): 마지막 기상부터 간격이 지나야 다시 잘 수 있다. 기록이 없으면 바로 허용.
## 현재 거처 기준: 계약 집은 gap_hours_house(10시간), 무료 숙소·벤치는 gap_hours(14시간). [시험값]
## 쉬기는 기상 기준을 바꾸지 않는다. 이사·자정·재접속에도 기상 시각은 유지하고, 간격만 지금 거처로 다시 본다.


static func gap_min(s: GameState = null) -> int:
	var r: Dictionary = Db.rules()["sleep"]
	var house := s != null and s.home.begins_with("house:")
	return int(r["gap_hours_house" if house else "gap_hours"]) * 60


## 가장 빨리 잘 수 있는 시각(분).
static func next_ok(s: GameState) -> int:
	return s.last_wake + gap_min(s)


## 칸 안에 쓰는 "23:00부터" 글. 10자를 넘으면 날짜 말머리를 뺀다.
static func from_text(at: int, now: int) -> String:
	var t := "%s부터" % Fmt.rel(at, now)
	return t if t.length() <= PreviewBase.SHORT_MAX else "%s부터" % Fmt.hhmm(at)


## 잠 미리보기에 막힘 이유를 넣는다. start는 잠드는 시각(이동 뒤).
static func check(s: GameState, p: Dictionary, start: int) -> void:
	var at := next_ok(s)
	if s.last_wake < 0 or at <= start:
		return
	PreviewBase.block(p, PreviewBase.TIME, from_text(at, s.clock), "아직 안 졸려. %s부터 잘 수 있어." % Fmt.rel(at, s.clock))


static func record(s: GameState, wake: int) -> void:
	s.last_wake = wake
