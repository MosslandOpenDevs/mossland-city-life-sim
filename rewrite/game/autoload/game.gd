extends Node
## 오토로드 Game: 지금 인생(GameState)과 저장. 화면은 이것을 통해서만 상태를 바꾼다.

signal changed

var save_path := "user://life.json"   ## 시험은 다른 파일을 쓴다
const SETTINGS_PATH := "user://settings.json"

var state: GameState = null
var settings: Dictionary = {"skip_intro": false}
var write_fail := false   ## 시험용: 참이면 파일 쓰기가 실패한 것처럼 군다(7편 저장 실패·다시 저장)
var end_failed := false   ## 7편: 종료 기록을 아직 저장하지 못했다(진행을 잠그고 [다시 저장]만)


func _ready() -> void:
	settings.merge(_read(SETTINGS_PATH), true)


func has_save() -> bool:
	return not _read(save_path).is_empty()


## 저장된 인생 요약(이어하기 단추에 보일 글).
func save_summary() -> String:
	var d := _read(save_path)
	if d.is_empty():
		return ""
	var s := GameState.from_dict(d)
	if not s.ended.is_empty():   # 끝난 인생은 앨범으로 돌아온다
		return "%s · %s" % [Ending.ui("title_life_end").replace("{이름}", s.name), Ending.ui("album")]   # 결말 문장은 길어 단추를 넘친다(7편 테스트 상2)
	return "%s · %s · %s" % [s.name, Db.place(s.location).get("name", ""), Fmt.when(s.clock)]


func load_life() -> bool:
	var d := _read(save_path)
	if d.is_empty():
		return false
	state = GameState.from_dict(d)
	_recover_ending()
	changed.emit()
	return true


# ---------- 7편 앨범(지난 인생 기록) ----------
## 앨범 파일은 인생 파일과 따로 두고 계정처럼 남는다: {"lives": [종료 묶음…]}(오래된 것부터). 인생 ID로 한 번만 넣는다.
## 순서: 앨범에 넣고 → 끝난 인생을 저장. 둘 중 하나가 끊겨도 다음에 불러올 때 같은 묶음으로 맞춘다(_recover_ending).

func album_path() -> String:
	return save_path.get_basename() + "_album.json"


func past_lives() -> Array:
	var lives: Array = _read(album_path()).get("lives", [])
	var out := lives.duplicate()
	out.reverse()   # 최신 종료순
	return out


## 끝난 인생을 앨범과 인생 파일에 저장한다. 실패하면 end_failed(같은 결과로 다시 시도한다).
func commit_ending() -> bool:
	if state == null or state.ended.is_empty():
		return true
	var a := _read(album_path())
	var lives: Array = a.get("lives", [])
	var id := state.life_id
	if not lives.any(func(e: Dictionary) -> bool: return str(e.get("life_id", "")) == id):
		lives.append(state.ended.duplicate(true))
		a["lives"] = lives
		if not _write(album_path(), a):
			end_failed = true
			return false
	if not _write(save_path, state.to_dict()):
		end_failed = true
		return false
	end_failed = false
	return true


## 저장이 반쯤 끊긴 끝난 인생을 맞춘다: 앨범에만 있으면 그 묶음으로 끝내고, 인생 파일에만 있으면 앨범에 다시 넣는다.
func _recover_ending() -> void:
	if state.ended.is_empty():
		for e: Dictionary in past_lives():
			if str(e.get("life_id", "")) == state.life_id and state.life_id != "":
				state.ended = e.duplicate(true)
				state.pending_settlement = {}
				break
	if not state.ended.is_empty():
		commit_ending()


func start_life(char_id: String) -> void:
	end_failed = false
	state = Life.new_state(char_id)
	save()
	changed.emit()


## 행동 실행: 계산 → 저장 → 화면 갱신. 결과가 비면 실행되지 않은 것이다.
## quiet면 화면 갱신(changed)을 미룬다: 진행 화면이 끝난 뒤 announce()로 알린다(저장은 바로 한다).
func run(spec: Dictionary, quiet: bool = false) -> Dictionary:
	var r := Actions.execute(state, spec)
	if not r.is_empty():
		save()
		if not quiet:
			changed.emit()
	return r


func announce() -> void:
	changed.emit()


## 시간·돈이 들지 않는 변경(목표 저장, 인사, 정산 확인) 뒤에 부른다.
func touch() -> void:
	save()
	changed.emit()


func save() -> void:
	if state == null:
		return
	if not state.ended.is_empty():   # 7편: 끝난 인생은 앨범과 함께
		commit_ending()
		return
	_write(save_path, state.to_dict())


func save_settings() -> void:
	_write(SETTINGS_PATH, settings)


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func _write(path: String, d: Dictionary) -> bool:
	if write_fail:
		return false
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("저장 실패: " + path)
		return false
	f.store_string(JSON.stringify(d))
	return true
