class_name Happy
## 6편 행복 자연 감소와 수면 보너스(GAME_DESIGN 2026-12-22 '6 인연과 휴일' [시험값], 수치 data/bonds.json rules.happy_decay·sleep_bonus).
##   사람 탭이 열린 뒤 처음 맞는 06시부터 매일 한 번: 행복 80 이상은 −4, 61~79는 −2. 자연 감소로 60 아래로 내리지 않고 60 이하는 그대로.
##   경계를 지나는 행동은 감소를 먼저 하고 완료 효과를 더한다(미리보기 PreviewBase.make가 계산, apply가 그대로 적용).
##   s.happy_tick = 아직 적용하지 않은 다음 06시(분). 0이면 아직 정하지 않았다: 열릴 때·옛 저장은 지금 다음 06시부터(소급 없음).
##   행복 80 이상으로 숙소·집에서 잠을 시작하면 기상 체력 +3(벤치·쓰러짐 제외, 상한 적용).
## 화면과 떨어진 계산만 한다.

const DAY := 1440


static func cfg() -> Dictionary:
	return Bond.data()["rules"]["happy_decay"]


## t보다 뒤의 첫 06시(분).
static func next_tick(t: int) -> int:
	var h := int(cfg()["hour"]) * 60
	return (int(floor((t - h) / float(DAY))) + 1) * DAY + h


## 다음에 적용할 06시. 사람 탭이 닫혀 있으면 -1.
static func first_tick(s: GameState) -> int:
	if not Bond.open(s):
		return -1
	if s.happy_tick > s.clock:
		return s.happy_tick
	return next_tick(s.clock)


## 한 번 감소한 값.
static func drop(h: float) -> float:
	var c := cfg()
	var fl := float(c["floor"])
	if h <= fl:
		return h
	var d := float(c["hi"]) if h >= float(c["hi_at"]) else float(c["lo"])
	return maxf(fl, h - d)


## tick(첫 06시)부터 t1(포함)까지 06시마다 감소한 값 {"h", "n", "drop", "next"}. tick이 음수면 감소 없음.
static func over(tick: int, t1: int, h: float) -> Dictionary:
	var out := h
	var n := 0
	if tick < 0:
		return {"h": h, "n": 0, "drop": 0.0, "next": -1}
	while tick <= t1 and n < 2000:
		out = drop(out)
		n += 1
		tick += DAY
	return {"h": out, "n": n, "drop": h - out, "next": tick}


## 지금부터 t1까지 지나는 06시 감소를 상태에 적용한다(쓰러져 다음 날 06시에 깨는 길).
static func advance(s: GameState, t0: int, t1: int) -> void:
	var tick := s.happy_tick if s.happy_tick > t0 else (next_tick(t0) if Bond.open(s) else -1)
	if tick < 0:
		return
	var r := over(tick, t1, s.happy)
	s.happy = float(r["h"])
	s.happy_tick = int(r["next"])


## 행동을 마친 뒤: 막 열렸거나 옛 저장이면 다음 06시부터 센다(소급 없음).
static func sync(s: GameState) -> void:
	if Bond.open(s) and s.happy_tick <= s.clock:
		s.happy_tick = next_tick(s.clock)


## 잠 보너스(숙소·집, 벤치 제외). 열리기 전이나 80 미만이면 0.
static func sleep_bonus(s: GameState, bench: bool) -> float:
	var b: Dictionary = Bond.data()["rules"]["sleep_bonus"]
	if bench or not Bond.open(s) or s.happy < float(b["at"]):
		return 0.0
	return float(b["hp"])
