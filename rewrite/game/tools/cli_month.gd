## 글자 판 `단골` 명령(1편 첫 달): 일터별 근무 횟수와 단골 진행, 지금까지 본 보상 장면.
## 화면과 같은 core(FirstMonth·Rewards·Goal)를 쓴다.


static func run(s: GameState, _args: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	out.append("[목표] %s · %s" % [Goal.text(s), Goal.side(s)])
	if s.place_counts.is_empty():
		out.append("아직 일한 곳이 없어. 같은 곳에서 5번 일하면 단골이 돼.")
	for place: String in s.place_counts:
		var pt := FirstMonth.progress_text(s, place)
		out.append("[일터] " + (pt if pt != "" else "%s 단골 (%d회)" % [FirstMonth.place_name(place), FirstMonth.count(s, place)]))
	var names := PackedStringArray()
	for id: String in s.scenes_seen:
		names.append(id)
	out.append("[보상 장면] %s" % (", ".join(names) if not names.is_empty() else "아직 없어"))
	return out
