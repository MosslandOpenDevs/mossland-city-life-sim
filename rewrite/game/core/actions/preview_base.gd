class_name PreviewBase
## 미리보기 공통 틀. 상태를 바꾸지 않고 "이렇게 하면 이렇게 된다"만 계산한다.
## 못 하는 이유는 block()으로만 넣는다. 긴 글(reasons)은 확인창·글자 판 설명용, 짧은 글(short, 10자 이내)은 흐린 칸 안에 쓰며
## 이유가 여럿이면 순서(PRIO) 앞선 하나만 short에 남는다(2026-12-21 SCREEN_PLAN 04). 칸·확인창·글자 판이 같은 미리보기를 읽는다.

## 이유 우선순위(작을수록 먼저 보인다): 장소·계약 → 능력 → 시간 → 돈 → 체력 → 포만.
const PLACE := 0
const ABILITY := 1
const TIME := 2
const MONEY := 4
const HP := 5
const FULL := 6
const SHORT_MAX := 10


## 이동(travel) → 대기(wait) → 행동(busy) 순서의 시간과 포만감 감소를 채운 미리보기. 이동은 무료·체력 소모 0(2026-12-21 단순화 A2).
static func make(s: GameState, title: String, dest: String, travel: int, wait: int, busy: int) -> Dictionary:
	var total := travel + wait + busy
	var decay := float(Db.rule("full_decay_per_hour")) * Traits.mult(s, "full_decay_mult") * total / 60.0
	var hd := Happy.over(Happy.first_tick(s), s.clock + total, s.happy)   # 6편: 지나는 06시마다 행복 자연 감소를 먼저(완료 효과는 그 뒤에 더한다)
	return {
		"ok": true, "reasons": [], "title": title, "dest": dest,
		"start": s.clock, "travel": travel, "wait": wait, "busy": busy, "end": s.clock + total,
		"cost": 0, "income": 0,
		"hp0": s.hp, "hp_raw": s.hp,
		"full0": s.full, "full_raw": s.full - decay,
		"happy0": s.happy, "happy_raw": float(hd["h"]), "happy_drop": float(hd["drop"]), "happy_next": int(hd["next"]), "happy_ticks": int(hd["n"]),
		"grow": {}, "career": {}, "lines": [], "notes": [], "button": title,
		"blocks": [], "short": "",
	}


## 못 하는 이유 하나를 넣는다. short는 칸 안에 쓰는 10자 이내 글.
static func block(p: Dictionary, prio: int, short: String, long: String) -> void:
	p["ok"] = false
	(p["reasons"] as Array).append(long)
	(p["blocks"] as Array).append({"prio": prio, "short": short})
	var best: Dictionary = {}
	for b: Dictionary in p["blocks"]:
		if best.is_empty() or int(b["prio"]) < int(best["prio"]):
			best = b
	p["short"] = str(best["short"])


## 칸에 쓰는 이유 줄: 끝 시각을 넘는 칸은 '! 마지막 날 넘음'을 앞에, 다른 이유가 함께 걸렸으면 가장 앞선 하나를 뒤에(7편 테스트 중6, codex 3e57fcf).
static func why_line(p: Dictionary) -> String:
	var sh := str(p.get("short", ""))
	if not bool(p.get("over_end", false)):
		return sh
	var over := Ending.ui("over_short")
	var out := Ending.ui("over_mark") + over
	var other := _best_other(p, over)
	return out if other == "" else out + " · " + other


static func _best_other(p: Dictionary, skip: String) -> String:
	var best: Dictionary = {}
	for b: Dictionary in p["blocks"]:
		if str(b["short"]) != skip and (best.is_empty() or int(b["prio"]) < int(best["prio"])):
			best = b
	return str(best.get("short", ""))


## 막힌 미리보기 사전(열린 근무 없음 같은 이른 반환용).
static func blocked(title: String, prio: int, short: String, long: String) -> Dictionary:
	var p := {"ok": true, "reasons": [], "title": title, "notes": [], "lines": [], "blocks": [], "short": ""}
	block(p, prio, short, long)
	return p


## 끝 값 정리(0~최대). raw는 조건 검사용으로 남긴다.
static func finish(s: GameState, p: Dictionary) -> Dictionary:
	p["hp1"] = clampf(p["hp_raw"], 0.0, s.hp_max)
	p["full1"] = clampf(p["full_raw"], 0.0, s.full_max)
	p["happy1"] = clampf(p["happy_raw"], 0.0, s.happy_max)
	if p["cost"] > s.cash:
		block(p, MONEY, "돈 부족", "현금이 %s 모자라." % Fmt.won(int(p["cost"]) - s.cash))
	# 체력이 끝날 때 음수가 되는 행동은 시작 전에 막는다. 정확히 0이면 하고 나서 쓰러진다(단순화 A2).
	if float(p["hp_raw"]) < 0.0 and not _has(p, HP):
		block(p, HP, "체력 부족", "체력이 모자라. 끝날 때 체력이 %d이 돼." % int(floor(float(p["hp_raw"]))))
	# 7편: 끝 시각을 넘겨 끝나는 행동은 비용·보상 없이 시작 전에 막는다(정각 완료는 된다).
	if s.ended.is_empty() and int(p.get("end", s.clock)) > Ending.end_at(s):
		p["over_end"] = true
		block(p, TIME, Ending.ui("over_short"), Ending.ui("over_long").replace("{때}", Fmt.when(Ending.end_at(s))))
	# 무료 숙소 만료를 넘기는 행동이면 실행 전에 한 번 묻는다(SCREEN_PLAN 11, 단순화 6).
	if s.home == "lodging" and s.clock < s.lodging_until and int(p["end"]) > s.lodging_until:
		p["expiry_warn"] = "무료 숙소가 끝나면 거처가 중앙공원 벤치로 바뀌어."
		p["confirm"] = true
	return p


static func _has(p: Dictionary, prio: int) -> bool:
	for b: Dictionary in p["blocks"]:
		if int(b["prio"]) == prio:
			return true
	return false


## 미리보기대로 상태를 바꾼다(시간·위치·상태·능력·경계 처리). 돈은 호출한 쪽에서 처리한다.
static func apply(s: GameState, p: Dictionary) -> void:
	var t0 := s.clock
	s.clock = int(p["end"])
	s.hp = float(p["hp1"])
	s.full = float(p["full1"])
	s.happy = float(p["happy1"])
	if int(p.get("happy_next", -1)) > 0:
		s.happy_tick = int(p["happy_next"])   # 미리보기에서 이미 감소를 넣었다
	var dest: String = p["dest"]
	if dest != "":
		s.location = dest
		var z: String = Db.place(dest).get("zone", "")
		if z != "" and not s.visited.has(z):
			s.visited.append(z)
	for a: String in p["grow"]:
		s.abilities[a] = float(s.abilities.get(a, 0.0)) + float(p["grow"][a])
	for c: String in p["career"]:
		s.careers[c] = int(s.careers.get(c, 0)) + int(p["career"][c])
	Life.pass_boundaries(s, t0, s.clock)


static func grow_text(grow: Dictionary) -> String:
	var parts: Array[String] = []
	for a: String in grow:
		parts.append("%s +%s" % [JobNeed.ab(a), JobNeed.num(float(grow[a]))])
	return ", ".join(parts)
