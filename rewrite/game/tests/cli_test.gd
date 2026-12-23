extends SceneTree
## 글자 판 시험. 실행: 고도 --headless --path game -s res://tests/cli_test.gd
## 글자 판 명령으로 박소미 55만 → 63만(카페) → 사 먹기·무료 이동·집밥, 보기가 상태를 안 바꿈, 저장 후 이어하기, 실행기 세 번 부르기, 해설자, 쓰러짐, 단골, 시뮬 결정성을 본다.

const CliEngine = preload("res://tools/cli_engine.gd")
const CliSim = preload("res://tools/cli_sim.gd")

var passed := 0
var failed := 0
const MAN := 10000


func _init() -> void:
	var dir := ProjectSettings.globalize_path("res://").path_join("../export/cli").simplify_path()
	DirAccess.make_dir_recursive_absolute(dir)
	t_somi_flow()
	t_look_no_change()
	t_errors()
	t_save_resume(dir)
	t_process_resume(dir)
	t_numbers_match_screen()
	t_settlement_text()
	t_helper_text()
	t_collapse_text()
	t_month_text()
	t_money_text()
	t_invest_text()
	t_shop_text()
	t_bond_text()
	t_life_text()
	t_sim(dir)
	print("시험 결과: 통과 %d / 실패 %d" % [passed, failed])
	quit(1 if failed > 0 else 0)


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("실패: " + what)


func eq(a: Variant, b: Variant, what: String) -> void:
	ok(a == b, "%s (받은 값 %s, 기대 %s)" % [what, str(a), str(b)])


func _txt(lines: Array[String]) -> String:
	return "\n".join(lines)


## JSON을 한 번 오간 모양으로 맞춘다(정수와 실수 표기 차이 무시).
func _norm(d: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)))


func _somi() -> Variant:
	var e := CliEngine.new()
	e.exec("새 somi")
	return e


func t_somi_flow() -> void:
	var e: Variant = CliEngine.new()
	var out := _txt(e.exec("새 박소미"))
	ok(out.contains("55만 원"), "새로 시작 출력에 55만 원")
	eq(e.s.cash, 550000, "시작 현금 55만")
	ok(_txt(e.exec("상태")).contains("목표: 첫 방까지 125만 원"), "상태의 목표 줄: 첫 방까지 125만")
	var r := _txt(e.exec("하기 cafe"))
	eq(e.s.cash, 630000, "카페 근무 뒤 63만")
	ok(r.contains("+8만 원") and r.contains("첫 급여") and r.contains("[보상]"), "결과에 +8만 원·첫 급여·보상 장면: " + r)
	ok(r.contains("첫 주문 기억나요"), "일터 기억 대사")
	eq(Fmt.when(e.s.clock), "1일 차 15:00", "근무 끝 15:00")
	ok(_txt(e.exec("하기 사 먹기")).contains("[결과]"), "카페에서는 사 먹기 가능")
	eq(e.s.cash, 625000, "사 먹기 5천")
	e.exec("이동 market")
	ok(_txt(e.exec("하기 사 먹기")).begins_with("못 함"), "중앙시장에선 사 먹기 없음")
	eq(e.s.cash, 625000, "이동은 무료")
	e.exec("귀가")
	e.exec("하기 집밥")
	eq(e.s.cash, 622000, "집밥 3천")
	eq(Fmt.when(e.s.clock), "1일 차 16:40", "카페 15:10 → 시장 15:25 → 숙소 16:10 → 집밥 16:40")


func t_look_no_change() -> void:
	var e: Variant = _somi()
	var before := JSON.stringify(e.s.to_dict())
	for c: String in ["보기 3", "보기 cafe", "보기 집밥", "보기 잠", "보기 쉬기", "보기 이동 park", "보기 계약 h01", "보기 귀가", "공고", "공고 전체", "집", "이동", "할일", "지갑", "단골"]:
		e.exec(c)
	eq(JSON.stringify(e.s.to_dict()), before, "보기·목록 명령 뒤 상태 그대로")
	var look := _txt(e.exec("보기 cafe"))
	ok(look.contains("받을 돈: 8만 원") and look.contains("실행하면:"), "근무 미리보기 내용(확인창과 같음): " + look)


func t_errors() -> void:
	var e: Variant = _somi()
	ok(_txt(e.exec("하기 99")).begins_with("못 함"), "없는 번호는 못 함")
	ok(_txt(e.exec("하기 카페")).contains("여러 개"), "애매한 이름은 알려 줌")
	ok(_txt(e.exec("계약 h01")).contains("현금이"), "돈 모자란 계약은 이유 한 줄")
	eq(e.s.contract.size(), 0, "실패한 계약은 상태 그대로")
	ok(_txt(e.exec("뭐지")).contains("몰라"), "모르는 명령")
	var fresh := CliEngine.new()
	ok(_txt(fresh.exec("상태")).contains("아직 시작하지 않았어"), "시작 전 안내")


func t_save_resume(dir: String) -> void:
	var path := dir.path_join("save_unit_test.json")
	var e: Variant = _somi()
	e.exec("하기 cafe")
	e.save_file(path)
	var e2: Variant = CliEngine.from_file(path)
	eq(_norm(e2.s.to_dict()), _norm(e.s.to_dict()), "저장 후 불러온 상태 같음")
	e2.exec("하기 사 먹기")
	eq(e2.s.cash, 625000, "이어서 사 먹기 62만 5천")
	DirAccess.remove_absolute(path)


## 실행기를 별도 프로세스로 세 번 불러 상태가 이어지는지 본다.
## 명령은 한글이라 인자 대신 파일(--file)로 넘기고, 결과는 last_<이름>.txt(UTF-8)로 읽는다(윈도 콘솔 글자 깨짐을 피함).
func t_process_resume(dir: String) -> void:
	var name := "citest"
	var save := dir.path_join("save_%s.json" % name)
	var cmdf := dir.path_join("cmd_%s.txt" % name)
	var last := dir.path_join("last_%s.txt" % name)
	if FileAccess.file_exists(save):
		DirAccess.remove_absolute(save)
	var base: Array = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "tools/play_cli.gd", "--", "--save", name, "--file", cmdf]
	var outs: Array = []
	for cmds: String in ["새 somi\n하기 cafe", "하기 사 먹기\n상태", "보기 1\n지갑"]:
		var f := FileAccess.open(cmdf, FileAccess.WRITE)
		f.store_string(cmds)
		f.close()
		var o: Array = []
		OS.execute(OS.get_executable_path(), base, o, true)
		outs.append(FileAccess.get_file_as_string(last))
	ok(outs[0].contains("63만 원"), "실행기 첫 호출: 63만")
	ok(outs[1].contains("62만 5,000원"), "실행기 두 번째 호출이 이어서: 62만 5천")
	ok(outs[2].contains("62만 5,000원"), "세 번째 호출도 같은 상태")
	ok(not outs[2].contains("\u001b"), "출력에 색 코드 없음")
	for p: String in [save, cmdf, last]:
		DirAccess.remove_absolute(p)


func t_numbers_match_screen() -> void:
	var e: Variant = _somi()
	var acts := PlaceMenu.bottom_actions(e.s)
	var text := _txt(e.exec("할일"))
	ok(text.contains("[띠]") and text.contains("[목표] 첫 방까지 125만 원") and text.contains("[행동칸]"), "할일이 메인 B 구조(띠·목표·행동칸): " + text)
	ok(not text.contains("추천") and not text.contains("다른 선택"), "추천·다른 선택 없음")
	ok(text.contains("1) 잠 8시간 | 못 함: 20:00부터"), "행동칸 1번은 잠 8시간(첫날 20시부터)")
	ok(text.contains("2) 시간 보내기 | 1시간 · 포만 감소"), "체력이 충분하면 시간 보내기(화면과 같음)")
	ok(text.contains("3) 집밥 | 3,000원 · 30분"), "집밥 3천 30분")
	ok(text.contains("[탭] 지금 · 지도 · 일 ·"), "첫날 탭 3개")
	eq(acts.size(), 3, "숙소 행동칸 3개(화면과 같음)")
	ok(_txt(e.exec("보기 3")).begins_with("[미리보기] 집밥"), "번호 3 = 집밥")
	e.exec("하기 3")
	eq(e.s.cash, 547000, "번호로 실행한 집밥 3천")


func t_settlement_text() -> void:
	var e: Variant = _somi()
	e.exec("하기 cafe")
	e.s.clock = e.s.lodging_until - 1
	var out := _txt(e.exec("하기 집밥"))   # 숙소로 돌아가 집밥을 먹으며 30일 경계를 넘김
	ok(out.contains("30일 정산"), "정산 보고가 결과 뒤에 붙음")
	var st := _txt(e.exec("정산"))
	ok(st.contains("번 돈: 8만 원"), "정산 명령이 번 돈 8만")
	ok(st.contains("사용 가능 현금") and st.contains("반환 예정 보증금: 0원") and st.contains("정산 당시 순자산"), "정산에 현금·반환 예정 보증금·정산 당시 순자산: " + st)
	ok(not st.contains("집의 이점"), "정산에 집의 이점 없음(1~3편 테스트 27): " + st)
	eq(e.s.pending_settlement.size(), 0, "정산 확인 처리")


## 상단 [?] 해설자: 위험 → 최근 사건(같은 시각은 마지막에 생긴 것부터, 2026-12-22 결정) → 마지막 주제 반복.
func t_helper_text() -> void:
	var e: Variant = _somi()
	ok(_txt(e.exec("할일")).contains("[?] 점 있음"), "첫날 [?] 점")
	eq(_txt(e.exec("해설")), "[김새봄 · H1] " + Helper.line("H1"), "처음은 H1")
	ok(not _txt(e.exec("할일")).contains("[?] 점 있음"), "읽으면 점 없음")
	e.exec("하기 cafe")
	var seq := PackedStringArray()
	for i in 4:
		seq.append(_txt(e.exec("해설")).get_slice("·", 1).get_slice("]", 0).strip_edges())
	eq(",".join(seq), "H2,H8,H7,H5", "배고픔 위험 뒤 사건 순서(같은 시각은 최신순)")


## 쓰러짐과 쉬기 한도(글자 판도 같은 core).
func t_collapse_text() -> void:
	var e: Variant = _somi()
	e.exec("준비 체력=57 위치=cafe")
	var out := _txt(e.exec("하기 cafe"))
	ok(out.contains("[쓰러짐]") and e.s.cash == 630000, "체력이 정확히 0이면 일은 끝내고 쓰러짐: " + out)
	eq(Fmt.when(e.s.clock), "2일 차 06:00", "다음 날 06시")
	eq(int(Fmt.stat(e.s.hp)), 30, "체력 30(균형 a0c3310)")
	ok(_txt(e.exec("보기 cafe")).contains("10:00부터"), "쓰러진 뒤 10시 전 근무 막힘")
	e.exec("준비 체력=29")
	e.exec("하기 쉬기")
	eq(int(Fmt.stat(e.s.hp)), 30, "쉬기는 30까지만")
	var hp0: float = e.s.hp
	ok(not _txt(e.exec("하기 쉬기")).begins_with("못 함") and absf(e.s.hp - hp0) < 0.01, "잠 간격 중엔 30부터도 쉬기(회복 0)")


## 3편 돈 명령: 계약 → 차 → 대출 매매 이사 → 갚기 → 돈 보기(웹 [돈] 탭과 같은 core).
func t_money_text() -> void:
	var e: Variant = _somi()
	e.exec("준비 현금=20000000")
	e.exec("계약 h01")
	ok(_txt(e.exec("차 사기")).contains("내 차 뭐닝"), "차 사기 반응 글")
	var mv := _txt(e.exec("이사 h03 매매 대출"))
	ok(mv.contains("대출 승인") and mv.contains("뜰안아파트 이사 완료"), "대출 이사: " + mv)
	ok(_txt(e.exec("갚기")).contains("남은 원금 2,400만 원"), "원금 100만 갚기")
	var v := _txt(e.exec("돈"))
	ok(v.contains("원금 2,400만 원") and v.contains("차: 뭐닝") and v.contains("순자산"), "돈 보기: " + v)
	ok(_txt(e.exec("보기 계약 h03 매매")).contains("지금 사는 집"), "같은 집 이사 막힘")


## 4편 모스증권: 보기, 사기, 팔기, 막힘 이유, 돈 보기의 평가액(게임 시간 기준 값).
func t_invest_text() -> void:
	var e: Variant = _somi()
	var v := _txt(e.exec("증권"))
	ok(v.contains("네이놈") and v.contains("쿠빵") and v.contains("농담") and v.contains("가상 투자 학습용") and v.contains("투자 조언 아님") and v.contains("기준 · 다음"), "증권 보기: " + v)
	var unit := Market.price(e.s, "nongdam")
	var c0: int = e.s.cash
	var b := _txt(e.exec("주식 사기 농담 3"))
	ok(b.contains("농담 3주 샀어"), "주식 사기 글: " + b)
	eq(e.s.cash, c0 - unit * 3, "글자 판 사기 = 한 주 값 x 3")
	ok(_txt(e.exec("돈")).contains("모스증권: 평가액"), "돈 보기에 주식 평가액")
	ok(_txt(e.exec("주식 팔기 농담 5")).contains("많이 팔 수 없어"), "가진 것보다 많이 팔면 이유")
	ok(_txt(e.exec("주식 팔기 농담 전부")).contains("농담 3주 팔았어"), "전부 팔기")
	eq(e.s.cash, c0, "같은 값에 사고팔면 현금 그대로")
	ok(_txt(e.exec("주식 사기 없는회사")).contains("몰라"), "없는 종목")
	var tmp := ProjectSettings.globalize_path("user://")
	var o := {"sim": "invest", "days": "45", "chars": "somi,taeo"}
	var x := "\n".join(CliSim.run(o, tmp))
	var y := "\n".join(CliSim.run(o, tmp))
	ok(x == y and x.contains("4편 시뮬") and x.contains("박소미") and x.contains("고정 100만 원"), "invest 시뮬은 같은 입력에 같은 표")
	ok(x.contains("벗어남 0회"), "일반 회차 등락은 0.15%·0.55%만")
	DirAccess.remove_absolute(tmp.path_join("sim_invest.md"))


## 5편 내 회사: 후보 보기, 개업, 이체, 막힘 이유, 폐업, shop 시뮬 결정성.
func t_shop_text() -> void:
	var e: Variant = _somi()
	e.s.cash = 5000000
	var v := _txt(e.exec("가게"))
	ok(v.contains("모아장 토스트 노점") and v.contains("솔재 동네 카페") and v.contains("온뜰 작은 빵집") and v.contains("가상 가게"), "가게 후보 보기: " + v)
	ok(v.contains("시설비 600만 원") and v.contains("못 함"), "카페는 개업비가 모자라 못 함")
	var o := _txt(e.exec("가게 열기 노점"))
	ok(o.contains("모아장 토스트 노점을 열었다"), "노점 개업 글: " + o)
	eq(e.s.cash, 800000, "개업 뒤 개인 현금 80만")
	ok(_txt(e.exec("가게 열기 카페")).contains("한 번에 한 곳"), "두 번째 가게는 이유")
	ok(_txt(e.exec("가게 인출 200만")).contains("모자라"), "통장보다 많이 꺼내면 이유")
	e.exec("가게 입금 50만")
	eq(Shop.balance(e.s), 1700000, "50만 넣기")
	var g := _txt(e.exec("가게"))
	ok(g.contains("가게 통장 170만 원") and g.contains("다음 마감"), "장부 보기: " + g)
	ok(_txt(e.exec("가게 폐업")).contains("접었다"), "폐업")
	eq(e.s.cash, 300000 + 1700000 + 2400000, "폐업 받은 돈 = 통장 + 처분가(노점 80%)")
	var tmp := ProjectSettings.globalize_path("user://")
	var op := {"sim": "shop", "days": "40", "chars": "narae"}
	var x := "\n".join(CliSim.run(op, tmp))
	var y := "\n".join(CliSim.run(op, tmp))
	ok(x == y and x.contains("5편 시뮬") and x.contains("근무만") and x.contains("+76만 8,000원"), "shop 시뮬은 같은 입력에 같은 표(노점 30회 +76.8만)")
	DirAccess.remove_absolute(tmp.path_join("sim_shop.md"))


## 6편 인연과 휴일: 잠김, 연락처 보기, 안부, 친구와 코스, 막힘 이유, people 시뮬 결정성.
func t_bond_text() -> void:
	var e: Variant = _somi()
	ok(_txt(e.exec("연락처")).contains("아직 잠김"), "단골 전 연락처는 잠김")
	e.s.regulars = {"cafe": e.s.clock}
	var v := _txt(e.exec("연락처"))
	ok(v.contains("서윤서 · " + Bond.stage_name("regular")) and v.contains("시장 국밥") and v.contains("해변 여행") and v.contains("행복 70/100"), "연락처 보기: " + v)
	ok(_txt(e.exec("휴일 국밥 윤서")).contains("이유"), "안부 전에는 같이 못 감")
	ok(_txt(e.exec("안부 윤서")).contains("국밥 먹으러 갈래?"), "안부 첫 답장")
	var g := _txt(e.exec("휴일 국밥 윤서"))
	ok(g.contains("깍두기 두 접시") and g.contains("행복"), "윤서와 국밥: " + g)
	ok(Bond.has_promise(e.s, "yunseo"), "함께한 약속")
	ok(_txt(e.exec("연락처")).contains(Bond.stage_name("promise")), "연락처에 약속 단계")
	ok(_txt(e.exec("휴일 산책")).contains("벤치가 들어왔다"), "혼자 사진 산책")
	var tmp := ProjectSettings.globalize_path("user://")
	var op := {"sim": "people", "days": "40", "chars": "somi"}
	var x := "\n".join(CliSim.run(op, tmp))
	var y := "\n".join(CliSim.run(op, tmp))
	ok(x == y and x.contains("6편 시뮬") and x.contains("근무만") and x.contains("박소미"), "people 시뮬은 같은 입력에 같은 표")
	DirAccess.remove_absolute(tmp.path_join("sim_people.md"))


## 7편: 인생·앨범·은퇴 검토·빠른 길·마지막 날 보내기·결말이 글자 판에도 나오고, life 시뮬은 같은 입력에 같은 표.
func t_life_text() -> void:
	var e: Variant = _somi()
	var v := _txt(e.exec("인생"))
	ok(v.contains("20세") and v.contains("1801일 차 06:00") and v.contains("내 돈으로 산 저녁"), "인생 보기: " + v)
	ok(_txt(e.exec("은퇴")).contains(Ending.ui("retire_title")), "은퇴 검토")
	ok(_txt(e.exec("마지막날")).contains("이유"), "마지막 날이 아니면 보내기 막힘")
	ok(_txt(e.exec("건너뛰기 1799")).contains("시험용 빠른 길"), "빠른 길")
	ok(Ending.last_day(e.s), "빠른 길 뒤 마지막 24시간")
	var g := _txt(e.exec("마지막날"))
	ok(g.contains("여든 번째 생일 아침") and g.contains("성적표") == false and g.contains("총점"), "마지막 날 보내기 → 결말: " + g)
	ok(_txt(e.exec("잠")).contains("끝난 인생") or _txt(e.exec("잠")).contains("못 함"), "끝난 뒤 행동 막힘")
	var r: Variant = _somi()
	var rr := _txt(r.exec("은퇴 확정"))
	ok(rr.contains("20세에 은퇴했다") and rr.contains("마지막 날 가족사진"), "0분 은퇴: " + rr)
	var tmp := ProjectSettings.globalize_path("user://")
	var op := {"sim": "life", "days": "60", "chars": "somi"}
	var x := "\n".join(CliSim.run(op, tmp))
	var y := "\n".join(CliSim.run(op, tmp))
	ok(x == y and x.contains("7편 전 생애") and x.contains("박소미"), "life 시뮬은 같은 입력에 같은 표")
	DirAccess.remove_absolute(tmp.path_join("sim_life.md"))


## 단골 진행과 보상 장면이 글자 판에도 나온다.
func t_month_text() -> void:
	var e: Variant = _somi()
	ok(_txt(e.exec("단골")).contains("아직 일한 곳이 없어"), "근무 전 안내")
	e.exec("하기 cafe")
	ok(_txt(e.exec("단골")).contains("골목 카페 1/5"), "일터 진행 1/5")
	ok(_txt(e.exec("상태")).contains("일터: 골목 카페 1/5"), "상태에 일터 진행")
	e.exec("준비 횟수=cafe:4 체력=100 포만=100 위치=cafe")
	e.s.last_wake = e.s.clock - 1000
	var five := _txt(e.exec("하기 cafe"))
	ok(five.contains("단골"), "5회째 단골 보상: " + five)
	ok(_txt(e.exec("단골")).contains("골목 카페 단골"), "5에서 진행 표시 대신 단골")


func t_sim(dir: String) -> void:
	var o := {"sim": "basic", "days": "30", "chars": "somi,geonu"}
	var tmp := dir.path_join("test_tmp")
	DirAccess.make_dir_recursive_absolute(tmp)
	var a := CliSim.run(o, tmp)
	var b := CliSim.run(o, tmp)
	eq("\n".join(a), "\n".join(b), "시뮬은 같은 입력에 같은 결과")
	var t := "\n".join(a)
	ok(t.contains("박소미") and t.contains("오건우"), "시뮬 표에 두 캐릭터")
	ok(not t.contains("멈춤"), "basic 시뮬이 중간에 멈추지 않음")
	DirAccess.remove_absolute(tmp.path_join("sim_basic.md"))
	# 만료 뒤 재기 시작 조건(균형 a0c3310 뒤 재측정): 벤치 10시간 잠이라 첫 급여 32일 차 13:00(건우만 33일), 막힘 0
	var x := CliSim.run({"sim": "bench", "days": "30", "scenario": "after_expiry"}, tmp)
	var xt := "\n".join(x)
	ok(xt.count("| 32일 차 13:00") == 7 and xt.contains("| 33일 차 17:00") and not xt.contains("멈춤"), "after_expiry 시뮬 첫 급여 32일 차 13:00(7명)·33일(건우)")
	eq(xt.count("| 0회 |"), 8, "8명 모두 막힘 0")
	ok(xt.contains("| 0회 |") and not xt.contains("| 1회 |"), "막힘 0")
	ok(xt.contains("187만 5,000원") and xt.contains("169만 7,000원"), "종료 합계가 나옴(단골 수당 반영: 187만 5천·169만 7천, 전원 168만 이상)")
	DirAccess.remove_absolute(tmp.path_join("sim_bench_after_expiry.md"))
	DirAccess.remove_absolute(tmp)
