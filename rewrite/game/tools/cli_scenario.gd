## 시뮬 시작 조건 묶음(--scenario 이름). 규칙은 core 그대로이고 시작 상태만 바꾼다.
## after_expiry: 무료 숙소 만료·정산 직후(31일 06시) 중앙공원 벤치, 현금·체력·포만감 0, 무계약·무경력, 나머지는 시작 기본값(GAME_DESIGN 03·07, ROADMAP 2026-12-21).

const NAMES := ["after_expiry"]


static func apply(name: String, s: GameState) -> void:
	match name:
		"after_expiry":
			s.clock = int(Db.rules()["start"]["clock_min"]) + int(Db.rule("free_lodging_days")) * Life.DAY
			s.lodging_until = s.clock
			s.last_settle = s.clock
			s.next_settle = s.clock + int(Db.rule("settle_every_days")) * Life.DAY
			s.home = "bench"
			s.location = "park"
			s.cash = 0
			s.hp = 0.0
			s.full = 0.0
			s.contract = {}
			s.careers = {}
			s.job_counts = {}
			s.last_wake = -1000000
