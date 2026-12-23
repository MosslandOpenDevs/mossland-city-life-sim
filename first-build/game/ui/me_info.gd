class_name MeInfo
extends RefCounted
## 내 정보 판 본문(2026-12-17 사용자가 컨셉 B 고름, "아는 사람 정보도 넣으니 좋아 보이네").
## 위: 왼쪽 표정 얼굴 / 오른쪽 이름·나이 + 기분 한마디 + 집·일·신용 칸(그림 + 값 한 줄씩).
## 아래: 이번 주 정산 칸(모은 돈 / 낼 돈 막대와 숫자), 아는 사람 칸(얼굴 + 하트).
## UI 규칙 1: 체력·배고픔·스트레스·돈·외상·정산까지 남은 날은 위 상태 카드에 있어 여기 다시 넣지 않는다(표정은 그 값에서 고른 한 낱말).
## 판 틀은 크림 시트(PanelStyle) 그대로, 이것은 본문만 채운다. 수치는 style.json info, 글은 ui_ko.json info.
## d(pages._me의 "me"): name, age, energy, energy_max, hunger, stress, home, job, job_id, money, settle_total, likes, credit


static func build(d: Dictionary) -> Control:
	var root := VBoxContainer.new()
	root.set_meta("keep_color", true)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", int(InfoParts.n("gap", 12)))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	top.add_child(InfoParts.mood_face(mood(d), InfoParts.n("face", 120)))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(col)
	col.add_child(_name_row(d))
	col.add_child(InfoParts.pill(null, Data.text("info.mood." + mood(d)), "cream_press", "ink", 40))
	col.add_child(InfoParts.facts(d, InfoParts.n("fact_icon", 34)))
	root.add_child(_settle(d))
	root.add_child(_people(d))
	return root


## 표정: 가장 나쁜 것 하나(배고픔 > 스트레스 > 지침), 다 좋으면 좋음(문턱은 style.json info.mood).
static func mood(d: Dictionary) -> String:
	var m: Dictionary = InfoParts.cfgd().get("mood", {})
	var e := float(d.get("energy", 0)) / maxf(1.0, float(d.get("energy_max", 100))) * 100.0
	if float(d.get("hunger", 0)) >= float(m.get("hungry", 70)):
		return "hungry"
	if float(d.get("stress", 0)) >= float(m.get("stressed", 60)):
		return "stressed"
	if e <= float(m.get("tired", 30)):
		return "tired"
	if e >= float(m.get("good_energy", 70)) and float(d.get("stress", 0)) < float(m.get("good_stress", 30)):
		return "good"
	return "ok"


static func _name_row(d: Dictionary) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(InfoParts.text(str(d.get("name", "")), "title", "ink", true))
	hb.add_child(InfoParts.pill(null, Data.text("info.age", {"age": int(d.get("age", 0))}), "orange_soft", "ink", 36, "tag"))
	return hb


## 머리 줄: [그림] 제목 ........ 오른쪽 것(없을 수 있음).
static func _head(icon: Texture2D, title: String, right: Control = null) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon != null:
		hb.add_child(InfoParts.pic(icon, 34))
	hb.add_child(InfoParts.text(title, "small", "ink", true))
	hb.add_child(InfoParts.spacer())
	if right != null:
		hb.add_child(right)
	return hb


## 이번 주 정산 칸: 머리(다 모았으면 알약) / 막대 / 모은 돈 ... 낼 돈.
static func _settle(d: Dictionary) -> PanelContainer:
	var c := InfoParts.card(14)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(v)
	v.add_child(_head(UiStyle.icon("money"), Data.text("info.settle"), InfoParts.settle_done_pill(d)))
	v.add_child(InfoParts.settle_bar(d, InfoParts.n("bar", 16)))
	v.add_child(InfoParts.settle_nums(d))
	return c


## 아는 사람 칸: 얼굴 줄(하트).
static func _people(d: Dictionary) -> PanelContainer:
	var c := InfoParts.card(14)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(v)
	v.add_child(InfoParts.text(Data.text("info.people"), "small", "ink", true))
	v.add_child(InfoPeople.row(d, InfoParts.n("person", 72)))
	return c
