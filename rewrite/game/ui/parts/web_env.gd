class_name WebEnv
## 웹 브라우저에서만 읽을 수 있는 기기 설정. 웹이 아니거나 읽기에 실패하면 기본값(0, 거짓)을 돌려준다.


## 기기의 "동작 줄이기"(prefers-reduced-motion)가 켜져 있는가.
static func reduced_motion() -> bool:
	if not OS.has_feature("web"):
		return false
	var v: Variant = JavaScriptBridge.eval("(function(){try{return window.matchMedia('(prefers-reduced-motion: reduce)').matches?1:0}catch(e){return 0}})()", true)
	return v != null and int(v) == 1


## 아래 안전 여백(아이폰 홈 막대 등)을 게임 화면 픽셀로. CSS env(safe-area-inset-bottom)을 읽는다.
## 내보내기 설정에서 viewport-fit=cover를 켜 두어야 0이 아닌 값이 나온다(그때만 화면이 홈 막대 밑까지 닿는다).
## 세로 화면은 폭이 늘 설계 폭(720)으로 맞춰지므로(stretch aspect=expand) 폭 비율로 바꾼다.
static func safe_bottom() -> int:
	if not OS.has_feature("web"):
		return 0
	var js := "(function(){try{var d=document.createElement('div');d.style.cssText='position:fixed;bottom:0;height:0;padding-bottom:env(safe-area-inset-bottom)';document.body.appendChild(d);var p=parseFloat(getComputedStyle(d).paddingBottom)||0;d.remove();return p/(window.innerWidth||1)}catch(e){return 0}})()"
	var v: Variant = JavaScriptBridge.eval(js, true)
	if v == null:
		return 0
	return int(ceil(float(v) * float(ProjectSettings.get_setting("display/window/size/viewport_width", 720))))


## 웹 주소의 물음 값(?theme=b 같은 것). 웹이 아니거나 없으면 빈 글.
static func query(key: String) -> String:
	if not OS.has_feature("web"):
		return ""
	var js := "(function(){try{return new URLSearchParams(window.location.search).get('%s')||''}catch(e){return ''}})()" % key.json_escape()
	var v: Variant = JavaScriptBridge.eval(js, true)
	return "" if v == null else str(v)


## 웹 페이지(html·캔버스 둘레) 바탕색을 게임 바탕에 맞춘다. 불러오기 화면 색은 내보내기 설정이 정한다.
static func set_page_bg(c: Color) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("try{document.documentElement.style.background='#%s';document.body.style.background='#%s'}catch(e){}" % [c.to_html(false), c.to_html(false)], true)
