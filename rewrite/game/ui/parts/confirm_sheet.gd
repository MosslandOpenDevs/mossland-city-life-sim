class_name ConfirmSheet
extends Sheet
## 한 번만 묻는 확인(단순화 6): 자산 거래(계약)·이직·퇴사·숙소 만료를 넘기는 행동.
## 금액·잃는 권리·만료 시각 중 해당 사항만 보이고 [취소] [계속]. 취소하면 시간·돈·추첨이 그대로다.

var spec: Dictionary
var panel_box: VBoxContainer
var _stale := false   ## 주문 뒤 시세가 바뀌어 새 총액을 다시 보이는 중


func _init(p_spec: Dictionary) -> void:
	super(false, 28)
	spec = p_spec.duplicate()
	panel_box = UiKit.vbox(14)
	card.add_child(panel_box)


func _ready() -> void:
	build()


## 주문에 넣은 값과 지금 값이 다르면 새 값으로 바꾸고 다시 그린다. 바뀌었으면 참.
func _restale() -> bool:
	var p := Actions.preview(Game.state, spec)
	if not bool(p.get("stale", false)) or has_meta("closing"):
		return false
	spec["price"] = int(p["unit"])
	_stale = true
	build()
	return true


func build() -> void:
	UiKit.clear(panel_box)
	var s := Game.state
	var p := Actions.preview(s, spec)
	panel_box.add_child(UiKit.label(str(p.get("title", "")), UiKit.FS_TITLE))
	for ln: Array in p.get("lines", []):
		if str(ln[0]) == "":
			panel_box.add_child(UiKit.label(str(ln[1]), UiKit.FS_BODY))
		else:
			panel_box.add_child(UiKit.row(str(ln[0]), str(ln[1])))
	for n: String in p.get("notes", []):
		panel_box.add_child(UiKit.label(n, UiKit.FS_SMALL, UiKit.SUB))
	if p.has("expiry_warn"):
		panel_box.add_child(UiKit.label(str(p["expiry_warn"]), UiKit.FS_BODY, UiKit.WARN))
	if _stale:
		var sl := UiKit.label(Market.ui("stale"), UiKit.FS_BODY, UiKit.WARN)
		sl.name = "StaleNote"
		panel_box.add_child(sl)
	if not p.get("ok", true):
		var why := UiKit.row("못 하는 이유", str(p.get("short", "")), UiKit.WARN)
		why.name = "WhyShort"
		panel_box.add_child(why)
	var t: Dictionary = Db.file("main_ui")["confirm"]
	var row := UiKit.hbox(12)
	var cancel := UiKit.expand(UiKit.button(str(t["cancel"]), "plain", UiKit.BTN_H)) as Button
	cancel.name = "Cancel"
	cancel.pressed.connect(func() -> void: App.me.pop(self))
	row.add_child(cancel)
	if p.get("ok", false):
		var go := UiKit.expand(UiKit.button(str(p.get("button", t["go"])) if ["stock", "shop", "outing", "life_pass"].has(str(p.get("kind", ""))) else str(t["go"]), "primary", UiKit.BTN_H)) as Button   # 주식은 'N원에 사기/팔기'(SCREEN_PLAN 18)
		go.name = "Execute"
		go.pressed.connect(func() -> void:
			if _restale():   # 4편: 그사이 시세가 바뀌었으면 체결하지 않고 새 총액을 다시 보인다
				return
			go.disabled = true
			App.me.run_action(spec, self))
		row.add_child(go)
	panel_box.add_child(row)
