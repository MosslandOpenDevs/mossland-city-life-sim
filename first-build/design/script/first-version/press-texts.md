# 누름 카드 글 (장면이 아닌 짧은 글), 첫 판 1가·1나

> 작성: 시나리오 작가, 2026-12-16. 근거: `기획/기획서/19_누름설계.md`([새 대본]·[새 글] 줄, 4번 "대본 작가", 디렉터 결정 5개), `game/data/world/places.json`, `speakers.json`, `numbers/jobs.json`, `numbers/food.json`.
> 장면 원고(`scenes.md`)는 건드리지 않았다. 변환·연결은 개발이 한다.

## 0. 읽는 법 (개발용)

### 0-1. 키 모양

| 키 | 뜻 | 줄 수 | 쓰는 곳 (19번) |
|---|---|---|---|
| `info.town.<구역 id>` | 동네 카드 한 줄 소개 | 5 | T1 |
| `info.place.<장소 id>` | 장소 카드 한 줄 소개 | 14 | H10, T3, T4, C1 |
| `info.job.<일 id>` | 일 카드 한 줄 소개 | 5 | 1-6 |
| `info.food.<밥 id>` | 밥 카드 한 줄 소개 | 9 | 1-7 |
| `bark.now.<화자 id>` | 인물 카드 "요즘 한마디" (여러 줄 중 하나를 고름) | 6명 | 1-10 |
| `hint.press` | 첫 돈 뒤 "눌러 봐" 안내, 한 번 | 2 | 2-6 |
| `ui.*` | 세부 카드 줄 이름표·빈 문구·경고 등 [새 글] | 아래 6번 | 1-1~1-11 |

- 구역 id: `npc_alley`, `city_gate`, `signal_tower`, `agora`, `bridge_gate`. 장소 id: `places.json`의 id 그대로. 일 id: `stall`, `cafe`, `conv`, `delivery`, `dock`. 밥 id: `food.json`의 menus 키 그대로. 화자 id: `speakers.json` 그대로(`boss`, `alpha`, `omg`, `bank`, `doctor`, `interviewer`).
- 한 줄은 화면 두 줄 안(대사는 40자 이내). 소개 글에 숫자·값은 쓰지 않았다(값은 카드 줄이 이미 보여 준다).
- 소개 글에는 돈을 약속하거나 무엇을 사라 권하는 말이 없다. 주민 입에서 "NPC"가 나오지 않는다(장소 이름 "NPC 골목"은 지명이라 소개 글 안에서 다시 쓰지 않았다).

### 0-2. 표 모양 (개발이 맞출 것)

- 소개·`ui` 표: `| 키 | 글 |` 두 칸. 키 한 줄이 글 한 줄이다. 빈칸은 `{...}`(scenes.md 0-1과 같은 표기).
- `bark.now.*` 표: `| 키 | 화자 | 표정 | 글 | 조건 | 우선 | 표시 |`. **같은 키가 여러 줄이다.** 고르는 법: 조건이 맞는 줄만 남기고, `우선` 값이 가장 큰 줄 모음에서, 최근에 본 줄을 빼고 하나(scenes.md 7번과 같은 돌림). 조건이 빈 줄(우선 1)은 늘 맞는 바탕 줄이라 아무 줄도 안 맞을 때 나온다.
- `hint.press` 표: `| 키 | 화자 | 표정 | 글 | 조건 | 효과 |`. 효과는 장면 끝 효과 문법 그대로.

### 0-3. 조건 이름 (새로 쓴 것 표시)

| 조건 | 뜻 | 비고 |
|---|---|---|
| `weather_id==clear/cloudy/foggy/storm/aurora` | 오늘 날씨 | 있음 |
| `stamina<=30`, `hunger>=70`, `stress>=70` | 몸 상태(막대 값). 70은 `body.json`의 높음 선과 같은 값 | `stamina`·`hunger`는 첫판 scenes.md에 있음. `stress`는 새 이름 |
| `owed>0` | 외상 합이 0보다 큼 | scenes.md의 `{owed}`·`repaid>0`와 같은 계열 |
| `flag:press_hint_seen`, `job_count>=1`, `zone==npc_alley` | 안내 한 번, 일 횟수, 지금 구역 | 있음 |

## 1. 동네 한 줄 소개 (`info.town.*`)

| 키 | 글 |
|---|---|
| info.town.npc_alley | 붕어빵 냄새와 국밥 김이 섞이는 사는 동네예요. 여기서 시작해요. |
| info.town.city_gate | 도시에 처음 닿는 역 앞이에요. 사람이 가장 많이 지나가요. |
| info.town.signal_tower | 전광판이 쉬지 않는 높은 건물 동네예요. 도시 소식이 모여요. |
| info.town.agora | 광장을 병원과 노포가 둘러싼 동네예요. 숨 돌리기 좋아요. |
| info.town.bridge_gate | 강변 단지와 중고차가 줄 선 길목이에요. 다리 건너 바람이 불어요. |

## 2. 장소 한 줄 소개 (`info.place.*`, 1가·1나에 열린 곳 14곳)

NPC 골목 8곳, 시티 게이트 6곳. 아직 할 일이 없는 곳(동네 게시판, 역 안내 전광판, 찜질방, 은행 지점)도 열렸을 때 읽히게 썼다.

| 키 | 글 |
|---|---|
| info.place.bungeoppang_stall | 김 나는 틀 앞에 사장님이 서 있어요. 일도 밥도 여기서 해요. |
| info.place.basement_room | 가게 밑 계단 아래 단칸방이에요. 창으로 지나가는 발만 보여요. |
| info.place.gukbap | 뚝배기 김이 끊기지 않는 국밥집이에요. 늘 열려 있어요. |
| info.place.bunsik | 떡볶이 냄비가 늘 끓는 분식집이에요. 가볍게 배를 채워요. |
| info.place.delivery_wait | 헬멧과 가방이 줄 서 있는 곳이에요. 궂은 날 콜이 몰려요. |
| info.place.alley_cafe | 커피 향이 나는 골목 모퉁이예요. 컵 닦는 손이 늘 모자라요. |
| info.place.bus_stop | 다른 동네로 가는 버스가 서요. 탈 때는 탈것 값이 들어요. |
| info.place.notice_board | 동네 소식이 붙는 게시판이에요. 종이가 한 장씩 늘어요. |
| info.place.station_square | 도시로 들어오는 첫 문이에요. 돔 하늘과 지구가 보여요. |
| info.place.convenience | 삑 소리가 쉴 새 없는 24시 가게예요. 일도 도시락도 있어요. |
| info.place.bike_queue | 오토바이가 시동을 걸고 기다리는 줄이에요. 배달 콜을 받아요. |
| info.place.info_board | 오늘 도시 소식이 흘러가는 전광판이에요. 고개만 들면 읽혀요. |
| info.place.jjimjil | 뜨끈한 바닥에서 눈을 붙이는 곳이에요. 집 밖에서도 쉴 수 있어요. |
| info.place.bank | 통장과 외상 장부를 펴 보는 창구예요. 급할 것 없이 물어봐요. |

## 3. 일 한 줄 소개 (`info.job.*`)

`dock`은 첫 판에서 stage never라 안 보이지만, 열 때 쓰도록 미리 써 뒀다.

| 키 | 글 |
|---|---|
| info.job.stall | 반죽 돌리고 봉투 싸기예요. 손님 줄이 곧 일이에요. |
| info.job.cafe | 주문 받고 컵 닦기예요. 날씨를 덜 타는 일이에요. |
| info.job.conv | 계산대를 지키고 진열대를 채워요. 날씨와 상관없이 늘 같아요. |
| info.job.delivery | 골목을 달려 음식을 날라요. 궂은 날 콜이 몰려요. |
| info.job.dock | 상자를 올리고 내려요. 힘든 만큼 몸이 먼저 알아요. |

## 4. 밥 한 줄 소개 (`info.food.*`)

`gisa`는 stage never(엔진 룸을 열 때까지), 미리 써 둔 줄이다.

| 키 | 글 |
|---|---|
| info.food.bread3 | 팥 든 붕어빵 세 개예요. 출출할 때 가볍게 먹어요. |
| info.food.gukbap | 뜨끈한 국물에 밥 한 그릇이에요. 속이 든든해져요. |
| info.food.bunsik | 떡볶이에 튀김이에요. 가볍게 배를 채워요. |
| info.food.dosirak | 편의점 도시락이에요. 급할 때 가장 빨라요. |
| info.food.baekban | 직장인들이 줄 서는 정식 한 상이에요. |
| info.food.gogi | 불판 앞에 둘러앉는 한 상이에요. 먹고 나면 마음이 풀려요. |
| info.food.kalguksu | 면을 바로 뽑는 노포 칼국수예요. 속이 따뜻해져요. |
| info.food.brunch | 강변에서 먹는 브런치 한 접시예요. 조금 느긋해져요. |
| info.food.gisa | 제육에 반찬이 가득한 기사식당 백반이에요. |

## 5. 주민 "요즘 한마디" (`bark.now.*`)

인물 카드의 한 줄. 사장님은 19번이 3~5줄이라 5줄, 나머지는 3줄. 알파 리포터는 시그널 타워 주민, 박오마이갓은 허세와 자랑만(행동을 시키는 말 없음, 모든 줄에 "이해관계 있음" 표시), 의사는 일반적인 쉬는 말만.

### 5-1. 붕어빵 사장님

| 키 | 화자 | 표정 | 글 | 조건 | 우선 | 표시 |
|---|---|---|---|---|---|---|
| bark.now.boss | 사장님 | 기본 | 날 추우면 손님이 두 배야. | | 1 | |
| bark.now.boss | 사장님 | 걱정 | 바람 불면 틀이 식어. 오늘은 배달이 낫겠다. | `weather_id==storm` | 2 | |
| bark.now.boss | 사장님 | 걱정 | 얼굴이 하얘. 일단 자고 와. 틀은 내가 지킬게. | `stamina<=30` | 3 | |
| bark.now.boss | 사장님 | 기본 | 배에서 소리 나네. 한 봉지 먹고 해. | `hunger>=70` | 3 | |
| bark.now.boss | 사장님 | 웃음 | 장부는 서두르지 마. 이자 없으니까. | `owed>0` | 2 | |

### 5-2. 알파 리포터

| 키 | 화자 | 표정 | 글 | 조건 | 우선 | 표시 |
|---|---|---|---|---|---|---|
| bark.now.alpha | 알파 | 기본 | 알파 리포터입니다. 오늘 도시 분위기부터 전해 드립니다. | | 1 | |
| bark.now.alpha | 알파 | 기본 | 타워 앞은 바람이 강합니다. 그래도 방송은 계속합니다. | `weather_id==storm` | 2 | |
| bark.now.alpha | 알파 | 걱정 | 표정이 굳으셨네요. 속보보다 쉬는 게 먼저입니다. | `stress>=70` | 3 | |

### 5-3. 박오마이갓

| 키 | 화자 | 표정 | 글 | 조건 | 우선 | 표시 |
|---|---|---|---|---|---|---|
| bark.now.omg | 오마이갓 | 웃음 | 내 말은 걸러서 들어. 난 이해관계 있는 사람이니까. | | 1 | interest |
| bark.now.omg | 오마이갓 | 놀람 | 오로라 뜬 날은 화면이 알아서 예뻐. 난 가만히 있어도 돼. | `weather_id==aurora` | 2 | interest |
| bark.now.omg | 오마이갓 | 기본 | 스트레스? 난 방송하면 풀려. 너는 자는 게 낫겠다. | `stress>=70` | 3 | interest |

### 5-4. 은행 직원

| 키 | 화자 | 표정 | 글 | 조건 | 우선 | 표시 |
|---|---|---|---|---|---|---|
| bark.now.bank | 은행 직원 | 기본 | 통장도 장부도 여기서 펴 볼 수 있어요. 급할 것 없어요. | | 1 | |
| bark.now.bank | 은행 직원 | 기본 | 외상은 이자가 없어요. 돈이 들어올 때 먼저 빠질 뿐이에요. | `owed>0` | 2 | |
| bark.now.bank | 은행 직원 | 걱정 | 창구 앞에서 졸지 마세요. 의자는 앉으라고 있는 거예요. | `stamina<=30` | 3 | |

### 5-5. 의사

| 키 | 화자 | 표정 | 글 | 조건 | 우선 | 표시 |
|---|---|---|---|---|---|---|
| bark.now.doctor | 의사 | 기본 | 병원은 아플 때 오는 곳이에요. 안 아프면 그게 제일이죠. | | 1 | |
| bark.now.doctor | 의사 | 걱정 | 스트레스가 쌓이면 몸이 먼저 말해요. 잠부터 주무세요. | `stress>=70` | 3 | |
| bark.now.doctor | 의사 | 걱정 | 다리가 풀려 보여요. 앉아서 물 한 잔 드세요. | `stamina<=30` | 3 | |

### 5-6. 면접관

| 키 | 화자 | 표정 | 글 | 조건 | 우선 | 표시 |
|---|---|---|---|---|---|---|
| bark.now.interviewer | 면접관 | 기본 | 사원증 하나에 사연이 하나씩이에요. 천천히 들어요. | | 1 | |
| bark.now.interviewer | 면접관 | 기본 | 폭풍 속에 오셨네요. 이력서가 젖지 않았길 바라요. | `weather_id==storm` | 2 | |
| bark.now.interviewer | 면접관 | 걱정 | 아침은 거르지 마세요. 배고프면 말이 꼬여요. | `hunger>=70` | 3 | |

## 6. 첫 돈 뒤 "눌러 봐" 안내 (`hint.press`)

첫 돈 사건 카드를 닫은 뒤 한 번만. 사장님이 골목에 있으면 말풍선, 다른 구역이면 문자(3-4번 사건 카드와 같은 구분). 누름 수(첫 돈까지 10번)는 늘지 않는다(안내는 첫 돈 뒤).

| 키 | 화자 | 표정 | 글 | 조건 | 효과 |
|---|---|---|---|---|---|
| hint.press | 사장님 | 웃음 | 숫자든 뭐든 눌러 봐. 다 알려 줄 테니. | `job_count>=1 and !flag:press_hint_seen and zone==npc_alley` | `flag press_hint_seen` |
| hint.press | 사장님 | 웃음 | (문자) 숫자든 뭐든 눌러 봐. 다 알려 줄 테니. | `job_count>=1 and !flag:press_hint_seen and zone!=npc_alley` | `flag press_hint_seen` |

## 7. 세부 카드 줄 이름표·문구 (`ui.*`, [새 글])

`text/ui_ko.json`에 더할 글이다. 빈칸 `{...}`는 개발이 값으로 채운다(돈은 늘 "원"으로 끝남, scenes.md 0-2).

### 7-1. 통장·외상·정산 (H1~H3, H9, H16)

| 키 | 글 |
|---|---|
| ui.card.wallet_title | 통장 {balance} |
| ui.card.wallet_note | 게임 속 가상의 돈이에요 |
| ui.card.today_in | 오늘 들어온 돈 |
| ui.card.today_out | 오늘 나간 돈 |
| ui.card.recent | 최근 기록 |
| ui.card.debt_note | 이자 없음 · 사장님이 달아 둔 돈 |
| ui.card.debt_rule | 돈이 들어오면 {repay_pct}씩(최소 {repay_min}) 먼저 갚아요 |
| ui.card.debt_credit | 신용에는 영향이 없어요 |
| ui.card.settle_when | 매주 월요일 오전 5시에 정산해요 |
| ui.card.settle_ok | 지금 통장으로 낼 수 있어요 |
| ui.card.settle_short | 모자람 {short} |
| ui.card.settle_short_note | 모자라면 사장님 외상 장부에 적어 둬요 |
| ui.card.settle_credit | 다 내면 신용이 올라가요 |

### 7-2. 오늘·일지·인물 (H6, H20, 1-10)

| 키 | 글 |
|---|---|
| ui.card.today_note | 하루는 오전 5시에 바뀌어요 |
| ui.journal_empty | 아직 오늘 한 일이 없어요 |
| ui.card.person_job | 하는 일 |
| ui.card.person_first_met | 처음 만난 날 |
| ui.card.person_together | 같이 한 일 |
| ui.card.person_debt | 외상 장부 |
| ui.card.person_now | 요즘 한마디 |
| ui.card.person_none | 같이 한 일이 아직 없어요 |

### 7-3. 일·밥·쉬기 카드 (1-6~1-8)

| 키 | 글 |
|---|---|
| ui.card.visit_count | 이 집에 온 날 |
| ui.card.visit_nth | {n}번째 |
| ui.card.bonus_none | 덤 없음 |
| ui.card.bonus_daily | 하루 한 번 |
| ui.card.here_free | 여기 · 공짜 |
| ui.card.sleep_ready | 지금 잘 수 있어요 |
| ui.card.sleep_wait | {t} 뒤에 잘 수 있어요 |
| ui.card.sleep_tired | 지쳐서 회복이 줄어요 |
| ui.card.collapse_warn | 하면 쓰러져요 |
| ui.collapse_confirm | 한 번 더 누르면 쓰러져요 |
| ui.card.storm_accident | 폭풍엔 가끔 사고가 나서 일당이 줄어요 |
| ui.card.by_weather | 날씨마다 일당이 달라요 |

### 7-4. 날씨·소식·결과 펼침 (H7, H14, R1~R3)

| 키 | 글 |
|---|---|
| ui.card.weather_from | 오늘 날씨는 도시 신호에서 받았어요 |
| ui.card.weather_none | 영향 없음 |
| ui.card.news_source | 출처 · city.moss.land 공개 상태 |
| ui.card.signal_late | 신호가 늦어요 · 마지막으로 받은 때 {h}시간 전 |
| ui.result.debt_part | 그중 {repaid}은 외상을 갚았어요 |
| ui.result.tired_pay | 지쳐서 일당이 줄었어요 |
| ui.result.hunger_note | 배고픔이 높으면 행동마다 스트레스가 붙어요 |
| ui.result.stress_note | 스트레스가 높으면 일당과 잠 회복이 줄어요 |
| ui.result.full_in | 체력이 가득 차려면 {t} 걸려요 |

### 7-5. 닫힌 곳·열기 칸 둘째 줄 (T6, H19)

`ui_ko.json`에 이미 있는 "아직 문을 안 열었어요"(`closed`), "아직 길이 없어요"(`map_locked`), "아직 빈 가방이에요"(`bag_empty`)는 다시 쓰지 않았다.

| 키 | 글 |
|---|---|
| ui.phone_news | 새 소식 {n} |
| ui.next_sleep | 다음 잠까지 {t} |
| ui.next_sleep_ready | 지금 잘 수 있어요 |
| ui.card.here_now | 지금 여기 |
| ui.card.see_on_map | 동네 지도에서 보기 |
| ui.card.go_there | 그곳으로 가기 |
| ui.card.talk | 말 걸기 |

## 8. 개발이 알아 둘 것

1. 소개 글과 `ui` 글은 값(돈·체력)을 쓰지 않았다. 값이 바뀌어도 글을 다시 쓰지 않아도 된다.
2. `bark.now.*`의 조건 `stress>=70`은 새 이름이다. 막대 값(`state`)에서 바로 읽으면 된다.
3. 박오마이갓 줄은 모두 `interest` 표시를 단다(이름 옆 "이해관계 있음").
4. `hint.press`는 첫 돈 사건 카드(`event_first_money`)를 닫은 뒤 걸면 된다. 한 번만(`press_hint_seen`).
5. 주민 소속 확인: 알파는 시그널 타워, 은행 직원은 은행 지점(시티 게이트). 의사·면접관은 `places.json`에 놓인 장소가 아직 없어 인물 카드를 열 곳이 생길 때까지 대기한다.
