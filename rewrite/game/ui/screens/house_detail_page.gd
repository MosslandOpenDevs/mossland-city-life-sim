class_name HouseDetailPage
extends Page
## 06 집 상세. 지금 가진 돈 · 자기 돈 n 필요(대출·지금 집 정리 값을 뺀 값) · 30일을 모두 거주할 때. (목표 저장은 이번 범위에서 뺌, SCREEN_PLAN 6절)
## 계약금이 충분하면 [계약 조건 보기](= 계약 확인창), 모자라면 [부족한 돈 벌러 가기].
## 3편: 집이 있으면 [이사 조건 보기](지금 집 정리 값을 더해 판정), 매매는 [대출 없이]·[최대 대출] 두 조건(모스은행 주택담보대출).

var house_id: String
var type: String


func _init(p_id: String, p_type: String) -> void:
	house_id = p_id
	type = p_type
	super("집 상세")


func refresh() -> void:
	UiKit.clear(body)
	var s := Game.state
	var h := Db.house(house_id)
	if h.get(_field()) == null:
		type = Life.goal_type(h)
	var need := Life.need_for(h, type)
	var back := int(Bank.release(s)["value"]) if not s.contract.is_empty() else 0
	Helper.note(s, "H11")
	if type != "monthly":
		Helper.note(s, "H19")
	body.add_child(UiKit.label("%s · %s" % [Db.district_name(str(h["zone"])), h["name"]], UiKit.FS_TITLE, UiKit.TEXT))
	body.add_child(UiKit.label(str(h["desc"]), UiKit.FS_BODY, UiKit.SUB))
	var spk := str(h["special"])   # 특화는 지금 열린 행동만 쓴다(SCREEN_PLAN 1~3편 테스트 35). '집의 이점' 문구는 뺐다(27)
	var sp_act := {"meal": "home_rice", "sleep": "sleep", "rest": "rest", "study": "study", "exercise": "exercise", "hobby": "hobby"}.get(spk, "") as String
	if sp_act != "" and ActivityCalc.visible(s, Db.activity(sp_act)):
		body.add_child(UiKit.row("등급 · 특화", "%d등급 · %s 효과가 조금 더 좋아" % [int(h["grade"]), _kind_name(spk)]))
	else:
		body.add_child(UiKit.row("등급", "%d등급" % int(h["grade"])))
	body.add_child(UiKit.row("계약", Life.type_name(type)))
	body.add_child(UiKit.row("지금 가진 돈", Fmt.won(s.cash)))
	if back > 0:
		body.add_child(UiKit.row("지금 집 정리하면", "+%s" % Fmt.won(back)))
	var limit := Bank.loan_limit(h) if type == "sale" else 0
	_quote(s, h, 0, "자기 돈 %s 필요" if limit == 0 else "대출 없이 자기 돈 %s")
	var short := ContractCalc.short_of(s, h, type, limit)   # 매매는 대출 한도까지 쓰면 되는지로 단추를 연다
	if limit > 0:
		_quote(s, h, limit, "대출 %s 가정 · 자기 돈 %%s" % Fmt.won(limit))
	if type == "monthly":
		body.add_child(UiKit.row("보증금", Fmt.won(need)))
		body.add_child(UiKit.row("30일을 모두 거주할 때", Fmt.won(Life.rent_period(h))))
		body.add_child(UiKit.row("다음 월세 · 첫 납부일", Life.rent_note(s, h)))
		body.add_child(UiKit.label("보증금은 나갈 때 돌려받는 돈이고, 월세는 30일마다 산 만큼 낸다.", UiKit.FS_SMALL, UiKit.SUB))
	elif type == "jeonse":
		body.add_child(UiKit.row("전세금", Fmt.won(need)))
		body.add_child(UiKit.row("월세", "없음"))
	else:
		body.add_child(UiKit.row("매매 기준가", Fmt.won(need)))
		body.add_child(UiKit.row("대출 한도(모스은행)", "%s · 30일 이자 %s" % [Fmt.won(limit), Fmt.won(Bank.interest_30d(limit))]))
	var verb := "이사" if not s.contract.is_empty() else "계약"
	if not s.contract.is_empty() and str(s.contract["house"]) == house_id:
		body.add_child(UiKit.label("지금 사는 집이야.", UiKit.FS_SMALL, UiKit.SUB))
	elif short <= 0:
		var specs: Array = [[{"t": "contract", "house": house_id, "type": type}, "%s 조건 보기" % verb, "ContractTerms"]]
		if type == "sale" and limit > 0:
			specs[0][1] = "대출 없이 %s 조건" % verb
			specs.append([{"t": "contract", "house": house_id, "type": type, "loan": limit}, "대출 %s %s 조건" % [Fmt.josa(Fmt.won(limit), "으로/로"), verb], "LoanTerms"])
		for sp: Array in specs:
			if type == "sale" and sp[2] == "ContractTerms" and ContractCalc.short_of(s, h, type) > 0:
				continue   # 현금만으로는 모자라면 대출 조건만 보인다
			var cb := UiKit.button(str(sp[1]), "primary")
			cb.name = str(sp[2])
			var spec: Dictionary = sp[0]
			cb.pressed.connect(func() -> void: App.me.confirm(spec))
			body.add_child(cb)
	else:
		var wb := UiKit.button("부족한 돈 벌러 가기", "primary")
		wb.pressed.connect(func() -> void:
			App.me.close_all()
			App.me.open("jobs", {"open": "jobs"}))
		body.add_child(wb)
	_similar(s, h)


## 견적 한 줄: 자기 돈(목돈 − 대출)과 가용액(현금 + 지금 집 정리금) 대비 부족액.
func _quote(s: GameState, h: Dictionary, loan: int, fmt: String) -> void:
	var short := ContractCalc.short_of(s, h, type, loan)
	body.add_child(UiKit.row(fmt % Fmt.won(ContractCalc.own_need(s, h, type, loan)), "! %s 모자라" % Fmt.won(short) if short > 0 else "충분해", UiKit.WARN if short > 0 else UiKit.TEXT))


## 비슷한 집: 같은 계약에서 값이 가까운 셋. 부족액은 대출 없이 셈한다(매매면 '대출 없이'라고 쓴다).
func _similar(s: GameState, h: Dictionary) -> void:
	var f := _field()
	var rows: Array = []
	for o: Dictionary in Db.houses():
		if o["id"] != h["id"] and o.get(f) != null:
			rows.append(o)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absi(int(a[f]) - int(h[f])) < absi(int(b[f]) - int(h[f])))
	body.add_child(UiKit.label("비슷한 집", UiKit.FS_SMALL, UiKit.SUB))
	for o: Dictionary in rows.slice(0, 3):
		var need := Life.need_for(o, type)
		var lack := ContractCalc.short_of(s, o, type)
		var b := UiKit.wrap(UiKit.button("%s · %s\n%s %s · %s" % [o["name"], Db.district_name(str(o["zone"])), "보증금" if type == "monthly" else "가격", Fmt.won(need), ("대출 없이 부족 %s" if type == "sale" else "부족 %s") % Fmt.won(lack) if lack > 0 else "충분해"], "plain", 100, UiKit.FS_SMALL))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var oid: String = o["id"]
		b.pressed.connect(func() -> void:
			house_id = oid
			refresh())
		body.add_child(b)


func _field() -> String:
	return {"monthly": "deposit", "jeonse": "jeonse", "sale": "sale"}.get(type, "deposit")


static func _kind_name(k: String) -> String:
	return {"meal": "식사", "hobby": "취미", "sleep": "수면", "exercise": "운동", "rest": "휴식", "study": "공부"}.get(k, k)
