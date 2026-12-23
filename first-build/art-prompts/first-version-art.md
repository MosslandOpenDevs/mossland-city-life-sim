# 첫판(MVP) 그림 27장 (2026-12-15)

- 생성: `sprite-gen gen --provider codex --model gpt-6-luna`, 한 번에 1장, 작업자 2개. 프롬프트 전문은 `generate-first-version-art.py`(앞에 `art-style-webtoon.md`의 고정 문구).
- 구성: 장소 10(세로 1024x1536), 주민 6(투명, 마젠타 크로마), 사건 카드 10(가로 1536x1024), 인트로 1(941x1672). 비율은 프롬프트 문장만으로 맞게 나왔다.
- 채택 이유: 전부 첫 생성 채택. 선 굵기와 셀 채색이 기준 화풍과 같고, 밤은 따뜻한 금빛, 돔 너머 지구, 벚꽃과 담쟁이로 "모스 초록빛 한국 동네"가 일관됨. 사건 카드는 극적인 빛과 감정이 읽힘.
- 주의: 박오마이갓은 과장된 웃음의 캐리커처 쪽이라 다른 인물보다 화풍이 거칠다(캐릭터 성격에는 맞음). 알파 리포터·은행 직원·의사·면접관·박오마이갓의 외모는 기획서에 없어 임의로 정한 가안.
- 주민 표정은 기본 하나뿐(표정 바꾸기는 `art-style-webtoon.md` 5번 방법).
- 게임용은 긴 변 1080px webp 품질 80(`game/assets/art/`). 원본 png는 `아트/원본/`.

## 지하 단칸방 다시 뽑기 (2026-12-15)
- 시작 집이 "붕어빵 가게 밑 지하 단칸방"으로 바뀌어 `room_jjokbang`을 덮어씀(원본 `아트/원본/places/room_basement.png`). 2장 중 A 채택: 천장 곰팡이 얼룩, 배관, 맨전구 하나, 천장 밑 가로 창에 지나가는 사람 발과 돔이 선명, 얇은 요와 이불, 서랍장, 선풍기, 옷걸이. B는 덜 초라하고 창 속 발이 작음.
- 프롬프트: 웹툰풍 고정 문구 + "Vertical 2:3. cramped semi-basement one-room studio under a pastry shop, night. small horizontal window under the ceiling shows alley ground and a passerby's feet, sliver of dome. thin floor mattress, damp-stained old wallpaper, single bare bulb, small fan, plastic drawer unit, clothes hanger rack. poor but tidy and cozy. No people, no text."

## 직업 소품 보강 (2026-12-15, 규칙: 이름표를 가려도 직업이 보여야 함)
- 방법: 기존 인물을 마젠타 배경에 얹어 `--ref`로 넣고 "same person/face/outfit/pose/size, only change: <소품>" 문장. 인물마다 2장 중 얼굴이 원래와 더 가까운 A 채택. 비교는 `테스트/아트/첫판/소품_비교.png`(위 옛 판, 아래 새 판).
- 붕어빵 사장님: 집게 + 김 나는 붕어빵 종이봉투 + 팔 토시 + 무늬 털모자.
- 알파 리포터: 태블릿 대신 핸드 마이크(로고 없음) + 목 기자증 + 이어피스.
- 박오마이갓: 짐벌 휴대폰 셀카 생방송 + 옷깃 핀 마이크(글자·로고·차트 없음). 금시계 유지.
- 은행 직원: 가슴 명찰(글자 없음) + 통장과 펜.
- 면접관: 사원증 목걸이 추가, 서류판 유지. 얼굴 변화 없음.
- NPC 골목: 붕어빵 리어카(틀, 김, 가스통, 비닐 바람막이, 노란 백열등, "붕어빵" 천 간판)를 왼쪽 3분의 1에 또렷하게. 옛 그림은 리어카가 오른쪽 가장자리에 잘려 있었음. 가운데는 비워 둠. B 채택(A는 간판이 나무판).
- 장소 훑어보기(수정 안 함): 편의점, 국밥집, 은행(창구와 번호표 기계)은 일터가 보임. 병원은 로비 접수대뿐이라 "병원"으로 읽히는 소품(십자 표지, 약 카트 등)이 약함. 시티게이트, 시그널 타워는 직업 장소가 아님.

## 사건 카드 3장 다시 그림 (2026-12-16, 회의 마-1)
- 공통 앞문구: 웹툰풍 문구 + `Horizontal 3:2 illustration, no readable text or numbers, no logos.` 모델 gpt-6-luna, codex.
- ev_first_pay: 붕어빵 매대 위 흰 봉투와 지폐, 김 나는 붕어 틀, 겨울 낮, 사람·손 없음. 채택: 돔 너머 눈 덮인 동네가 보여 콜로니 느낌이 있고 주인공이 없다.
- ev_collapse: 누운 사람 눈에서 올려다본 겨울 하늘 + 걱정하는 사장님. `people/boss_bungeoppang.webp`를 --ref로 줘서 같은 사람(눈꽃 털모자, 머스터드 카디건, 갈색 앞치마). 채택: 얼굴 일치, 손 내미는 동작이 걱정을 전한다.
- ev_ledger: 작은 나무 탁자 위 손글씨(줄 낙서) 장부, 영수증, 열쇠 하나, 지하 단칸방 높은 창빛. 채택: 읽히는 글자 없음, 사람 없음.
- 옛 판(정장 남자)은 `아트/원본/옛판/ev_*_20261216_주인공판.png`.
