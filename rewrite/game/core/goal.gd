class_name Goal
## 목표 한 줄(GAME_DESIGN 단순화 B1, 1~3편 테스트 위임 6): 첫 계약 전에는 '첫 방까지 n만 원'.
## n = max(0, 목표 - 현금) / 10,000(원 단위까지 소수, 끝 0 생략). 막대 = 현금 / 목표(0~1). 월세는 따로다.
## 첫 계약 뒤: 첫 정규직(막대 없음) → 첫 승진(직군 경력 현재/필요, 막대 = 경력·능력 충족률 중 낮은 값) → 다음 정산 준비(현금/청구액).


static func target() -> int:
	return int(Db.rules()["first_room"]["target"])


static func done(s: GameState) -> bool:
	return s.first_room >= 0


## 남은 만 원 글: 1,250,000 → "125", 1,175,000 → "117.5", 3 → "0.0003".
static func left_text(s: GameState) -> String:
	var left := maxi(0, target() - s.cash)
	var whole := left / 10000
	var rest := left % 10000
	if rest == 0:
		return Fmt.comma(whole)
	var frac := ("%04d" % rest).rstrip("0")
	return "%s.%s" % [Fmt.comma(whole), frac]


## 첫 계약 뒤 단계: "job"(첫 정규직·재입사) · "promote"(첫 승진) · "settle"(다음 정산). 계약 전은 "room".
static func stage(s: GameState) -> String:
	if not done(s):
		return "room"
	if promoted_once(s):
		return "settle"
	return "promote" if Career.employed(s) else "job"


## 한 번이라도 승진했나(퇴사해도 유지, 옛 저장은 직책과 직장 기록으로 복원).
static func promoted_once(s: GameState) -> bool:
	if Career.employed(s) and Career.rank(s) >= 1:
		return true
	for e: Dictionary in s.career_log:
		if int(e.get("rank", 0)) >= 1:
			return true
	return false


## 막대를 그리나(첫 정규직은 막대 없음).
static func has_bar(s: GameState) -> bool:
	var st := stage(s)
	return st != "job" and not (st == "settle" and int(Bank.next_due(s)["total"]) <= 0)


static func ratio(s: GameState) -> float:
	match stage(s):
		"promote":
			var k := Career.next_check(s)
			if k.is_empty():
				return 1.0
			var hr := float(k["h_have"]) / maxf(1.0, float(k["h_need"]))
			var ar := float(k["ab_have"]) / maxf(1.0, float(k["ab_need"]))
			return clampf(minf(hr, ar), 0.0, 1.0)
		"settle":
			var due := int(Bank.next_due(s)["total"])
			return 1.0 if due <= 0 else clampf(float(s.cash) / float(due), 0.0, 1.0)
		"job":
			return 0.0
	return clampf(float(s.cash) / float(target()), 0.0, 1.0)


static func text(s: GameState) -> String:
	var t: Dictionary = Db.file("main_ui")
	var g: Dictionary = t["goal_next"]
	match stage(s):
		"job":
			return str(g["rejoin" if not s.career_log.is_empty() else "job"])
		"promote":
			var k := Career.next_check(s)
			if k.is_empty() or bool(k["ok"]):
				return str(g["promote_ready"])
			return str(g["promote"]).replace("{현재}", str(int(k["h_have"]) / 60)).replace("{필요}", str(int(k["h_need"]) / 60))
		"settle":
			var due := int(Bank.next_due(s)["total"])
			if due <= 0:
				return str(g["settle_days"]).replace("{d}", str(int(ceil(float(s.next_settle - s.clock) / float(Life.DAY)))))
			if s.cash >= due:
				return str(g["settle_ready"])
			return str(g["settle"]).replace("{n}", Fmt.won(due - s.cash))
	if s.cash >= target():
		return str(t["goal_ready"])   # 보증금이 모였어도 계약 전까지는 완료가 아니다(균형 a0c3310)
	return str(t["goal_left"]).replace("{n}", left_text(s))


## 오른쪽 작은 글: 무료 숙소 남은 날, 벤치면 '벤치 생활', 계약 뒤 빈 글.
static func side(s: GameState) -> String:
	var t: Dictionary = Db.file("main_ui")
	if not s.contract.is_empty():
		return ""
	if s.home == "bench":
		return str(t["goal_bench"])
	return str(t["goal_days"]).replace("{d}", str(Life.lodging_days_left(s)))


## 첫 유료 집 계약 때 한 번: '내 열쇠의 주인'과 날짜를 기록한다.
static func on_contract(s: GameState, res: Dictionary) -> void:
	if done(s):
		return
	s.first_room = s.clock
	Life.record(s, "내 열쇠의 주인: %s 첫 방 마련." % Fmt.when(s.clock))
	(res["rewards"] as Array).append({"id": "contract", "text": "내 열쇠의 주인"})
