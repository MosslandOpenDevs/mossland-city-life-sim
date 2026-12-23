class_name GameState
extends RefCounted
## 한 인생의 상태. 계산은 하지 않고 값과 저장 변환만 가진다.

var char_id: String = ""
var name: String = ""
var clock: int = 0             ## 1일 차 00:00부터 센 분
var hp: float = 100.0
var hp_max: float = 100.0
var full: float = 50.0
var full_max: float = 100.0
var happy: float = 70.0
var happy_max: float = 100.0
var cash: int = 0              ## 원
var unpaid: int = 0            ## 못 낸 주거비
var abilities: Dictionary = {}
var careers: Dictionary = {}   ## 직군 -> 근무 분
var job_counts: Dictionary = {}
var location: String = "lodging"
var home: String = "lodging"   ## lodging, bench, house:<id>
var lodging_until: int = 0
var contract: Dictionary = {}  ## {house, type, start, deposit, rent_period, paid}
var goal_house: String = ""
var last_settle: int = 0
var next_settle: int = 0
var ledger: Array = []         ## {t, kind, amount, text}
var records: Array = []        ## {t, text}
var news_seen: int = 0
var last_result: Dictionary = {}
var pending_settlement: Dictionary = {}
var visited: Array = []        ## 가 본 지구
var last_job: String = ""
var worked_since_rest: bool = false
var met: Array = []
var shifts_total: int = 0
var last_wake: int = -1000000  ## 잠에서 깬 마지막 분(잠 간격 14시간용, 음수면 아직 안 잠). 쉬기는 바꾸지 않는다

# 1편 첫 달(2026-12-21): 일터 기억·이번 달 목표. 시험용 복사본(trial_copy)이 얕게 복사해도 안전하게 납작한 값으로 둔다(안쪽 사전은 통째로 갈아 끼운다).
var place_counts: Dictionary = {}   ## 일터(place) -> 완료한 근무 횟수(그 장소의 공고 합산)
var regulars: Dictionary = {}       ## 단골이 된 일터 -> 단골 등록 시각(분)
var month_first: Dictionary = {}    ## 첫 급여 {place, t}. 비면 아직 첫 급여 전
var month_log: Array = []           ## 단골 수당 지급 기록 [{t, place, amount}]
var memory_seen: Array = []         ## 읽은 단계 대사 "place:횟수"
var scenes_seen: Array = []         ## 나온 보상 장면 id(first_job, first_pay, revisit, regular). 옛 저장의 s1~s7은 무시된다

# 2편 첫 직장(2026-12-21): 정규직. 옛 저장에는 없는 항목이라 기본값(무직·기록 없음)으로 열린다.
var employment: Dictionary = {}     ## 재직 중이면 {career, rank, since, shifts}. 비면 무직
var career_log: Array = []          ## 직장 기록 [{t, kind: hire|promote|switch|quit, career, rank, text}]
var tips_seen: Array = []           ## 처음 열 때 한 번 보인 안내 id

# 2026-12-21 단순화: 첫 방 기록·인생 시드(근무 사건)·[?] 해설자. 옛 저장에 없으면 기본값으로 열린다.
var first_room: int = -1            ## 첫 유료 집 계약 시각(분). -1이면 아직
var seed: int = 0                   ## 인생 시드(근무 사건 추첨). 옛 저장은 불러올 때 이름으로 정한다
var helper_seen: Array = []         ## 한 번이라도 생긴 해설 사건 id(H1 등)
var helper_new: Array = []          ## 아직 안 읽은 해설 사건 id(생긴 순서)
var helper_read: Array = []         ## 지금 이어지는 위험 중 이미 읽은 id(위험이 풀리면 지운다)
var helper_last: String = ""        ## 마지막으로 읽은 해설 id
var loan: Dictionary = {}           ## 3편 대출 {house, principal, accrued, since}. 비면 없음(Bank)
var car: Dictionary = {}            ## 3편 차 {id, accrued, since, bought}. 비면 없음(Bank)
var stocks: Dictionary = {}         ## 4편 주식 {종목 id: {qty, cost}}. 비면 보유 없음(Market)
var market_v: int = 1             ## 4편 시세 기준판(1 = 게임 시간판). 옛 저장에 없으면 불러올 때 한 번 알린다
var shop: Dictionary = {}           ## 5편 가게 {id, opened, start, done, balance, fee, off}. 비면 없음(Shop)
var shop_log: Array = []            ## 5편 가게 장부 줄(개업·마감·휴업·이체·폐업). 가게를 접어도 남는다
var shop_past: Array = []           ## 5편 지난 가게(개업 건별 요약, 폐업 순). 7편 앨범이 같은 기록을 읽는다(Shop.keep_past)
var bonds: Dictionary = {}          ## 6편 인연 {사람 id: {friend, promise, promise_course, times, last, last_course}}(Bond)
var bond_log: Array = []            ## 6편 휴일 기록 [{t, course, with, cost, minutes, happy}]
var happy_tick: int = 0             ## 6편 아직 적용하지 않은 다음 06시 행복 감소(분). 0이면 아직 정하지 않음(Happy)
var course_done: Dictionary = {}    ## 6편 이번 인생 코스별 완료 횟수(혼자·동행 공통, 해변 재방문 요금). 옛 저장은 휴일 기록으로 센다
var last_done: Dictionary = {}      ## 변화 없는 쉬기를 뺀 마지막 결과(사람 탭 '마지막으로 한 일')
var life_id: String = ""            ## 7편 인생 ID(종료 저장 한 번·앨범 중복 막기). 옛 저장은 처음 불러올 때 한 번 정한다
var hm: Dictionary = {}             ## 7편 행복 시간 평균 {from, t, v, sum, start, old}(Ending.track). 옛 저장은 불러온 때부터 잰다
var photos: Array = []              ## 7편 앨범 사진 [{id, t, place, place_name, who, age, caption}] 장면마다 최초 한 번(Album)
var life_notes: Array = []          ## 7편 이미 남긴 끝 예고 id(d30·d1)
var ended: Dictionary = {}          ## 7편 종료 묶음(사유·시각·이름·나이·순자산·다섯 점수·등급·사진·지난 가게). 비면 진행 중. 있으면 읽기 전용
var no_work_until: int = 0          ## 쓰러진 뒤 이 시각(분) 전에는 근무를 시작하지 못한다(균형 a0c3310)

const KEYS := ["char_id", "name", "clock", "hp", "hp_max", "full", "full_max", "happy", "happy_max",
	"cash", "unpaid", "abilities", "careers", "job_counts", "location", "home", "lodging_until", "contract",
	"goal_house", "last_settle", "next_settle", "ledger", "records", "news_seen", "last_result",
	"pending_settlement", "visited", "last_job", "worked_since_rest", "met", "shifts_total", "last_wake",
	"place_counts", "regulars", "month_first", "month_log", "memory_seen", "scenes_seen", "employment", "career_log", "tips_seen",
	"first_room", "seed", "helper_seen", "helper_new", "helper_read", "helper_last", "no_work_until", "loan", "car", "stocks", "market_v", "shop", "shop_log", "shop_past", "bonds", "bond_log", "happy_tick", "course_done", "last_done",
	"life_id", "hm", "photos", "life_notes", "ended"]
const INT_KEYS := ["clock", "cash", "unpaid", "lodging_until", "last_settle", "next_settle", "news_seen", "shifts_total", "last_wake", "first_room", "seed", "no_work_until", "market_v", "happy_tick"]


func to_dict() -> Dictionary:
	var d := {"version": 1}
	for k: String in KEYS:
		var v: Variant = get(k)
		if v is Dictionary or v is Array:
			v = v.duplicate(true)
		d[k] = v
	return d


static func from_dict(d: Dictionary) -> GameState:
	var s := GameState.new()
	for k: String in KEYS:
		if not d.has(k):
			continue
		var v: Variant = d[k]
		if k in INT_KEYS:
			v = int(v)
		elif typeof(get_default(s, k)) == TYPE_FLOAT:
			v = float(v)
		elif v is Dictionary or v is Array:
			v = v.duplicate(true)
		s.set(k, v)
	# JSON으로 오가며 숫자가 실수가 된 안쪽 값을 고친다.
	for e: Dictionary in s.ledger:
		e["t"] = int(e["t"])
		e["amount"] = int(e["amount"])
	for r: Dictionary in s.records:
		r["t"] = int(r["t"])
	for k: String in ["start", "deposit", "paid_until", "price"]:
		if s.contract.has(k):
			s.contract[k] = int(s.contract[k])
	for k: String in ["principal", "since"]:
		if s.loan.has(k):
			s.loan[k] = int(s.loan[k])
	for k: String in ["since", "bought"]:
		if s.car.has(k):
			s.car[k] = int(s.car[k])
	for id: String in s.stocks:
		var h: Dictionary = s.stocks[id]
		s.stocks[id] = {"qty": int(h.get("qty", 0)), "cost": int(h.get("cost", 0))}
	for k: String in ["opened", "start", "done", "balance", "fee", "salvage", "net", "days", "offs"]:
		if s.shop.has(k):
			s.shop[k] = int(s.shop[k])
	for e: Dictionary in s.shop_past:
		for k: String in ["opened", "closed", "days", "offs", "net", "fee", "salvage", "returned", "result"]:
			if e.has(k):
				e[k] = int(e[k])
	for e: Dictionary in s.shop_log:
		for k: String in ["t", "n", "day", "sales", "cost", "net", "short", "amount", "balance", "fee", "salvage"]:
			if e.has(k):
				e[k] = int(e[k])
	for pid: String in s.bonds:
		var be: Dictionary = s.bonds[pid]
		for k: String in ["friend", "promise", "times", "last"]:
			if be.has(k):
				be[k] = int(be[k])
	for e: Dictionary in s.bond_log:
		for k: String in ["t", "cost", "minutes", "happy"]:
			if e.has(k):
				e[k] = int(e[k])
	for k: String in ["career", "rank", "since", "shifts"]:
		if k != "career" and s.employment.has(k):
			s.employment[k] = int(s.employment[k])
	for e: Dictionary in s.career_log:
		e["t"] = int(e["t"])
		e["rank"] = int(e.get("rank", 0))
	FirstMonth.fix_loaded(s, d)
	if not d.has("seed"):
		s.seed = absi(hash(s.char_id + s.name))   # 옛 저장: 이름으로 고정(다시 불러와도 같은 사건)
	if s.last_wake < 0:   # 옛 저장에 기상 기록이 없으면 인생 시작 시각(1일 06시)을 쓴다(DECISIONS 1~3편 테스트 7)
		s.last_wake = int(Db.rules()["start"]["clock_min"])
	if not d.has("market_v"):   # 4편 시세 전환(GAME_DESIGN 4 투자): 수량·취득원가는 보존, 평가액이 달라질 수 있음을 알린다
		s.market_v = 1
		if not s.stocks.is_empty():
			s.records.append({"t": s.clock, "text": str(Db.file("stocks")["ui"]["convert"])})
	if not d.has("first_room") and not s.contract.is_empty():
		s.first_room = int(s.contract.get("start", s.clock))
	for e: Dictionary in s.photos:
		for k: String in ["t", "age"]:
			if e.has(k):
				e[k] = int(e[k])
	if not d.has("life_id"):   # 7편 전 저장: 인생 ID와 행복 측정 시작점을 지금 한 번 정하고, 증빙이 있는 사진만 되살린다
		Ending.adopt_old(s)
	return s


static func get_default(s: GameState, k: String) -> Variant:
	return s.get(k)


func clone() -> GameState:
	return GameState.from_dict(to_dict())


## 미리 해 보기용 가벼운 복사본. 목록·사전은 얕게만 복사한다(실행이 바꾸는 것은 새 항목을 더하거나 값을 갈아 끼우는 것뿐이라 충분하다).
func trial_copy() -> GameState:
	var s := GameState.new()
	for k: String in KEYS:
		var v: Variant = get(k)
		if v is Dictionary or v is Array:
			v = v.duplicate()
		s.set(k, v)
	return s
