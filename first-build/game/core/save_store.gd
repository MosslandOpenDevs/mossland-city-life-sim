extends Node
## 저장(오토로드 SaveStore). user://에 JSON 한 파일. 웹에서는 브라우저 저장소에 들어간다.
## 저장 폴더 이름(use_custom_user_dir)은 첫 출시 전에 정한다(고도_코딩규칙 6번).

var path := "user://save.json"


func exists() -> bool:
	return FileAccess.file_exists(path)


func read() -> Dictionary:
	if not exists():
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("저장 파일이 깨졌다: " + path)
	return {}


func write(d: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("저장 실패: %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	return true


func remove() -> void:
	if exists():
		DirAccess.remove_absolute(path)
