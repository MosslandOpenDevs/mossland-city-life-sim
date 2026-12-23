class_name WorkEvent
## 근무 사건(GAME_DESIGN 단순화 B4, 시험값): 첫 유급 근무는 고정(평소). 이후 완료 순번과 인생 시드로 한 번 추첨한다.
## 평소 80 · 뜻밖의 칭찬 10(행복 +1) · 손님 폭주 10(행복 -1). 시간·급여·체력·포만 영향 없음.
## 같은 순번은 늘 같은 결과라 다시 불러와도 다시 뽑을 수 없다. 단골 대사와 겹치면 기록으로만 보낸다.


static func roll(seed: int, n: int) -> String:
	var r: Dictionary = Db.rules()["work_event"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [seed, n])
	var v := rng.randi_range(0, 99)
	if v < int(r["normal"]):
		return "normal"
	if v < int(r["normal"]) + int(r["praise"]):
		return "praise"
	return "rush"


static func apply(s: GameState, res: Dictionary, first: bool) -> void:
	if first:
		return
	var id := roll(s.seed, s.shifts_total)
	if id == "normal":
		return
	var r: Dictionary = Db.rules()["work_event"]
	s.happy = clampf(s.happy + float(r[id + "_happy"]), 0.0, s.happy_max)
	var text := str(FirstMonth.data()["events"][id])
	var talk := str((res.get("memory", {}) as Dictionary).get("line", "")) != ""
	res["event"] = {"id": id, "text": text, "record_only": talk}
	Life.record(s, text)
