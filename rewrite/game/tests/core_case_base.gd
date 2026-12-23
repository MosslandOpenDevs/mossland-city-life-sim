extends RefCounted
## 규칙 시험 공통 도구. 각 시험 묶음(core_cases_*.gd)이 이 파일을 이어받는다.

var passed := 0
var failed := 0
const MAN := 10000


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("실패: " + what)


func eq(a: Variant, b: Variant, what: String) -> void:
	ok(a == b, "%s (받은 값 %s, 기대 %s)" % [what, str(a), str(b)])
