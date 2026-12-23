class_name CityFeed
extends Node
## https://city.moss.land/api/state 를 읽는다. 실패하거나 느려도 게임은 멈추지 않는다:
## loaded로 빈 사전을 알리면 부르는 쪽이 저장 값이나 기본값으로 넘어간다.

signal loaded(city: Dictionary)

var _http: HTTPRequest = null
var last_error := ""


func fetch() -> void:
	var cfg := Data.dict("city/feed")
	if _http == null:
		_http = HTTPRequest.new()
		_http.request_completed.connect(_on_done)
		add_child(_http)
	_http.cancel_request()
	_http.timeout = float(cfg.get("timeout_sec", 6))
	var err := _http.request(str(cfg.get("url", "")))
	if err != OK:
		last_error = "요청 실패: " + error_string(err)
		_finish.call_deferred({})


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		last_error = "결과 %d, 응답 %d" % [result, code]
		_finish({})
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary:
		last_error = "JSON 아님"
		_finish({})
		return
	last_error = ""
	_finish(CityState.normalize(parsed, "live"))


func _finish(city: Dictionary) -> void:
	loaded.emit(city)
