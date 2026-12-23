extends Node
## 효과음 4종(오토로드 Sfx): tap(누름), money(돈), event(사건), fail(실패). 소리는 tools/make_sfx.py로 만든 것.
## 끄고 켜기는 user://settings.json에 둔다. 같은 소리는 sfx_dedupe_sec 안에 두 번 내지 않는다.

const NAMES := ["tap", "money", "event", "fail"]
const SETTINGS := "user://settings.json"

var muted := false
var _players: Dictionary = {}
var _last: Dictionary = {}


func _ready() -> void:
	for n in NAMES:
		var p := AudioStreamPlayer.new()
		var path := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			p.stream = load(path)
		p.volume_db = linear_to_db(float(Data.dict("ui/juice").get("sfx_volume", 0.6)))
		add_child(p)
		_players[n] = p
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS)) if FileAccess.file_exists(SETTINGS) else null
	if d is Dictionary:
		muted = bool((d as Dictionary).get("muted", false))


func play(n: String) -> void:
	if muted or not _players.has(n):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(n, -9.0)) < float(Data.dict("ui/juice").get("sfx_dedupe_sec", 0.1)):
		return
	_last[n] = now
	var p: AudioStreamPlayer = _players[n]
	if p.stream != null:
		p.play()


func set_muted(on: bool) -> void:
	muted = on
	var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"muted": muted}))
