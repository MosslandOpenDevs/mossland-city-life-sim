class_name Ending
## 7편 한 인생(GAME_DESIGN 2026-12-22 '7 한 인생'·'7편 구현 보충' [시험값], 수치·문구 data/ending.json).
## 새 규칙 하나: 마지막 정산 뒤 기록만 다음 인생에 남는다.
##   끝 시각 = 첫날 06시 + 2,592,000분(1,801일 06시). 정각에 끝나는 행동은 하고, 넘는 행동은 시작 전에 막는다(PreviewBase.finish).
##   은퇴는 지금 시각에서 끝낸다(조건 없음). 자연사·은퇴 모두 완료 행동 → 시세·가게 → 도래한 정산 → 최종 순자산·성적표·사진 순.
##   종료 묶음(s.ended)은 한 번만 만들고 그 뒤 상태는 읽기 전용이다. 앨범 파일에 옮기는 일은 Game(저장)이 한다.
##   행복은 각 변화 직전 값 × 유지한 게임 분의 합 / 측정 분(s.hm). 옛 저장은 처음 불러온 때부터 잰다.
## 화면과 떨어진 계산만 한다. 모두 게임 속 가상 돈이다.

const DAY := 1440


static func data() -> Dictionary:
	return Db.file("ending")


static func ui(key: String) -> String:
	return str(data()["ui"].get(key, ""))


# ---------- 끝 시각 ----------

static func start_min() -> int:
	return int(Db.rules()["start"]["clock_min"])


## 자연사 시각(분): 20세 시작부터 80세까지(30일에 한 살).
static func end_at(_s: GameState = null) -> int:
	var a: Dictionary = Db.rules()["age"]
	return start_min() + (int(a["end"]) - int(a["start"])) * int(a["days_per_year"]) * DAY


## t(분) 때의 나이: 20 + 시작 뒤 지난 30일 묶음 수(완료분). 자정에는 바뀌지 않는다.
static func age_at(t: int) -> int:
	var a: Dictionary = Db.rules()["age"]
	return int(a["start"]) + maxi(0, t - start_min()) / (int(a["days_per_year"]) * DAY)


static func left(s: GameState) -> int:
	return maxi(0, end_at(s) - s.clock)


## 남은 시간 글: 이틀 이상이면 'N일 H시간', 그 안이면 'H시간 M분'(마지막 24시간은 '1일'로 뭉개지 않는다, 7편 테스트 중8).
static func left_text(mins: int) -> String:
	if mins >= DAY * 2:
		var d := mins / DAY
		var h := (mins % DAY) / 60
		return "%d일" % d if h == 0 else "%d일 %d시간" % [d, h]
	return Fmt.dur(mins)


static func over(s: GameState) -> bool:
	return not s.ended.is_empty()


## 자연사 시각에 닿았고 아직 끝내지 않았나.
static func due(s: GameState) -> bool:
	return s.ended.is_empty() and s.clock >= end_at(s)


## 마지막 24시간 안인가([마지막 날까지 보내기]를 둔다).
static func last_day(s: GameState) -> bool:
	return s.ended.is_empty() and left(s) > 0 and left(s) <= int(data()["limit"]["pass_window_min"])


## 내 정보 한 줄: '{나이}세 · 마지막 날 1,801일 차 06:00 · {남은 시간}'.
static func me_line(s: GameState) -> String:
	return ui("me_age").replace("{나이}", str(Life.age(s))).replace("{때}", Fmt.when(end_at(s))).replace("{남은}", left_text(left(s)))


## 내 정보 '마지막 날' 줄(나이는 이름 밑에 이미 있다, 7편 테스트 하12).
static func end_line(s: GameState) -> String:
	return ui("me_end").replace("{때}", Fmt.when(end_at(s))).replace("{남은}", left_text(left(s)))


# ---------- 예고(Life.pass_boundaries가 시각 차례로 부른다) ----------

## 아직 남기지 않은 가장 이른 예고 {t, id, text}. 없으면 빈 사전.
static func next_notice(s: GameState) -> Dictionary:
	if not s.ended.is_empty():
		return {}
	var best: Dictionary = {}
	for n: Dictionary in data()["limit"]["notices"]:
		if s.life_notes.has(str(n["id"])):
			continue
		var t := end_at(s) - int(n["before_min"])
		if best.is_empty() or t < int(best["t"]):
			best = {"t": t, "id": str(n["id"]), "text": str(n["text"])}
	return best


static func notice(s: GameState, n: Dictionary) -> void:
	s.life_notes = s.life_notes + [str(n["id"])]
	var keep := s.clock
	s.clock = int(n["t"])
	Life.record(s, str(n["text"]))
	s.clock = keep


# ---------- 쓰러짐(Life.collapse가 부른다) ----------

## 끝 시각 뒤에 깨는 쓰러짐: 끝 시각까지 포만·경계·06시 감소만 지나고 행복 −10, 체력은 0 그대로(정각에 쓰러지면 즉시 효과만).
static func collapse_cut(s: GameState, res: Dictionary, t0: int) -> void:
	var c: Dictionary = Db.rules()["collapse"]
	var stop := maxi(t0, Ending.end_at(s))
	var decay := float(Db.rule("full_decay_per_hour")) * Traits.mult(s, "full_decay_mult") * (stop - t0) / 60.0
	s.full = maxf(0.0, s.full - decay)
	s.clock = stop
	Life.pass_boundaries(s, t0, stop)
	Happy.advance(s, t0, stop)
	s.happy = clampf(s.happy + float(c.get("happy", 0.0)), 0.0, s.happy_max)
	var txt := Ending.ui("collapse_end")
	Life.record(s, txt)
	res["collapse"] = {"from": t0, "wake": stop, "text": txt, "end": true}
	(res["lines"] as Array).append(txt)


# ---------- 행복 시간 평균 ----------

## 새 인생: ID와 측정 시작점.
static func init(s: GameState) -> void:
	s.life_id = new_id(s)
	s.hm = {"from": s.clock, "t": s.clock, "v": s.happy, "sum": 0.0, "start": s.happy, "old": false}


static func new_id(s: GameState) -> String:
	return "%s-%d-%d" % [s.char_id, s.seed, s.clock]   # 인생 시드로 정해 같은 상태면 같은 ID(결정적)


## 7편 전 저장을 처음 불러올 때 한 번: ID·행복 측정 시작점(지금부터)과 증빙 있는 사진만.
static func adopt_old(s: GameState) -> void:
	s.life_id = new_id(s)
	s.hm = {"from": s.clock, "t": s.clock, "v": s.happy, "sum": 0.0, "start": s.happy, "old": true}
	Album.restore_old(s)


## 지난 측정 시각부터 지금까지 직전 값으로 쌓고, 지금 값을 다음 구간의 값으로 둔다(행동마다 Actions._finish가 부른다).
static func track(s: GameState) -> void:
	if s.hm.is_empty():
		s.hm = {"from": s.clock, "t": s.clock, "v": s.happy, "sum": 0.0, "start": s.happy, "old": false}
		return
	var h := s.hm.duplicate()
	var dt := maxi(0, s.clock - int(h["t"]))
	h["sum"] = float(h["sum"]) + float(h["v"]) * dt
	h["t"] = maxi(s.clock, int(h["t"]))
	h["v"] = s.happy
	s.hm = h


## 시간 평균 행복. 측정 0분이면 측정 시작값.
static func happy_avg(s: GameState) -> float:
	if s.hm.is_empty():
		return s.happy
	var span := int(s.hm["t"]) - int(s.hm["from"])
	return float(s.hm["start"]) if span <= 0 else float(s.hm["sum"]) / span


# ---------- 최종 순자산 ----------

## 돈 탭 순자산에서 아직 빠지지 않은 발생 비용만 한 번 뺀다. 지금 규칙에선 주거비·이자는 집 정리 값에, 차 유지비는 처분가에 이미 들어 있다.
## {"net_worth", "accrued", "extra", "final", 몫…}
static func worth(s: GameState) -> Dictionary:
	var parts := Life.worth_parts(s)
	var rent := Life.rent_due(s, s.last_settle, s.clock)
	var interest := int(round(Bank.interest_at(s, s.clock)))
	var upkeep := int(round(Bank.upkeep_at(s, s.clock)))
	var in_car := 0
	if Bank.has_car(s):
		in_car = mini(upkeep, int(Bank.car_data(str(s.car["id"])).get("buyback", 0)))
	var extra := upkeep - in_car   # 처분가가 0에 걸려 다 못 뺀 유지비만
	var out := parts.duplicate()
	out["accrued"] = rent + interest + upkeep
	out["extra"] = extra
	out["final"] = int(parts["net_worth"]) - extra
	return out


# ---------- 성적표 ----------

## 자산 점수: 0 이하·1억·5억·15억·50억에서 0·25·50·75·100, 사이는 비례.
static func asset_score(w: int) -> float:
	var pts: Array = data()["score"]["asset_points"]
	if w <= int(pts[0][0]):
		return 0.0
	for i in range(1, pts.size()):
		var a: Array = pts[i - 1]
		var b: Array = pts[i]
		if w <= int(b[0]):
			return float(a[1]) + (float(b[1]) - float(a[1])) * float(w - int(a[0])) / float(int(b[0]) - int(a[0]))
	return float(pts.back()[1])


## 명예: 첫 정규직 근무 완료·첫 개업 25, 첫 승진 50, 그 뒤 별도 최고 직책 75, 대표 사건 100(이번 판 없음) 중 최고 하나.
static func honor(s: GameState) -> Dictionary:
	var h: Dictionary = data()["score"]["honor"]
	var promotes := s.career_log.filter(func(e: Dictionary) -> bool: return str(e.get("kind", "")) == "promote")
	var top := Career.top_rank()
	var reached_top := promotes.size() >= 2 and promotes.any(func(e: Dictionary) -> bool: return int(e.get("rank", 0)) >= top)
	if reached_top or (Career.employed(s) and Career.rank(s) >= top and top >= 2):
		return {"score": int(h["top"]), "why": "최고 직책 · " + _title_of(s, top)}
	if not promotes.is_empty() or Career.rank(s) >= 1:
		return {"score": int(h["promote"]), "why": "첫 승진"}
	var reg := s.scenes_seen.has("first_reg_pay") or int(s.employment.get("shifts", 0)) > 0
	var shop := Shop.has(s) or not s.shop_past.is_empty()
	if reg or shop:
		return {"score": int(h["first"]), "why": "첫 정규직 근무" if reg else "첫 개업"}
	return {"score": 0, "why": "아직 없음"}


static func _title_of(s: GameState, rank_: int) -> String:
	for i in range(s.career_log.size() - 1, -1, -1):
		var e: Dictionary = s.career_log[i]
		if str(e.get("kind", "")) == "promote" and int(e.get("rank", 0)) >= rank_:
			return Career.title(Career.find(str(e.get("career", ""))), int(e["rank"]))
	return Career.current_title(s)


## 업적: 앞 세 장 달성 수 × 100 ÷ 3(마지막 사진 제외, codex 3e57fcf [시험값]).
static func achieve_score(shots: int) -> float:
	var total := 0
	for d: Dictionary in Album.defs():
		if bool(d.get("scored", false)):
			total += 1
	return 0.0 if total == 0 else float(shots) * float(data()["score"]["achieve_full"]) / total


static func grade(avg: float) -> String:
	for g: Array in data()["score"]["grades"]:
		if avg >= float(g[0]):
			return str(g[1])
	return "C"


## 다섯 분야 원점수·근거·평균·등급. 등급은 반올림 전 평균으로 정한다.
static func scores(s: GameState, final_worth: int) -> Dictionary:
	var hn := honor(s)
	var friends := 0
	var promises := 0
	for pid: String in s.bonds:
		if Bond.is_friend(s, pid):
			friends += 1
		if Bond.has_promise(s, pid):
			promises += 1
	var shots := Album.scored_count(s)
	var f := {
		"asset": asset_score(final_worth),
		"happy": happy_avg(s),
		"honor": float(hn["score"]),
		"network": float(Bond.network(s)),
		"achieve": achieve_score(shots),
	}
	var why := {
		"asset": "최종 순자산 " + Fmt.won(final_worth),
		"happy": "%s부터 %s 동안의 평균" % [Fmt.when(int(s.hm.get("from", s.clock))), left_text(int(s.hm.get("t", s.clock)) - int(s.hm.get("from", s.clock)))],
		"honor": str(hn["why"]),
		"network": "친구 %d명 · 함께한 약속 %d번" % [friends, promises],
		"achieve": "공개 업적(사진) %d개" % shots,
	}
	var sum := 0.0
	for k: String in f:
		sum += float(f[k])
	var avg := sum / f.size()
	return {"fields": f, "why": why, "avg": avg, "grade": grade(avg)}


# ---------- 끝내기 ----------

## 은퇴(retire) 또는 자연사(natural). 이미 끝났으면 아무것도 안 한다. 같은 결과를 s.ended에 한 번 묶는다.
static func finish(s: GameState, reason: String, res: Dictionary) -> void:
	if not s.ended.is_empty():
		return
	track(s)
	Album.take_last(s, reason)
	var w := worth(s)
	var sc := scores(s, int(w["final"]))
	var name_line := ui("end_retire" if reason == "retire" else "end_natural").replace("{이름}", s.name).replace("{나이}", str(Life.age(s)))
	var e := {"life_id": s.life_id, "reason": reason, "t": s.clock, "name": s.name, "char_id": s.char_id, "age": Life.age(s),
		"line": name_line, "worth": w, "scores": sc["fields"], "why": sc["why"], "avg": sc["avg"], "grade": sc["grade"],
		"photos": s.photos.duplicate(true), "shop_past": s.shop_past.duplicate(true), "place": s.location,
		"happy_from": int(s.hm.get("from", s.clock)), "old": bool(s.hm.get("old", false))}
	if Shop.has(s):   # 마지막까지 가진 가게는 '운영 중'과 종료 시점 통장·처분 예상가
		e["shop_now"] = {"name": str(Shop.mine(s)["name"]), "opened": int(s.shop.get("opened", s.clock)), "balance": Shop.balance(s), "salvage": Shop.salvage(s),
			"net": Shop.total_net(s)}
	if not s.pending_settlement.is_empty():   # 끝나는 순간의 정산은 결과 화면에 합친다
		e["last_settle"] = s.pending_settlement.duplicate(true)
		s.pending_settlement = {}
	s.ended = e
	Helper.note(s, "H32")
	Life.record(s, name_line)
	res["ended"] = true
	res["band"] = name_line
