extends RefCounted
## 글자 판 엔진. 명령 한 줄을 받아 core(Actions·Life·PlaceMenu)를 부르고 글 줄들을 돌려준다.
## 화면도 Game(오토로드)도 쓰지 않는다. 상태 저장은 이 엔진이 따로 한다(웹 판의 user://는 건드리지 않음).

const CliText = preload("res://tools/cli_text.gd")
const CliViews = preload("res://tools/cli_views.gd")
const CliSetup = preload("res://tools/cli_setup.gd")
const CliMonth = preload("res://tools/cli_month.gd")
const CliCareer = preload("res://tools/cli_career.gd")
const CliMoney = preload("res://tools/cli_money.gd")
const CliInvest = preload("res://tools/cli_invest.gd")
const CliShop = preload("res://tools/cli_shop.gd")
const CliBond = preload("res://tools/cli_bond.gd")
const CliLife = preload("res://tools/cli_life.gd")

var s: GameState = null
var settlements: Array = []   ## 지금까지 받은 30일 정산 보고(오래된 것부터)
var quit_requested := false


const HELP := """[글자 판 명령] 번호는 `할일` 목록의 번호다. 수치는 웹 판과 같은 core 규칙을 쓴다.
  캐릭터                 시작할 수 있는 8명
  새 <id|이름>           새 인생 시작 (예: 새 somi)
  상태                   이름·시각·현금·체력·위치·거처·목표·능력·경력
  할일                   지금 장소에서 할 수 있는 행동과 번호
  공고 [보수|가까운|시간] [전체] [장소]   일자리 목록 (기본: 오늘 일할 수 있는 것)
  집 [월세|전세|매매] [지역] | 집 <id>   살 집 목록과 상세
  이동                   목적지 목록. `이동 <장소>`로 가기(무료, 시간만)
  보기 <번호|id|이름>    실행 전 확인창 내용 (상태는 바뀌지 않음)
  하기 <번호|id|이름>    실행하고 결과 출력 (놓친 공고는 끝에 `다음`)
  목표                   지금 다음 목표 줄
  계약 <집> [월세|전세|매매] [대출]   집 계약·이사(집이 있으면 이사). `대출`이면 모스은행 최대 대출
  돈 / 갚기 [전부] / 차 [사기|팔기]   3편: 지갑·집·은행·차, 대출 원금 갚기, 차 사고팔기
  증권 / 주식 사기|팔기 <종목> [수량|전부]   4편: 모스증권(게임 시간 시세, 가상 투자 학습용)
  가게 / 가게 열기 <가게> / 가게 입금|인출 <금액> / 가게 폐업   5편: 내 회사(가게 장부, 매일 06시 마감)
  연락처 / 안부 <이름> / 휴일 <코스> [혼자|이름]   6편: 사람 탭(행복·인맥·연락처), 안부, 국밥·독서·해변·산책
  인생 / 앨범 / 은퇴 [확정] / 마지막날   7편: 나이·마지막 날·사진·성적표, 은퇴 검토, 마지막 24시간 보내기
  건너뛰기 <일>          시험용 빠른 길(웹 화면엔 없음): 일반 대기처럼 시간만 보낸다(끝 시각 1시간 전까지)
  귀가                   거처로 가기
  해설 (또는 ?)          상단 [?] 해설자 김새봄의 한마디
  대화 <사람>            장소의 사람과 인사
  지갑 / 기록 / 정산     돈 내역 / 기록 / 지난 30일 정산 보고
  정규직 [진로]          정규직(2편): 내 직장·공고 16개·조건. `지원 <진로>` `이직 <진로>` `승진` `퇴사` `출근`
  단골                   일터별 단골 진행과 보상 장면
  준비 키=값 ...         시험용: 체력·포만·시각 등을 바로 맞춤 (`준비`만 치면 설명)
  끝                     (대화형일 때) 나가기
`보기`/`하기`의 대상: 할일 번호, 공고 id(예: cafe), 행동 id(예: home_rice, sleep, rest, eat_out), 이름 일부(예: 집밥, 잠, 쉬기), `이동 <장소>`, `계약 <집>`, `귀가`."""


# ---------- 저장 ----------

func to_file_dict() -> Dictionary:
	return {"cli_version": 1, "state": s.to_dict() if s != null else {}, "settlements": settlements}


static func from_file(path: String) -> RefCounted:
	var e := new()
	if not FileAccess.file_exists(path):
		return e
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return e
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary and (d as Dictionary).get("state") is Dictionary and not (d["state"] as Dictionary).is_empty():
		e.s = GameState.from_dict(d["state"])
		e.settlements = d.get("settlements", [])
	return e


func save_file(path: String) -> void:
	if s == null:
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("저장 실패: " + path)
		return
	f.store_string(JSON.stringify(to_file_dict(), "  "))


# ---------- 명령 ----------

func exec(line: String) -> Array[String]:
	var toks := PackedStringArray()
	for t: String in line.strip_edges().split(" ", false):
		toks.append(t)
	if toks.is_empty():
		return []
	var cmd := toks[0]
	var args := toks.slice(1)
	match cmd:
		"도움말", "help":
			return _lines(HELP.split("\n"))
		"캐릭터":
			return CliViews.characters()
		"새", "새로":
			return _new(args)
		"끝", "종료", "quit":
			quit_requested = true
			return ["끝."]
	if s == null:
		return ["못 함: 아직 시작하지 않았어. `캐릭터`로 목록을 보고 `새 <id>`로 시작해."]
	match cmd:
		"준비":
			return CliSetup.apply(s, args)
		"상태":
			return CliViews.status(s)
		"할일":
			return CliViews.todo_text(s)
		"공고":
			return CliViews.jobs(s, args)
		"집":
			return CliViews.houses(s, args)
		"이동":
			return _move(args)
		"보기":
			return _look(args)
		"하기":
			return _do(args)
		"목표":
			return _goal(args)
		"계약", "이사":
			return _do(PackedStringArray(["계약"]) + args)
		"돈", "갚기", "차":
			var mr: Dictionary = CliMoney.resolve(s, cmd, args)
			if mr.has("view"):
				return CliMoney.view(s)
			if mr.has("err"):
				return ["못 함: " + str(mr["err"])]
			return run_spec(mr["spec"])
		"증권", "주식":
			var ir: Dictionary = CliInvest.resolve(s, cmd, args)
			if ir.has("view"):
				return CliInvest.view(s)
			if ir.has("err"):
				return ["못 함: " + str(ir["err"])]
			return run_spec(ir["spec"])
		"가게":
			var sr: Dictionary = CliShop.resolve(s, args)
			if sr.has("view"):
				return CliShop.view(s)
			if sr.has("err"):
				return ["못 함: " + str(sr["err"])]
			return run_spec(sr["spec"])
		"연락처", "안부", "휴일":
			var br: Dictionary = CliBond.resolve(cmd, args)
			if br.has("view"):
				return CliBond.view(s)
			if br.has("err"):
				return ["못 함: " + str(br["err"])]
			return run_spec(br["spec"])
		"인생", "앨범", "은퇴", "마지막날", "건너뛰기":
			var lr: Dictionary = CliLife.resolve(cmd, args)
			if lr.has("view"):
				return CliLife.view(s, str(lr["view"]))
			if lr.has("skip"):
				return CliLife.skip(s, int(lr["skip"]))
			if lr.has("err"):
				return ["못 함: " + str(lr["err"])]
			var out7 := run_spec(lr["spec"])
			if not s.ended.is_empty():
				out7.append_array(CliLife.ended(s.ended))
			return out7
		"귀가":
			return _do(PackedStringArray(["귀가"]))
		"해설", "?":
			return _helper()
		"대화":
			return _talk(args)
		"지갑":
			return CliViews.wallet(s)
		"기록", "소식":
			return CliViews.records(s)
		"정산":
			return _settlement(args)
		"이번달", "단골":
			return CliMonth.run(s, args)
		"정규직", "직장":
			return CliCareer.run(s, args)
		"지원", "이직", "승진", "퇴사", "출근":
			return _do(PackedStringArray([cmd]) + args)
	return ["못 함: `%s` 명령을 몰라. `도움말`을 봐." % cmd]


static func _lines(parts: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	for p: String in parts:
		out.append(p)
	return out


func _new(args: PackedStringArray) -> Array[String]:
	if args.is_empty():
		return ["못 함: `새 <id|이름>`처럼 캐릭터를 알려 줘. `캐릭터`로 목록을 봐."]
	var q := " ".join(args)
	var found := ""
	for c: Dictionary in Db.characters():
		if q == str(c["id"]) or q == str(c["name"]):
			found = c["id"]
	if found == "":
		for c: Dictionary in Db.characters():
			if str(c["name"]).contains(q):
				found = c["id"]
	if found == "":
		return ["못 함: `%s` 캐릭터를 찾지 못했어. `캐릭터`로 목록을 봐." % q]
	s = Life.new_state(found)
	settlements = []
	var out: Array[String] = ["[새 인생] 이전 글자 판 저장은 지워졌어."]
	out.append_array(CliViews.status(s))
	out.append("다음: `할일`로 지금 할 수 있는 일을 봐.")
	return out


## 정산 보고가 생겼으면 글로 꺼내고 확인(웹의 [확인]) 처리한다.
func harvest_settlement() -> Array[String]:
	var out: Array[String] = []
	if s == null or s.pending_settlement.is_empty():
		return out
	var r: Dictionary = s.pending_settlement.duplicate(true)
	settlements.append(r)
	s.pending_settlement = {}
	out.append("")
	out.append_array(CliText.settlement(r, s))
	return out


func _settlement(args: PackedStringArray) -> Array[String]:
	if settlements.is_empty():
		return ["아직 정산 보고가 없어. 다음 정산은 %s (30일마다, 지금 %d일 차)." % [Fmt.when(s.next_settle), Fmt.day_of(s.clock)]]
	var out: Array[String] = []
	var from := 0 if (not args.is_empty() and args[0] == "전체") else settlements.size() - 1
	for i in range(from, settlements.size()):
		out.append_array(CliText.settlement(settlements[i], s))
	return out


# ---------- 이름 → 행동 ----------

## 번호·id·이름을 행동 spec으로 바꾼다. 실패하면 {"err": 이유}.
func resolve(args: PackedStringArray) -> Dictionary:
	return _resolve(args)


func _resolve(args: PackedStringArray) -> Dictionary:
	if args.is_empty():
		return {"err": "무엇을 할지 알려 줘. 예: `보기 1`, `보기 cafe`"}
	var toks := args.duplicate()
	var skip := 0
	while toks.size() > 1 and (toks[toks.size() - 1] == "다음" or toks[toks.size() - 1].begins_with("+")):
		var last := toks[toks.size() - 1]
		skip += 1 if last == "다음" else maxi(1, int(last.substr(1)))
		toks.remove_at(toks.size() - 1)
	var q := " ".join(toks)
	if q == "귀가":
		return {"spec": {"t": "home"}}
	if toks[0] == "계약":
		return _resolve_contract(toks.slice(1))
	if ["지원", "이직", "승진", "퇴사", "출근"].has(toks[0]):
		return CliCareer.resolve(s, toks[0], toks.slice(1))
	if toks[0] == "이동":
		return _resolve_move(" ".join(toks.slice(1)))
	if q.is_valid_int():
		var items: Array = CliViews.todo(s)["items"]
		var n := int(q)
		if n < 1 or n > items.size():
			return {"err": "할일 번호 %d가 없어. `할일`로 번호를 다시 봐 (1~%d)." % [n, items.size()]}
		var spec: Dictionary = (items[n - 1]["spec"] as Dictionary).duplicate()
		if skip > 0 and spec.get("t") == "work":
			spec["skip"] = skip
		return {"spec": spec}
	if not Db.job(q).is_empty():
		return {"spec": {"t": "work", "id": q, "skip": skip}}
	if not Db.activity(q).is_empty() and Db.activity(q).get("kind") != "menu":
		return {"spec": {"t": "act", "id": q}}
	# 이름 일부로 찾기: 행동 이름 → 공고 이름 순.
	var hits: Array = []
	for a: Dictionary in Db.file("activities")["list"]:
		if a.get("kind") != "menu" and (str(a["label"]) == q or str(a.get("short", "")) == q):
			hits.append({"spec": {"t": "act", "id": a["id"]}, "name": a["label"]})
	if hits.is_empty():
		for j: Dictionary in Db.jobs():
			var pn: String = Db.place(str(j["place"])).get("name", "")
			if str(j["title"]) == q or "%s · %s" % [pn, j["title"]] == q:
				hits.append({"spec": {"t": "work", "id": j["id"], "skip": skip}, "name": "%s · %s [%s]" % [pn, j["title"], j["id"]]})
	if hits.is_empty():
		for a: Dictionary in Db.file("activities")["list"]:
			if a.get("kind") != "menu" and str(a["label"]).contains(q):
				hits.append({"spec": {"t": "act", "id": a["id"]}, "name": a["label"]})
		for j: Dictionary in Db.jobs():
			var pn2: String = Db.place(str(j["place"])).get("name", "")
			if str(j["title"]).contains(q) or pn2.contains(q):
				hits.append({"spec": {"t": "work", "id": j["id"], "skip": skip}, "name": "%s · %s [%s]" % [pn2, j["title"], j["id"]]})
	if hits.size() == 1:
		return {"spec": hits[0]["spec"]}
	if hits.size() > 1:
		var names := PackedStringArray()
		for h: Dictionary in hits:
			names.append(str(h["name"]))
		return {"err": "`%s`에 맞는 것이 여러 개야: %s. id나 번호로 다시 말해 줘." % [q, ", ".join(names)]}
	return {"err": "`%s`를 찾지 못했어. 번호는 `할일`, 공고 id는 `공고`로 확인해." % q}


func _resolve_contract(args: PackedStringArray) -> Dictionary:
	if args.is_empty():
		return {"err": "`계약 <집id|이름> [월세|전세|매매]`처럼 집을 알려 줘. `집`으로 목록을 봐."}
	var type := ""
	var names := PackedStringArray()
	var lf: Array = CliMoney.take_loan_flag(args)
	args = lf[0]
	for a: String in args:
		if CliViews.type_of(a) != "":
			type = CliViews.type_of(a)
		else:
			names.append(a)
	var h := CliViews.find_house(" ".join(names))
	if h.is_empty():
		return {"err": "`%s` 집을 찾지 못했어. `집`으로 목록을 봐." % " ".join(names)}
	if type == "":
		type = "monthly" if Life.contract_types(h).has("monthly") else Life.goal_type(h)
	if not Life.contract_types(h).has(type):
		return {"err": "%s은 %s 계약이 없어." % [h["name"], Life.type_name(type)]}
	return {"spec": {"t": "contract", "house": h["id"], "type": type, "loan": Bank.loan_limit(h) if bool(lf[1]) else 0}}


func _resolve_move(q: String) -> Dictionary:
	if q == "":
		return {"err": "`이동 <장소 이름 또는 id>`처럼 목적지를 알려 줘. `이동`만 치면 목록이 나와."}
	var places: Array = Db.places().duplicate()
	if s.home.begins_with("house:"):
		places.append(Db.place(s.home))
	for p: Dictionary in places:
		if q == str(p["id"]) or q == str(p["name"]):
			return {"spec": {"t": "move", "to": p["id"]}}
	var hits: Array = []
	for p: Dictionary in places:
		if str(p["name"]).contains(q):
			hits.append(p)
	if hits.size() == 1:
		return {"spec": {"t": "move", "to": hits[0]["id"]}}
	if hits.size() > 1:
		var names := PackedStringArray()
		for p: Dictionary in hits:
			names.append("%s [%s]" % [p["name"], p["id"]])
		return {"err": "`%s`에 맞는 장소가 여러 곳이야: %s" % [q, ", ".join(names)]}
	return {"err": "`%s` 장소를 찾지 못했어. `이동`으로 목록을 봐." % q}


# ---------- 보기·하기 ----------

func _look(args: PackedStringArray) -> Array[String]:
	var r := resolve(args)
	if r.has("err"):
		return ["못 함: " + str(r["err"])]
	var out: Array[String] = []
	out.append_array(CliText.preview(s, Actions.preview(s, r["spec"])))
	return out


func _do(args: PackedStringArray) -> Array[String]:
	var r := resolve(args)
	if r.has("err"):
		return ["못 함: " + str(r["err"])]
	return run_spec(r["spec"])


## spec을 실행해 결과 글을 돌려준다(저장은 부르는 쪽이 한다).
func run_spec(spec: Dictionary) -> Array[String]:
	var p := Actions.preview(s, spec)
	if not p.get("ok", false):
		var out: Array[String] = ["못 함: %s" % str(p.get("title", ""))]
		for why: String in p.get("reasons", []):
			out.append("  이유: " + why)
		return out
	var before := CliText.snapshot(s)
	var res := Actions.execute(s, spec)
	if res.is_empty():
		return ["못 함: 실행되지 않았어."]
	var out2 := CliText.result(s, res, before)
	out2.append_array(harvest_settlement())
	return out2


func _move(args: PackedStringArray) -> Array[String]:
	if args.is_empty():
		return CliViews.moves(s)
	var r := resolve(PackedStringArray(["이동"]) + args)
	if r.has("err"):
		return ["못 함: " + str(r["err"])]
	return run_spec(r["spec"])


## 상단 [?] 해설자와 같은 고르기(HELPER_SCRIPT).
func _helper() -> Array[String]:
	var d := Helper.pick(s)
	return ["[%s · %s] %s" % [d["who"], d["id"], d["line"]]]


## 화면에 [목표로 저장]이 없어졌으니(1~3편 테스트 27, codex e9a6e0f) 지금 목표 줄만 보인다.
func _goal(_args: PackedStringArray) -> Array[String]:
	return ["목표: " + Goal.text(s)]


func _talk(args: PackedStringArray) -> Array[String]:
	var people := PlaceMenu.people_here(s)
	if people.is_empty():
		return ["못 함: 여기엔 대화할 사람이 없어."]
	var pid := ""
	if args.is_empty() and people.size() == 1:
		pid = people[0]
	else:
		var q := " ".join(args)
		for p: String in people:
			if q == p or str(Db.person(p).get("name", "")).contains(q) and q != "":
				pid = p
	if pid == "":
		return ["못 함: 누구와 대화할지 알려 줘. 여기 있는 사람: " + ", ".join(people)]
	var p := Db.person(pid)
	var line := Actions.talk(s, pid)
	return ["[대화] %s · %s" % [p.get("full_name", p.get("name", "")), p.get("about", "")], "  " + line]
