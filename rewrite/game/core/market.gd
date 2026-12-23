class_name Market
## 4편 투자: 모스증권 시세(GAME_DESIGN 2026-12-22 첫 절 '4 투자', DECISIONS 2026-12-22 4 시간·폭).
## 값은 그 인생의 게임 시간으로만 바뀐다. 1일 06시가 시작가(회차 0), 그 뒤 게임 06시·18시마다 한 회차.
## 한 회차의 변화 = 직전 미반올림 값 × (1 + 공통 ±c + 종목 ±s). 5의 배수일 18시에는 한 종목만 추가 × (1 ±e)와 뉴스.
## 사건 종목은 목록 순서로 돌아가며(네이놈→쿠빵→농담), 방향은 반반이다. 뉴스는 새 값과 동시에 공개된다.
## 메뉴·미접속·기기 시각은 값에 영향이 없다. 같은 인생 시드·회차·종목이면 언제 계산해도 같은 값이다.
## 모두 게임 속 가상 회사·가상 돈이다. 화면과 떨어진 계산만 한다. 수치는 data/stocks.json(시험값).
##   s.stocks = {종목 id: {"qty": 주, "cost": 남은 취득원가(원)}}   비면 보유 없음

static var _hist: Dictionary = {}    ## "시드:종목" -> PackedFloat64Array(회차별 미반올림 값). 인생(시드)마다 따로
static var _rolls: Dictionary = {}   ## "시드:회차" -> {"common": bool, 종목 id: bool}


static func cfg() -> Dictionary:
	return Db.file("stocks")["market"]


static func ui(key: String) -> String:
	return str(Db.file("stocks")["ui"][key])


static func stocks() -> Array:
	return Db.file("stocks")["list"]


static func stock(id: String) -> Dictionary:
	for st: Dictionary in stocks():
		if str(st["id"]) == id:
			return st
	return {}


# ---------- 회차(게임 시각) ----------

## 회차 0의 게임 시각(분): 1일 06시.
static func start_clock() -> int:
	return int(cfg()["first_hour"]) * 60


static func step_min() -> int:
	return int(cfg()["every_hours"]) * 60


## 게임 시각 clock까지 지난 회차 번호(경계 정각이면 그 회차).
static func tick_at(clock: int) -> int:
	return maxi(0, int(floor(float(clock - start_clock()) / step_min())))


static func tick(s: GameState) -> int:
	return tick_at(s.clock)


## 회차 k가 시작된 게임 시각(분).
static func tick_clock(k: int) -> int:
	return start_clock() + k * step_min()


## 회차 k의 날짜(1부터)와 시(0~23).
static func tick_day(k: int) -> int:
	return tick_clock(k) / 1440 + 1


static func tick_hour(k: int) -> int:
	return posmod(tick_clock(k), 1440) / 60


## '게임 12일 18시 기준 · 다음 13일 06시'
static func basis_text(s: GameState) -> String:
	var k := tick(s)
	return ui("basis").replace("{날}", str(tick_day(k))).replace("{시}", "%02d" % tick_hour(k)) \
		.replace("{다음날}", str(tick_day(k + 1))).replace("{다음시}", "%02d" % tick_hour(k + 1))


## 회차 k가 사건 회차인가(5의 배수일 18시).
static func is_event_tick(k: int) -> bool:
	var every := int(cfg()["event_every_days"])
	return k > 0 and tick_hour(k) == int(cfg()["event_hour"]) and tick_day(k) % every == 0


## 사건 회차 k의 사건 {"n", "id", "up", "idx"}. 사건이 아니면 빈 사전.
static func event_at(seed: int, k: int) -> Dictionary:
	if not is_event_tick(k):
		return {}
	var n := tick_day(k) / int(cfg()["event_every_days"]) - 1
	var st: Dictionary = stocks()[n % stocks().size()]
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s:%d:event:%d" % [str(cfg()["seed_salt"]), seed, n])
	var up := (r.randi() & 1) == 1
	var list: Array = st["news_up" if up else "news_down"]
	return {"n": n, "id": str(st["id"]), "up": up, "idx": int(r.randi() % maxi(1, list.size()))}


# ---------- 값 ----------

static func _roll(seed: int, k: int) -> Dictionary:
	var key := "%d:%d" % [seed, k]
	if _rolls.has(key):
		return _rolls[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s:%d:tick:%d" % [str(cfg()["seed_salt"]), seed, k])
	var d := {"common": (r.randi() & 1) == 1}
	for st: Dictionary in stocks():   # 종목마다 독립(목록 순서로 뽑아 재현)
		d[str(st["id"])] = (r.randi() & 1) == 1
	_rolls[key] = d
	return d


static func price_f_seed(seed: int, id: String, k: int) -> float:
	k = maxi(0, k)
	var key := "%d:%s" % [seed, id]
	var h: PackedFloat64Array = _hist.get(key, PackedFloat64Array())
	if h.size() <= k:
		var c := cfg()
		var cs := float(c["common_step"])
		var ss := float(c["stock_step"])
		var es := float(c["event_size"])
		var lo := float(c["min_price"])
		if h.is_empty():
			h.append(float(stock(id)["base"]))
		var p := h[h.size() - 1]
		while h.size() <= k:
			var t := h.size()
			var d := _roll(seed, t)
			p *= 1.0 + (cs if bool(d["common"]) else -cs) + (ss if bool(d[id]) else -ss)
			var e := event_at(seed, t)
			if not e.is_empty() and str(e["id"]) == id:
				p *= 1.0 + (es if bool(e["up"]) else -es)
			p = maxf(lo, p)
			h.append(p)
		_hist[key] = h
	return h[k]


static func price_f(s: GameState, id: String, k: int = -1) -> float:
	return price_f_seed(s.seed, id, tick(s) if k < 0 else k)


## 원 단위 값(표시·체결·평가에 같이 쓴다). 체결 금액은 늘 이 값 × 수량이라 나눠 사고팔아도 반올림 차익이 없다.
static func price(s: GameState, id: String, k: int = -1) -> int:
	return maxi(int(cfg()["min_price"]), int(round(price_f(s, id, k))))


## k 때까지 공개된 이 종목의 가장 최근 뉴스 {"tick", "up", "text", "move"}. move는 그 회차의 등락률. 없으면 빈 사전.
static func news(s: GameState, id: String, k: int = -1) -> Dictionary:
	if k < 0:
		k = tick(s)
	var t := k
	while t > 0:
		if is_event_tick(t):
			var e := event_at(s.seed, t)
			if str(e["id"]) == id:
				var list: Array = stock(id)["news_up" if bool(e["up"]) else "news_down"]
				return {"tick": t, "up": bool(e["up"]), "text": str(list[int(e["idx"])]), "move": step_rate(s, id, t)}
		t -= 1
	return {}


## 그 회차 하나의 등락률(직전 회차 대비, 표시 값 기준).
static func step_rate(s: GameState, id: String, k: int) -> float:
	if k <= 0:
		return 0.0
	var p0 := price(s, id, k - 1)
	return 0.0 if p0 <= 0 else float(price(s, id, k) - p0) / p0


## 전일 같은 시각 대비 등락률(첫날은 시작가 대비). 0.012 = +1.2%.
static func change(s: GameState, id: String, k: int = -1) -> float:
	if k < 0:
		k = tick(s)
	var back := int(cfg()["change_ticks"])
	var p0 := price(s, id, maxi(0, k - back))
	return 0.0 if p0 <= 0 else float(price(s, id, k) - p0) / p0


## 등락 이름: '전일 대비' 또는 첫날 '시작가 대비'.
static func change_label(s: GameState) -> String:
	return ui("vs_start") if tick(s) < int(cfg()["change_ticks"]) else ui("vs_day")


## 바로 앞 회차와의 차이(원).
static func step(s: GameState, id: String, k: int = -1) -> int:
	if k < 0:
		k = tick(s)
	return 0 if k <= 0 else price(s, id, k) - price(s, id, k - 1)


## 최근 n회(그래프)의 값. 맨 끝이 지금.
static func history(s: GameState, id: String, n: int = -1, k: int = -1) -> PackedInt64Array:
	if k < 0:
		k = tick(s)
	if n < 0:
		n = int(cfg()["chart_ticks"])
	var out := PackedInt64Array()
	for i in range(maxi(0, k - n + 1), k + 1):
		out.append(price(s, id, i))
	return out


## "+1.2%" / "-0.4%" / "0.0%"
static func pct_text(r: float) -> String:
	var v := snappedf(r * 100.0, 0.01 if absf(r) < 0.01 else 0.1)
	var f := "%.2f%%" if absf(r) < 0.01 and v != 0.0 else "%.1f%%"
	return ("+" if v > 0.0 else "") + (f % v)


## "▲" / "▼" / "·"
static func arrow(d: float) -> String:
	return "▲" if d > 0.0 else ("▼" if d < 0.0 else "·")


# ---------- 보유 ----------

static func held(s: GameState, id: String) -> int:
	return int((s.stocks.get(id, {}) as Dictionary).get("qty", 0))


static func cost(s: GameState, id: String) -> int:
	return int((s.stocks.get(id, {}) as Dictionary).get("cost", 0))


## 지금 값으로 본 보유 평가액(원). 순자산에 들어간다.
static func value(s: GameState, k: int = -1) -> int:
	var v := 0
	for id: String in s.stocks:
		v += held(s, id) * price(s, id, k)
	return v


## 평가손익(원) = 수량 × 지금 값 - 남은 취득원가. 팔기 전엔 현금이 아니다.
static func pl(s: GameState, id: String, k: int = -1) -> int:
	return held(s, id) * price(s, id, k) - cost(s, id)


static func total_cost(s: GameState) -> int:
	var c := 0
	for id: String in s.stocks:
		c += cost(s, id)
	return c


## 시험·도구가 데이터를 바꾼 뒤 부른다.
static func clear_cache() -> void:
	_hist.clear()
	_rolls.clear()
