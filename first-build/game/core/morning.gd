class_name Morning
## 새 날 첫 접속(1나): 아침 알림 묶음 장면(휴대폰 묶음)을 화면에 띄우지 않고 휴대폰 알림에만 접어 넣는다.
## 어떤 장면을 어떻게 접을지는 script/hooks.json morning_fold: "notice"(줄을 알림 하나로) | "skip"(효과만).
## 장면의 효과(선택지 do, 끝 효과, 봤다고 세기)는 그대로 돈다. 다음 장면(next)으로는 가지 않는다
## (사장님 장면처럼 장소에서 이어지는 것은 here.<구역> 훅이 나중에 튼다).


## 접은 장면 id 목록을 돌려준다.
static func fold(game) -> Array:
	var how: Dictionary = Data.dict("script/hooks").get("morning_fold", {})
	var done: Array = []
	for id in how:   # 적힌 차례대로, 지금 들어갈 수 있는 것만
		if str(id).begins_with("_") or not ScriptDB.can_enter(str(id), Facts.build(game), game.state.get("seen", {}), game.today()):
			continue
		_fold_one(str(id), str(how[id]) == "notice", game)
		done.append(id)
		game.away.clear()   # 돌아왔을 때 묶음은 한 번 접으면 끝
	return done


static func _fold_one(id: String, as_notice: bool, game) -> void:
	var r := DialogueRunner.new(game)
	if not r.begin(id):
		return
	var texts: Array = []
	var step := r.next_step()
	while str(step.get("kind", "")) == "line":
		if str(step.get("text", "")) != "":
			texts.append(str(step["text"]))
		step = r.next_step()
	if str(step.get("kind", "")) == "choices":
		r.choose_only(maxi(0, r.first_open()))
	else:
		r.stop()
	if as_notice and not texts.is_empty():
		game.notify("\n".join(PackedStringArray(texts)), {}, true)
	game.save_game()
