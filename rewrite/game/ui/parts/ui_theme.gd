class_name UiTheme
## 테마 바꿔 끼우기. data/ui/themes.json의 기본 테마(또는 실행 인자 --theme=아이디, 웹 주소 ?theme=아이디)를 읽어
## UiKit의 색·모양 값을 채운다. 화면을 만들기 전에(App._ready 첫 줄) 한 번 부른다.
## 테마 파일 한 장(data/ui/theme_아이디.json)에 색(color), 모양(shape), 그림 색(tone), 로고 꾸밈(logo)이 들어간다.

static var current := ""
static var forced := ""   ## 시험·사진 도구가 정한 테마(비면 pick 규칙대로)


## 쓸 수 있는 테마 아이디 목록.
static func ids() -> Array:
	return Db.file("ui/themes").get("list", ["dark"])


## 고를 테마: 실행 인자 → 웹 주소 → 데이터 기본값 순서.
static func pick() -> String:
	if forced != "":
		return _valid(forced)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--theme="):
			return _valid(a.trim_prefix("--theme="))
	var w := WebEnv.query("theme")
	if w != "":
		return _valid(w)
	return str(Db.file("ui/themes").get("default", "dark"))


static func _valid(id: String) -> String:
	return id if ids().has(id) else str(Db.file("ui/themes").get("default", "dark"))


static func data(id: String = "") -> Dictionary:
	return Db.file("ui/theme_" + (current if id == "" else id))


## 테마를 UiKit에 넣는다. 화면은 다시 만들어야 바뀐다.
static func apply(id: String = "") -> void:
	current = pick() if id == "" else id
	var d := data()
	var c: Dictionary = d.get("color", {})
	var col := func(k: String, fallback: Color) -> Color:
		return Color(str(c[k])) if c.has(k) else fallback
	UiKit.BG = col.call("bg", UiKit.BG)
	UiKit.CARD = col.call("card", UiKit.CARD)
	UiKit.RAISED = col.call("raised", UiKit.CARD)
	UiKit.TEXT = col.call("text", UiKit.TEXT)
	UiKit.SUB = col.call("sub", UiKit.SUB)
	UiKit.ACCENT = col.call("accent", UiKit.ACCENT)
	UiKit.ACCENT_SOFT = col.call("accent_soft", UiKit.ACCENT_SOFT)
	UiKit.ON_ACCENT = col.call("on_accent", UiKit.ON_ACCENT)
	UiKit.SOFT_TEXT = col.call("soft_text", UiKit.SOFT_TEXT)
	UiKit.SOFT_BORDER = col.call("soft_border", UiKit.ACCENT)
	UiKit.WARN = col.call("warn", UiKit.WARN)
	UiKit.LINE = col.call("line", UiKit.LINE)
	UiKit.BORDER = col.call("border", UiKit.BORDER)
	UiKit.DIM = col.call("dim", UiKit.DIM)
	UiKit.BAND = col.call("band", UiKit.BAND)
	UiKit.NAV_TEXT = col.call("nav_text", UiKit.NAV_TEXT)
	UiKit.DIS_BG = col.call("disabled_bg", UiKit.DIS_BG)
	UiKit.DIS_BORDER = col.call("disabled_border", UiKit.DIS_BORDER)
	UiKit.HEAD_BG = col.call("head_bg", UiKit.CARD)
	UiKit.HEAD_TEXT = col.call("head_text", UiKit.TEXT)
	UiKit.INK = col.call("ink", UiKit.INK)
	UiKit.BAR_EMPTY = col.call("bar_empty", UiKit.LINE)
	UiKit.SECONDARY = col.call("secondary", UiKit.ACCENT)
	UiKit.MONEY = col.call("money", UiKit.ACCENT)
	UiKit.BAR = col.call("bar", UiKit.ACCENT)
	var sh: Dictionary = d.get("shape", {})
	UiKit.RADIUS = int(sh.get("radius", UiKit.RADIUS))
	UiKit.CARD_RADIUS = int(sh.get("card_radius", UiKit.CARD_RADIUS))
	UiKit.SHEET_RADIUS = int(sh.get("sheet_radius", UiKit.SHEET_RADIUS))
	UiKit.BW = int(sh.get("border", UiKit.BW))
	UiKit.CARD_BW = int(sh.get("card_border", UiKit.CARD_BW))
	UiKit.TITLE_EMB = float(sh.get("title_embolden", UiKit.TITLE_EMB))
	UiKit.PRESS_SHIFT = float(sh.get("press_shift", UiKit.PRESS_SHIFT))
	UiKit.BAR_H = int(sh.get("bar_height", 12))
	UiKit.STRIPE = int(sh.get("result_stripe", 0))
	var sty: Dictionary = d.get("style", {})
	UiKit.PERSON_STYLE = str(sty.get("person", "fill"))
	UiKit.PLACE_STYLE = str(sty.get("place", "bare"))
	IconShapes.line_mode = str(sty.get("icon", "line")) == "line"
	var tones: Dictionary = {}
	var t: Dictionary = d.get("tone", {})
	for k: String in t:
		if not k.begins_with("_"):
			tones[k] = Color(str(t[k]))
	UiKit.TONES = tones
	UiKit.reset_cache()
	RenderingServer.set_default_clear_color(UiKit.BG)
	WebEnv.set_page_bg(UiKit.BG)


## 테마가 덮어쓰는 연출 값(없으면 null). Motion.val이 먼저 본다.
static func motion_val(group: String, key: String) -> Variant:
	if current == "":
		return null
	var m: Dictionary = data().get("motion", {})
	var g: Dictionary = m.get(group, {})
	return g.get(key, null)


## 로고 꾸밈 이름(badge 등).
static func logo() -> String:
	return str(data().get("logo", "badge"))


## 시험용: 테마가 정한 색 짝(글자/바탕) 목록. 이름과 함께 돌려준다.
static func text_pairs() -> Array:
	return [
		["글/바탕", UiKit.TEXT, UiKit.BG], ["글/카드", UiKit.TEXT, UiKit.CARD], ["글/띄운 판", UiKit.TEXT, UiKit.RAISED],
		["보조/바탕", UiKit.SUB, UiKit.BG], ["보조/카드", UiKit.SUB, UiKit.CARD], ["보조/띄운 판", UiKit.SUB, UiKit.RAISED],
		["보조/띠", UiKit.SUB, UiKit.BAND], ["보조/흐린 칸", UiKit.SUB, UiKit.DIS_BG],
		["강조/카드", UiKit.ACCENT, UiKit.CARD], ["강조/바탕", UiKit.ACCENT, UiKit.BG], ["강조/띄운 판", UiKit.ACCENT, UiKit.RAISED],
		["경고/카드", UiKit.WARN, UiKit.CARD], ["경고/바탕", UiKit.WARN, UiKit.BG], ["경고/띄운 판", UiKit.WARN, UiKit.RAISED],
		["진한 단추 글", UiKit.ON_ACCENT, UiKit.ACCENT], ["연한 단추 글", UiKit.SOFT_TEXT, UiKit.ACCENT_SOFT],
		["띠 글", UiKit.NAV_TEXT, UiKit.BAND], ["머리 글", UiKit.HEAD_TEXT, UiKit.HEAD_BG], ["강조/머리", UiKit.ACCENT, UiKit.HEAD_BG],
		["보조색/카드", UiKit.SECONDARY, UiKit.CARD], ["돈/카드", UiKit.MONEY, UiKit.CARD], ["돈/바탕", UiKit.MONEY, UiKit.BG],
		["강조/연한 단추", UiKit.ACCENT, UiKit.ACCENT_SOFT], ["경고/흐린 칸", UiKit.WARN, UiKit.DIS_BG],
	]
