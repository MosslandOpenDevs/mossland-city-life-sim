class_name IconView
extends Control
## 코드 도형 그림 한 칸. 장소(place), 상태(stat), 행동 갈래(kind), 인물(이름 첫 글자 동그라미) 넷을 만든다.
## 어떤 그림·색을 쓸지는 data/ui/look.json과 테마의 tone에서 정한다. 누름은 받지 않는다.

var shape := ""      ## IconShapes 그림 이름. 비면 badge를 그린다
var fill := Color.GRAY
var letter := ""     ## 인물 동그라미 글자
var chip := false    ## 장소 그림: 테마가 chip이면 둥근 판 위에 그린다


func _init(p_shape: String = "", p_fill: Color = Color.GRAY, px: float = 56.0) -> void:
	shape = p_shape
	fill = p_fill
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(px, px)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if letter != "":
		IconShapes.badge(self, letter, r, fill, UiKit.bold(), UiKit.PERSON_STYLE == "ring", UiKit.TEXT)
	elif chip and UiKit.PLACE_STYLE == "chip":
		var s := minf(size.x, size.y)
		draw_circle(size / 2.0, s / 2.0, UiKit.RAISED)
		IconShapes.draw(self, shape, r.grow(-s * 0.2), fill, UiKit.INK)
	else:
		IconShapes.draw(self, shape, r, fill, UiKit.INK)


static func look() -> Dictionary:
	return Db.file("ui/look")


## 장소 그림(하는 일이 보이게: 카페는 컵, 시장은 상자).
static func place(id: String, px: float = 56.0) -> IconView:
	var e: Dictionary = look()["place"].get(id, {"icon": "house", "tone": "civic"})
	var v := IconView.new(str(e["icon"]), UiKit.tone(str(e["tone"])), px)
	v.chip = true
	return v


## 장소의 그림 색(인물 동그라미·진행 화면 머리 띠가 같이 쓴다).
static func place_tone(id: String) -> Color:
	var e: Dictionary = look()["place"].get(id, {"tone": "civic"})
	return UiKit.tone(str(e["tone"]))


## 상태 그림(체력·포만감·행복도·돈·시각).
static func stat(key: String, px: float = 40.0) -> IconView:
	var e: Dictionary = look()["stat"].get(key, {"icon": "coin", "tone": "money"})
	return IconView.new(str(e["icon"]), UiKit.tone(str(e["tone"])), px)


## 근무가 아닌 행동의 머리 그림.
static func kind(k: String, px: float = 56.0) -> IconView:
	var icon := str(look()["kind"].get(k, "clock"))
	return IconView.new(icon, UiKit.tone("time") if icon == "clock" else UiKit.ACCENT, px)


## 인물: 부르는 이름 첫 글자 동그라미("사장님"은 사, "윤서"는 윤). 일터 동료는 그 일터 색, 그 밖은 테마 보조색.
static func person(name: String, place_id: String, px: float = 56.0) -> IconView:
	var work := place_id != "" and FirstMonth.place_of_job_place(place_id)
	var v := IconView.new("", place_tone(place_id) if work else UiKit.SECONDARY, px)
	v.letter = name.substr(0, 1)
	return v
