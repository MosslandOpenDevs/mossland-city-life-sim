# 큰 줄기 첫 판 대본, 1단계(뼈대): 0원 첫 아침부터 첫 정산까지 (장면)

> 작성: 시나리오 작가, 2026-12-15. 근거: `기획/기획서/16_큰줄기_첫판.md` 2·6·7·9·10·12번, `17_화면_첫판.md` 6번(사건 카드), 디렉터 트집 8가지(같은 날 반영).
> 형식은 `design/script/stage-1/scenes.md`와 같다(표 셋: 머리 1줄, 대사 줄, 선택지). `game/tools/script_convert.py`가 읽는 모양을 지켰다.
> **두 번에 나눠 썼다.** 1가(인트로·이름·나이·NPC 골목과 시티 게이트·알바 3종·밥·잠·첫 돈·휴대폰·지도·알림·말풍선 묶음)가 먼저, 1나(둘째 날 아침, 카페·상하차, 쓰러짐, 첫 월요일 정산, 외상 장부, 돌아왔을 때)가 뒤. 1나는 파일 맨 아래에 이어 붙인다.
> 투자 장면과 일자리·시세·투자 앱 알림은 이번에 없다(그 앱이 아직 없음).

## 0. 읽는 법 (개발 담당용)

### 0-0. 대본 규칙 셋 (2026-12-16 UI 점검 회의 3번 라, 1-4)

1. **선택지가 하나면 선택지로 두지 않는다.** 마지막 줄을 누르면 넘어간다. 그 자리에서 할 일은 `장면 끝 효과`에, 다음 장면이 있으면 선택지 글을 `(탭)`으로 쓴다(단추 없음, 마지막 줄 누름이 그 선택지). 조건이 서로 갈리는 `(탭)` 줄은 여럿 둘 수 있다(한 번에 하나만 보임). 보이는 `(탭)`이 없으면 홈으로. **예외는 사건 카드의 [확인]뿐**이다.
2. **선택지는 행동만 부른다.** 돈·막대·횟수가 바뀌는 일은 효과 `act <행동 id>` 하나로 쓴다. 행동 id는 `game/data/` 데이터 그대로: 일 `act job.stall`·`job.delivery`·`job.conv`·`job.cafe`·`job.dock`, 밥 `act food.bread3`·`food.gukbap`(외상 여부는 규칙이 정함), 가방 물건 `act use.bungeoppang_bag`. 선택지 효과에 `money`, `bar`, `debt`, `count`, `var last_*`를 직접 쓰지 않는다(플래그·호감은 됨). `act` 선택지의 다음 장면은 `after`로 쓴다: 장소 화면 행동 단추와 같은 길로 `after.<행동 id>` 훅이 다음 장면을 고른다.
3. **잠 대사는 밤·아침·불·내일 아침을 말하지 않는다.** 하루 안 시계가 없고 잠은 시간을 넘기지 않는다(16번). 창밖 날씨는 써도 된다. "일어나면"으로 쓴다.
- 덧: 단추 글에 "나가기"를 쓰지 않는다. 결과 장면은 탭으로 닫는다.

### 0-0-1. 이번에 새로 쓴 문법 (개발이 맞춰 주세요)

| 문법 | 뜻 |
|---|---|
| 선택지 글 `(탭)` | 단추 없이 마지막 줄 누름으로 고름(러너에 이미 있음). |
| 다음 장면 `after` | `act` 뒤 `after.<행동 id>` 훅에 맡김(대본 안에서 부른 행동도 홈 단추와 같은 반응: 돈 튀기, 결과 장면 또는 말풍선 하나). |
| 효과 `act use.<물건 id>` | 가방 물건 쓰기(`Acts.use_item`). 지금 `effect_cmd.gd`의 `act`는 `job.`·`food.`·`sleep`만 받음. |
| 조건 `item:<물건 id>` | 가방에 그 물건이 1개 이상. |
| 효과 `ui show phone_button` | 오른쪽 줄 [휴대폰] 단추를 빨간 1과 함께 나타나게 함. 지금 `ui`는 `highlight`·`open`만 받음. 줄 `표시` 칸에 `do:`로 씀. |
| 화면 `시트`, display `sheet` | 장면을 대화창이 아니라 열린 판(탈것 시트) 위 설명 한 줄로. 누름 없음, 실행은 시트 금빛 단추. 시트가 뜰 때 `장면 끝 효과`를 돌림. |
| 표시 `count_down`, 빈칸 `{settle.before}` | 정산서 숫자가 "통장 전 → 후"로 세어 내려감(금빛 아님). `{settle.before}`는 정산 직전 통장. |
| 횟수 이름 `job_<id>`, `meal_<id>` | `acts.gd:42`, `:81`이 이미 세는 이름(`job_stall`, `job_delivery`, `job_conv`, `job_cafe`, `job_dock`, `meal_bread3`, `meal_gukbap`). 결과 장면 조건에 씀. |

칸 뜻과 효과 문법은 `stage-1/scenes.md` 0번과 같다. 달라진 것만 적는다.

- 화면 칸: `인트로`(탭으로 넘김), `장소`(장소 화면 위 대화), `카드`(사건 카드), `폰`(휴대폰 안), `토스트`(장소 화면 위 한 줄 말풍선, 선택지 없음).
- display 칸: `dialogue`(기본), `intro`(시놉시스 장, 지금 쓰는 장면 없음), `card`(사건 카드), `phone`(휴대폰 알림), `toast`(한 줄 말풍선, 선택지 없음).
- 사건 카드(`card`) 줄의 `표시` 칸: `card_chip`(종류 칩), `card_title`(제목), `card_row`(작은 숫자 줄, 정산서), `count_up`(강조 숫자, 금빛, 세어 오름). 사장님 줄은 인용 상자(얼굴 원 + 이름)다. **사건 카드는 첫 판에 5종**(첫 돈, 첫 정산서, 폐업, 쓰러짐, 회귀)뿐이다. 이 원고에는 첫 돈·첫 정산서·쓰러짐 셋이 있고 폐업·회귀는 3·4단계다. 첫 월급·개업은 알림 한 줄로 낸다.
- 기운은 체력으로 바뀌었다: 막대 이름 `stamina`, 빈칸 `{stamina}`, `{act.job.stamina}`. 배고픔 `hunger`, 스트레스 `stress`.
- 알바 결과 장면(`job_result_*`)은 **일 종류마다 처음 한 번만** 나온다(`job_stall<=1` 등). 두 번째부터는 같은 행동을 해도 짧은 말풍선(`bark_*`)과 돈 튀기만. 밥 끝 장면(`meal_done_bread`, `meal_done_gukbap`)도 종류마다 처음 한 번. 결과 장면에 "받은 돈 +…" 줄은 없다(돈은 위 띠와 튀는 숫자가 말한다). 한 묶음 안의 말풍선 셋은 조건이 같으니 **최근 본 것을 빼고 하나**를 고른다(가중치는 모두 같다).
- 알바를 처음 하는 장면은 `boss_meet`의 선택지가 연다(`act job.*`). 그 뒤 알바는 장소 화면의 행동 단추와 일자리 앱으로 한다. 그래서 `job_pick` 장면은 없다.
- 첫 일 결과 장면이 끝나면 `boss_rent`가 저절로 이어진다(NPC 골목에 있을 때. 다른 구역이면 다음에 골목 화면에 들 때 hooks가 튼다).
- 이름 빈칸은 `{player.name} 씨`. 나이 조건 이름은 `player_age`.
- **첫 돈 전 사장님 대사는 3줄까지**(디렉터). 집세 설명은 첫 돈 뒤 `boss_rent`로 옮겼다.
- 글자 수: 대사 한 줄 40자 이내(빈칸은 6자로 셈). 예외는 인트로 첫 장 한 줄(사용자 원문, 약 56자).

### 0-1. 빈칸·조건 이름 (이 원고에서 쓴 것, 개발이 맞춰 주세요)

| 이름 | 뜻 | 비고 |
|---|---|---|
| `{player.name}`, `player_age` | 이름, 나이(20~39) | 16번 2-2 |
| `zone` | 지금 구역 id: `npc_alley`, `city_gate`, `signal_tower`, `agora`, `bridge_gate` | 새 이름 |
| `{balance}`, `{owed}`, `{repaid}` | 잔고, 외상 합, 방금 갚은 외상(모두 "원"으로 끝남) | |
| `last_job` | `stall`, `delivery`, `conv`, `cafe`, `dock` | `dock` = 상하차(새) |
| `last_meal`, `{meal.name}`, `meal_count` | 방금 먹은 밥 id(`bread`, `gukbap`, 그 밖), 그 이름, 먹은 횟수 | 새 이름 |
| `last_move` | `walk`, `subway`, `taxi`, `car` | 새 이름 |
| `{travel.walk.stamina}`, `{travel.subway.fare}`, `{travel.taxi.fare}` | 이동 값 | 5-3 표 |
| `{rent.room}` | 지하 단칸방 **주 집세**("5만 원") | 뜻이 월세에서 주 단위로 바뀜 |
| `{sleep.stamina}`, `{sleep.gap}` | 잠 체력 회복, 다시 잘 때까지("8시간") | 새 이름 |
| `{act.job.stamina}`, `{act.job.hunger}`, `{pay.stall}`, `{pay.delivery}`, `{pay.conv}`, `{pay.cafe}`, `{pay.dock}` | 알바 값 | 1단계 이름에서 `energy`만 `stamina`로 |
| `{price.*}`, `{food.*.hunger}`, `{need.hunger_notice}`, `{like.*}`, `{weather}`, `weather_id` | 1단계와 같음 | |

1나에서 더 쓰는 이름은 1나 머리에 적는다.

### 0-2. 새 플래그 (1가)

| 이름 | 언제 켜지나 |
|---|---|
| `seen_welcome` | 인트로 둘째 장을 누를 때(서류 화면이 열리고, [이주하기] 뒤 `day1_arrive`가 이어짐) |
| `day1_arrived` | 시티 게이트 도착 알림 [가기] |
| `phone_opened` | 휴대폰을 처음 연 안내 끝 |
| `map_seen` | 첫 탈것 시트가 뜰 때(`map_first` 장면 끝 효과) |
| `met_boss`, `day1_roomed` | 붕어빵 첫 만남 끝 |
| `rent_told` | 첫 돈 뒤 사장님 집세 설명 끝 |
| `hunger_hint_seen`, `low_hint_seen`, `food_app_seen` | 해당 한 번짜리 안내 |
| `day1_slept`, `promised_dough` | 첫 잠 |
| `first_repaid` | 외상을 처음 갚음(1단계와 같음) |

### 0-3. 부르는 때 한눈에 (1가)

| 순서 | 장면 | 부르는 때 |
|---|---|---|
| 1 | `day1_welcome`(2장, 둘째 장 누름이 이름·나이 화면을 엶) → [이주하기] → `day1_arrive` | 첫 접속. `day1_papers`·`day1_papers_done`은 없앴다(2026-12-16). 서류 화면 위 한 줄 "이민 서류. 고쳐 써도, 그대로 내도 된다."는 화면 글자(`ui_ko.json`)로 옮겨 주세요 |
| 2 | `map_first`(시트 한 줄) | 도착 알림 탭 → 탈것 시트. 실행은 시트 금빛 [걷기] 하나 |
| 3 | `boss_meet` | 걸어서 NPC 골목에 닿음 |
| 4 | `job_result_stall/delivery/conv` (+ `event_first_money`) | `after.job.*` 훅, 종류마다 첫 회만 |
| 5 | `boss_rent` → (배고프면) `hunger_first` | 첫 일 결과 장면이 끝나면 저절로(골목일 때). 아니면 다음 골목 화면 |
| 6 | `app_food_first`, `gukbap_visit`, `meal`, `meal_done_bread`, `meal_done_gukbap`, `meal_skip` | 맛집 앱 / 국밥집 / 노점 앞 밥. hooks `after.food.bread3` → `meal_done_bread`, `after.food.gukbap` → `meal_done_gukbap`로 바꿔 주세요 |
| 7 | `phone_first_open` | 휴대폰 단추를 처음 누를 때 |
| 8 | `day1_sleep` | 지하 단칸방 [잠자기] 처음 |
| 9 | `bark_*`, `low_stamina_hint` | 같은 행동 두 번째부터(전용 장면이 들어갈 수 없을 때), 체력 20 아래 |

---

## 1. 시작: 인트로(2장), 이름·나이

### 1-1. day1_welcome

대화 **2줄**. 안내원 **모아**(콜로니 이민 안내원, 새 인물)가 밤 배경(intro_night) 위에 크게 서서 다른 대화 장면과 같은 대화창으로 말한다(2026-12-17 디렉터: 글이 그림 가운데 띠 위에 떠 어색하다는 사용자 말에 따라 인트로 띠 모양을 버림). 문구는 16번 2-1의 인트로 그대로(말하는 사람만 해설에서 모아로). 한 줄에 한 번 탭으로 넘긴다. "돈 0원."은 16번대로 둘째 장 머리에 둔다(2026-12-16). 둘째 장을 누르면 바로 이민 서류(이름·나이) 화면이 열리고, 서류의 [이주하기] 한 번 뒤 `day1_arrive`가 이어진다. 이름 칸 "이주민", 나이 25가 미리 채워져 있다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day1_welcome | 장소 | intro_night + bare | dialogue | 모아 | `!flag:seen_welcome` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 모아 | - | 여러분들 모스랜드 시티에 오신 걸 환영합니다. 이곳에서 여러분들은 모스랜드의 세상을 사실 수 있습니다. | | |
| 2 | | 모아 | - | 돈 0원. 그러나 여러분들은 이곳에서 돈을 모아, 멋진 세상에서 다시 시작합시다. | | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | (탭) | | `ui open name_age; flag seen_welcome` | day1_arrive |

옛 `day1_papers`(서류 앞 한 줄)와 `day1_papers_done`(둘째 [이주하기])은 뺐다(회의 라 3, 기획자 2-2 12번). 서류 앞 한 줄 "이민 서류. 고쳐 써도, 그대로 내도 된다."는 서류 화면 제목 아래 글자로 옮긴다(개발).

## 2. 도착, 이동, 붕어빵 사장님

### 2-1. day1_arrive

시티 게이트, 통장 0원. 날씨는 덧칠이 보여 주므로 날씨 줄은 뺐다. "휴대폰이 한 번 울렸다" 줄이 뜨는 순간 [휴대폰] 단추가 빨간 1과 함께 나타난다(2번 줄 `do:`). 3번 줄은 휴대폰 알림 띠 모양이고, 그 줄을 누르면 탈것 시트가 열린다(지도 앱을 거치지 않음).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day1_arrive | 장소 | place_citygate + weather_overlay | dialogue | 해설, 나, 시스템 | `flag:seen_welcome and !flag:day1_arrived` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 시티 게이트. 통장 {balance}. 정말 빈손이다. | | |
| 2 | | 해설 | - | 휴대폰이 한 번 울렸다. | | do:ui show phone_button |
| 3 | | 시스템 | - | {player.name} 씨, NPC 골목 붕어빵 가게 밑 지하 단칸방이 비어 있어요 | | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | (탭) | | `flag day1_arrived; ui open travel:npc_alley` | map_first |

### 2-2. map_first

도착 알림을 누른 직후 열린 탈것 시트 위 한 줄(대화창 아님, 누름 없음). 거리·체력 값은 시트가 이미 보여 주므로 대사로 되풀이하지 않는다. 0원이라 지하철·택시는 잠겨 있고, 실행은 시트의 금빛 [걷기] 하나다(대본 선택지 없음).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| map_first | 시트 | 현재 장소 | sheet | 나 | `flag:day1_arrived and !flag:map_seen` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 지하철도 택시도 돈이 든다. 걷자. | | |

장면 끝 효과: `flag map_seen`.

### 2-3. boss_meet

NPC 골목에 처음 닿았을 때. 노점 앞. **첫 돈 전 사장님 대사는 3줄**: 빈손이구먼 / 나이 갈래 한 줄(16번 2-2 조건) / 날씨에 맞춘 권유. 집세와 이름은 첫 돈 뒤(`boss_rent`). 첫 만남 해설 줄은 뺐다(누름 줄이기, 장소 전환 한 줄이 대신함).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| boss_meet | 장소 | place_npc_alley + weather_overlay | dialogue | 사장님 | `zone==npc_alley and flag:map_seen and !flag:met_boss` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 기본 | 빈손이구먼. | | |
| 2 | | 사장님 | 웃음 | 젊구먼. 몸이 재산이야. | `player_age<=24` | |
| 3 | | 사장님 | 기본 | 딱 일할 나이네. | `player_age>=25 and player_age<=32` | |
| 4 | | 사장님 | 기본 | 늦었다 생각 마. 여기선 다 새로 시작이야. | `player_age>=33` | |
| 5 | | 사장님 | 웃음 | 맑네. 마침 손이 모자라. 반죽 좀 도울래? | `weather_id==clear` | |
| 6 | | 사장님 | 기본 | 흐리네. 마침 손이 모자라. 반죽 좀 도울래? | `weather_id==cloudy` | |
| 7 | | 사장님 | 놀람 | 오로라 뜬 날이네. 반죽 좀 도울래? | `weather_id==aurora` | |
| 8 | | 사장님 | 걱정 | 바람이 거세. 노점은 공쳐. 배달이 대목이야. | `weather_id==storm` | |
| 9 | | 사장님 | 기본 | 안개라 손님이 뜸해. 오늘은 배달이 낫겠다. | `weather_id==foggy` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 노점 돕기 · 예상 {pay.stall} | `weather_id!=storm and weather_id!=foggy` | `flag met_boss; flag day1_roomed; like boss +{like.talk}; flag weather_hint_seen_today; act job.stall` | after |
| 2 | 배달 · 예상 {pay.delivery} | `weather_id==storm or weather_id==foggy` | `flag met_boss; flag day1_roomed; like boss +{like.talk}; flag weather_hint_seen_today; act job.delivery` | after |
| 3 | 먼저 둘러볼게요 | | `flag met_boss; flag day1_roomed` | hub |

### 2-4. phone_first_open

휴대폰 단추를 처음 누를 때. 첫 5분 흐름에는 끼지 않는다(도착 알림이 [가기]로 바로 이어지므로).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| phone_first_open | 폰 | 현재 장소 | dialogue | 시스템, 나 | `!flag:phone_opened` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 휴대폰이에요. 돈과 정보는 여기서 봐요. | | |
| 2 | | 나 | - | 밥이랑 일은 직접 가서 해야지. | | |

장면 끝 효과: `flag phone_opened`.

## 3. 알바 결과와 첫 돈

알바 결과 장면은 **일 종류마다 처음 한 번만**(2026-12-16). 첫 회(`job_count==1`)는 통장 숫자가 올라가는 연출을 사건 카드(`event_first_money`)로 낸다. 카드는 `[삽입]`으로 부른다(16번 12번 "첫 돈", 이 판의 꼭짓점). 알바 3종은 노점 돕기·배달·편의점이다(카페·상하차는 1나). 결과 장면에는 선택지가 없다. 탭으로 닫고, 사장님 집세 이야기를 아직 안 들었으면 `boss_rent`로 저절로 이어진다.

### 3-1. job_result_stall

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_result_stall | 장소 | place_npc_alley | dialogue | 사장님 | `last_job==stall and job_stall<=1` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 붕어빵 틀에 반죽을 붓고, 뒤집고, 또 붓는다. | | |
| 2 | | 사장님 | 놀람 | 어라, 손이 제법 빠르네. | | |
| 3 | | [삽입] | - | event_first_money | `job_count==1` | |
| 5 | | 시스템 | - | 외상 갚음 −{repaid} → 남은 외상 {owed} | `repaid>0 and owed>0` | |
| 6 | | 시스템 | - | 외상 다 갚음 −{repaid} | `repaid>0 and owed==0` | |
| 7 | | 사장님 | 웃음 | 갚았구먼. 장부 쓸 맛이 나네. | `repaid>0 and !flag:first_repaid` | do:flag first_repaid |
| 8 | | 사장님 | 기본 | 맑은 날은 이래야지. 손님이 줄을 섰어. | `weather_id==clear` | |
| 9 | | 사장님 | 놀람 | 오로라 뜬 날이라 그런가, 손님이 몰렸네. | `weather_id==aurora` | |
| 10 | | 사장님 | 걱정 | 이런 날 노점은 파리만 날리지. 고맙다. | `weather_id==storm` | |
| 11 | | 사장님 | 기본 | 안개 낀 날은 손님이 뜸해. 그래도 해냈네. | `weather_id==foggy` | |
| 12 | | 사장님 | 기본 | 흐린 날은 무난하지. 꾸준히 팔렸어. | `weather_id==cloudy` | |

첫 돈 직전 사장님 줄은 `boss_meet`의 3줄과 2번 한 줄뿐이다. 8~12번은 첫 돈 카드 뒤에 나온다(4줄째부터 괜찮다는 디렉터 기준은 첫 돈 전이다). 4번("받은 돈") 줄은 지웠다(줄 번호는 비워 둠).

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | (탭) | `!flag:rent_told` | | boss_rent |

장면 끝 효과: `like boss +{like.talk}`.

### 3-2. job_result_delivery

장소가 정해져 있지 않은 일이라 사장님은 나오지 않고 혼잣말(나)로 쓴다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_result_delivery | 장소 | 현재 장소 | dialogue | 나 | `last_job==delivery and job_delivery<=1` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 배달 가방을 메고 도시를 가로질렀다. | | |
| 2 | | 나 | - | 바람이 장난 아니다. 그래도 팁이 짭짤했다. | `weather_id==storm` | |
| 3 | | 나 | - | 맑아서 주문이 뜸하다. 걷는 시간이 길었다. | `weather_id==clear` | |
| 4 | | 나 | - | 안개 속에서 길을 헤맸지만 주문은 많았다. | `weather_id==foggy` | |
| 5 | | 나 | - | 무난한 하루였다. 주문이 꾸준히 들어왔다. | `weather_id==cloudy` | |
| 6 | | 나 | - | 오로라 뜬 날이라 다들 하늘만 본다. 주문은 보통. | `weather_id==aurora` | |
| 7 | | [삽입] | - | event_first_money | `job_count==1` | |
| 9 | | 시스템 | - | 외상 갚음 −{repaid} → 남은 외상 {owed} | `repaid>0 and owed>0` | |
| 10 | | 시스템 | - | 외상 다 갚음 −{repaid} | `repaid>0 and owed==0` | |
| 11 | | 나 | - | 장부 한 칸이 지워졌다. 묘하게 뿌듯하다. | `repaid>0 and !flag:first_repaid` | do:flag first_repaid |

배경은 일을 누른 자리(현재 장소). 골목에서 처음 배달했으면 `boss_rent`로 이어지고, 다른 구역이면 홈으로(다음 골목 화면에서 hooks가 `boss_rent`를 튼다).

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | (탭) | `!flag:rent_told and zone==npc_alley` | `like boss +{like.talk}` | boss_rent |

### 3-3. job_result_conv

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_result_conv | 장소 | place_convenience | dialogue | 나 | `last_job==conv and job_conv<=1` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 편의점 계산대에 서서 바코드를 찍었다. | | |
| 2 | | 나 | - | 날씨가 어떻든 오늘도 한결같은 하루다. | | |
| 3 | | [삽입] | - | event_first_money | `job_count==1` | |
| 5 | | 시스템 | - | 외상 갚음 −{repaid} → 남은 외상 {owed} | `repaid>0 and owed>0` | |
| 6 | | 시스템 | - | 외상 다 갚음 −{repaid} | `repaid>0 and owed==0` | |
| 7 | | 나 | - | 장부 한 칸이 지워졌다. 묘하게 뿌듯하다. | `repaid>0 and !flag:first_repaid` | do:flag first_repaid |
| 8 | | 나 | - | 이런 날은 날씨 안 타는 자리가 든든하다. | `weather_id==storm or weather_id==foggy` | |
| 9 | | 나 | - | 맑은 날엔 노점이 더 벌었겠지. 그래도 든든하다. | `weather_id==clear` | |
| 10 | | 나 | - | 오로라 구경꾼은 노점으로 갔겠다. 여긴 늘 같다. | `weather_id==aurora` | |
| 11 | | 나 | - | 날씨 안 타는 자리가 든든하긴 하다. | `weather_id==cloudy` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | (탭) | `!flag:rent_told and zone==npc_alley` | | boss_rent |

### 3-4. event_first_money

첫 돈 사건 카드. 평생 한 번. 숫자가 0원부터 세어 올라가고 끝에 금빛 반짝임(12번)은 개발이 입힌다. 인용 상자는 일에 맞춰 한 줄만 나온다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| event_first_money | 카드 | ev_first_pay | card | 사장님 | `job_count==1` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 첫 돈 | | card_chip |
| 2 | | 시스템 | - | 첫 알바비가 들어왔다! | | card_title |
| 3 | | 시스템 | - | 통장 0원 → {balance} | | count_up |
| 4 | | 사장님 | 웃음 | 손 빠르네. 내일도 와. | `last_job==stall or last_job==cafe` | |
| 5 | | 사장님 | 웃음 | (문자) 바람 속에 고생했다. 내일도 와. | `last_job==delivery` | |
| 6 | | 사장님 | 웃음 | (문자) 첫 돈이구먼. 내일도 와. | `last_job==conv` | |

### 3-5. boss_rent

첫 돈 뒤 사장님이 지하 단칸방과 집세를 알려 준다(첫 돈 전에서 옮김). 이름을 부르는 첫 자리다. 첫 정산 안내는 여기서 한 줄. 첫 일 결과 장면이 끝나면 저절로 이어지고(골목일 때), 아니면 다음 골목 화면에서 hooks가 튼다. 첫 줄이 "잠깐, 이름 씨" 식이라 두 길 모두 자연스럽다. 첫 주는 이사 온 날부터 센 만큼만 낸다는 말이 3번 줄에 있다("산 날만큼"은 "사다"로 읽혀 바꿈).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| boss_rent | 장소 | place_npc_alley | dialogue | 사장님 | `job_count>=1 and !flag:rent_told` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 기본 | 잠깐, {player.name} 씨. 가게 밑 지하 단칸방이 비었어. | | |
| 2 | | 사장님 | 기본 | 집세는 일주일에 {rent.room}. 벌어서 내. | | |
| 3 | | 사장님 | 기본 | 첫 정산은 월요일. 첫 주는 이사 온 날부터 센 만큼만. | | |
| 4 | | 사장님 | 기본 | 자, 방 열쇠. 문은 가게 뒤 계단 밑이야. | | do:item add room_key |
| 5 | | 사장님 | 웃음 | 붕어빵 한 봉지도 챙겨 가. 출출할 때 먹어. | | do:item add bungeoppang_bag |

4·5번 줄에서 가방에 방 열쇠(`room_key`)와 붕어빵 봉지(`bungeoppang_bag`)가 들어간다(홈 [가방]). 첫 돈 전 3줄 규칙과 무관한 첫 돈 뒤 자리다. 배가 고프면 `hunger_first`로 이어지고, 아니면 홈으로.

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | (탭) | `!flag:hunger_hint_seen and hunger>={need.hunger_notice}` | | hunger_first |

장면 끝 효과: `flag rent_told; like boss +{like.talk}`.

## 4. 배고픔, 밥, 국밥집, 맛집

### 4-1. hunger_first

배고픔이 알림 선(`{need.hunger_notice}`)을 넘었을 때 한 번(일 횟수가 아니라 배고픔으로, 기획자 2-2 20번). 홈 아래 바의 [밥] 단추를 가리킨다(맛집 앱은 1나). 사장님이 이미 준 봉지가 가방에 있으면 그것부터 먹게 한다(공짜, 또 팔지 않음). `boss_rent`가 이어 부르고, 그때 안 배고팠으면 개발이 `here.npc_alley`(또는 배고픔이 선을 넘는 순간 `toast.place` 뒤)에 걸어 주세요.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| hunger_first | 장소 | place_npc_alley | dialogue | 사장님 | `!flag:hunger_hint_seen and hunger>={need.hunger_notice}` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 배 속에서 꼬르륵 소리가 났다. | | |
| 2 | | 사장님 | 기본 | 아까 준 봉지 먹어. 옆에 국밥집도 있고. | `item:bungeoppang_bag` | |
| 3 | | 사장님 | 기본 | 붕어빵이든 국밥이든 먹고 해. | `!item:bungeoppang_bag and money>={price.bread3}` | |
| 4 | | 사장님 | 걱정 | 돈 없으면 말을 해. 달아 둘게. | `!item:bungeoppang_bag and money<{price.bread3}` | |
| 5 | | 시스템 | - | 배고프면 아래 [밥]을 눌러 보세요 | | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 가방 붕어빵 먹기 | `item:bungeoppang_bag` | `act use.bungeoppang_bag` | after |
| 2 | 붕어빵 사 먹기 | `!item:bungeoppang_bag` | `ui highlight meal` | meal |
| 3 | 국밥집 가 보기 | `money>={price.gukbap}` | | gukbap_visit |
| 4 | 나중에요 | | | hub |

장면 끝 효과: `flag hunger_hint_seen`.

### 4-2. app_food_first

맛집 앱을 처음 열 때. 목록 자체는 데이터다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| app_food_first | 폰 | 현재 장소 | phone | 시스템, 나 | `!flag:food_app_seen` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 맛집 · 지금 있는 곳의 밥집부터 보여 줘요. | | |
| 2 | | 시스템 | - | 값과 배고픔이 줄어드는 만큼이 같이 떠요. | | |
| 3 | | 나 | - | 비싼 집은 먹고 나면 마음도 좀 풀린대. | | |

장면 끝 효과: `flag food_app_seen`.

### 4-3. gukbap_visit

NPC 골목 국밥집. 같은 구역이라 이동 비용은 없다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| gukbap_visit | 장소 | place_gukbap | dialogue | 해설, 나 | `zone==npc_alley` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 국밥집 문을 열자 김이 확 번졌다. | | |
| 2 | | 나 | - | 뜨끈한 거 한 그릇이면 되겠다. | | |
| 3 | | 해설 | - | 뚝배기가 상 위에서 보글보글 끓는다. | `weather_id==storm or weather_id==foggy` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 국밥 · {price.gukbap} | `money>={price.gukbap}` | `act food.gukbap` | after |
| 2 | 다음에 올게요 | | | hub |

### 4-4. meal

노점 앞 밥. 알바를 한 번도 안 했으면(돈이 없으면) 노점 앞 밥 단추가 잠겨 있다. `hunger_first`의 [붕어빵 사 먹기]가 부른다(그 뒤 밥은 홈 [밥] 단추). 사는 장면이라 "쥐여 주다"를 쓰지 않는다. 가방에 받은 봉지가 남아 있으면 그것부터 권한다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| meal | 장소 | place_npc_alley | dialogue | 사장님 | `job_count>=1 and zone==npc_alley and meal_count<=2` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 기본 | 아까 준 봉지부터 먹어. 더 먹고 싶으면 말하고. | `item:bungeoppang_bag` | |
| 2 | | 사장님 | 기본 | 붕어빵 줄까? 세 개에 {price.bread3}. | `!item:bungeoppang_bag and money>={price.bread3}` | |
| 3 | | 사장님 | 기본 | 이런 날은 뜨끈한 국물이지. | `money>={price.bread3} and (weather_id==storm or weather_id==foggy)` | |
| 4 | | 사장님 | 걱정 | 돈 없으면 말을 해. 달아 둘게. | `money<{price.bread3}` | |

돈이 붕어빵 세 개 값보다 적으면 4번 줄과 외상 선택지가 나온다. 외상인지는 규칙(`act food.bread3`)이 정하고, 이자 없이 장부에 더해지며 수입이 들어올 때 먼저 갚는다.

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 가방 붕어빵 먹기 | `item:bungeoppang_bag` | `act use.bungeoppang_bag` | after |
| 2 | 붕어빵 세 개 · {price.bread3} | `money>={price.bread3}` | `like boss +{like.meal}; act food.bread3` | after |
| 3 | 국밥집 가 보기 · {price.gukbap} | `money>={price.gukbap}` | | gukbap_visit |
| 4 | 외상으로 붕어빵 | `money<{price.bread3}` | `like boss +{like.meal}; act food.bread3` | after |
| 5 | 나중에 먹을게요 | | | meal_skip |

### 4-5. meal_done_bread

붕어빵을 처음 사 먹은 뒤 한 번(`after.food.bread3`). 해설이 먼저, 사장님은 먹은 뒤 말로("식기 전에 먹어"는 먹은 뒤라 뺐다). 두 번째부터는 `bark_meal_*`.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| meal_done_bread | 장소 | 현재 장소 | dialogue | 사장님 | `last_meal==bread and meal_bread3<=1` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 따끈한 붕어빵이 속을 데웠다. | | |
| 2 | | 사장님 | 웃음 | 팥 듬뿍 넣었지? 맛있다니 됐다. | | |
| 3 | | 사장님 | 기본 | 장부에 달았어. 벌면 갚아. 이자 없어. | `flag:meal_on_credit` | |

장면 끝 효과: `flag_clear meal_on_credit`.

### 4-6. meal_done_gukbap

국밥을 처음 먹은 뒤 한 번(`after.food.gukbap`). 배경은 국밥집(현재 장소). 골목 노점 그림이 끼지 않게 붕어빵 끝과 나눴다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| meal_done_gukbap | 장소 | 현재 장소 | dialogue | 나 | `last_meal==gukbap and meal_gukbap<=1` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 뜨끈한 국물이 속까지 내려갔다. | | |
| 2 | | 나 | - | 살 것 같다. 배가 든든하다. | | |

### 4-7. meal_skip

노점 앞에서 [나중에 먹을게요]를 골랐을 때. 행동이 없으니 돈·막대는 그대로다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| meal_skip | 장소 | place_npc_alley | dialogue | 사장님 | `zone==npc_alley` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 화남 | 밥은 먹고 다녀! 쓰러지면 집세는 누가 내! | `money>={price.bread3}` | |
| 2 | | 사장님 | 걱정 | 배곯지 마. 돈 없으면 달아 둘 테니 와. | `money<{price.bread3}` | |

옛 `meal_done`의 `chose_meal_*` 지우기는 뺐다. `acts.gd:84-87`이 밥마다 지우고 새로 켠다.

## 5. 체력 경고

### 5-1. low_stamina_hint

체력이 20 아래로 처음 내려갈 때, 상태 바에 한 번만(말풍선). 쓰러짐은 무리해서 일할 때와 스트레스 100에만 생긴다(디렉터).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| low_stamina_hint | 토스트 | 현재 장소 | toast | 시스템 | `stamina<20 and !flag:low_hint_seen` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 무리해서 일하면 쓰러져요. 집은 NPC 골목 | | |

장면 끝 효과: `flag low_hint_seen`.

## 6. 집, 첫 잠

### 6-1. day1_sleep

지하 단칸방 [잠자기]를 처음 누를 때. 체력·스트레스 변화는 규칙이 먼저 처리하고, 이 장면은 그 결과를 보여 준다. "일어나면 반죽 같이 하자" 약속이 여기 있다. 잠은 시간을 넘기지 않으므로 밤·아침·불 이야기를 하지 않는다(0-0 규칙 3).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day1_sleep | 장소 | room_jjokbang | dialogue | 사장님, 나 | `zone==npc_alley and flag:day1_roomed and !flag:day1_slept` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 지하 단칸방. 이불은 얇고, 작은 창으로 지나가는 발만 보인다. | | |
| 2 | | 해설 | - | 창틀 위로 돔 너머 지구가 한 조각 걸려 있다. | | |
| 3 | | 시스템 | - | 체력 +{sleep.stamina} · 다음 잠까지 {sleep.gap} | | |
| 4 | | 해설 | - | 위층 가게에서 사장님 목소리가 내려온다. | | |
| 5 | | 사장님 | 기본 | 푹 자. 일어나면 반죽 같이 하자. | | |
| 6 | | 나 | - | 이 도시에서 누가 나를 기다리는 건 처음이다. | | |
| 7 | | 시스템 | - | 첫 정산은 월요일이에요. 집세 {rent.room} | | |

장면 끝 효과: `flag day1_slept; flag promised_dough; like boss +{like.talk}`.

## 7. 짧은 행동 대사 묶음 (말풍선)

같은 행동을 여러 번 해도 덜 질리게, 한 묶음에 장면 셋을 두고 **최근 본 것을 빼고 하나** 돌린다. 한 장면에 한 줄(알바 끝만 외상 갚음 줄이 더 붙는다). 모두 `toast`, 선택지 없음. 알바 끝·밥 끝은 같은 종류 두 번째부터다: 훅 목록이 전용 결과 장면을 먼저 보고, 그 장면이 들어갈 수 없을 때(종류마다 첫 회가 지남) 말풍선을 고른다. 그래서 말풍선 조건은 횟수 1 이상만 본다.

### 7-1. bark_job_done_a

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_job_done_a | 토스트 | 현재 장소 | toast | 나 | `job_count>=1` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 반죽 냄새가 옷에 뱄다. | `last_job==stall` | |
| 2 | | 나 | - | 오늘도 도시를 한 바퀴 돌았다. | `last_job==delivery` | |
| 3 | | 나 | - | 바코드 소리가 귀에 남았다. | `last_job==conv` | |
| 4 | | 나 | - | 커피 향이 코끝에 남았다. | `last_job==cafe` | |
| 5 | | 나 | - | 어깨가 뻐근하다. 그래도 뿌듯하다. | `last_job==dock` | |
| 6 | | 시스템 | - | 외상 갚음 −{repaid} | `repaid>0` | |

### 7-2. bark_job_done_b

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_job_done_b | 토스트 | 현재 장소 | toast | 나 | `job_count>=1` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 손에 붕어빵 틀 열기가 남았다. | `last_job==stall` | |
| 2 | | 나 | - | 다리가 천근이다. | `last_job==delivery` | |
| 3 | | 나 | - | 오늘도 한결같은 하루다. | `last_job==conv` | |
| 4 | | 나 | - | 컵이 손에 아직 따뜻하다. | `last_job==cafe` | |
| 5 | | 나 | - | 상자 무게가 팔에 남았다. | `last_job==dock` | |
| 6 | | 시스템 | - | 외상 갚음 −{repaid} | `repaid>0` | |

### 7-3. bark_job_done_c

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_job_done_c | 토스트 | 현재 장소 | toast | 나 | `job_count>=1` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 팥 냄새가 따라온다. | `last_job==stall` | |
| 2 | | 나 | - | 골목 지도가 머리에 새겨졌다. | `last_job==delivery` | |
| 3 | | 나 | - | 삑 소리가 아직 귀에서 난다. | `last_job==conv` | |
| 4 | | 나 | - | 라떼 아트가 조금 늘었다. | `last_job==cafe` | |
| 5 | | 나 | - | 허리를 한 번 펴 본다. | `last_job==dock` | |
| 6 | | 시스템 | - | 외상 갚음 −{repaid} | `repaid>0` | |

### 7-4. bark_meal_a

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_meal_a | 토스트 | 현재 장소 | toast | 나 | `meal_count>=1` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 붕어빵이 따끈하다. | `last_meal==bread` | |
| 2 | | 나 | - | 국물이 속까지 내려간다. | `last_meal==gukbap` | |
| 3 | | 나 | - | {meal.name} 한 그릇. 든든하다. | `last_meal!=bread and last_meal!=gukbap` | |

### 7-5. bark_meal_b

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_meal_b | 토스트 | 현재 장소 | toast | 나 | `meal_count>=1` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 팥이 달다. 기분이 풀린다. | `last_meal==bread` | |
| 2 | | 나 | - | 한 그릇 비웠다. 살 것 같다. | `last_meal==gukbap` | |
| 3 | | 나 | - | 잘 먹었다. 다시 걸을 힘이 난다. | `last_meal!=bread and last_meal!=gukbap` | |

### 7-6. bark_meal_c

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_meal_c | 토스트 | 현재 장소 | toast | 나 | `meal_count>=1` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 식기 전에 먹길 잘했다. | `last_meal==bread` | |
| 2 | | 나 | - | 깍두기까지 다 먹었다. | `last_meal==gukbap` | |
| 3 | | 나 | - | 배가 차니 마음도 차분하다. | `last_meal!=bread and last_meal!=gukbap` | |

### 7-7. bark_sleep_a

잠 말풍선은 첫 잠(`day1_sleep`) 뒤부터. 한 묶음은 날씨 줄, 한 묶음은 마지막에 한 일 줄, 한 묶음은 몸 상태 줄이다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_sleep_a | 토스트 | room_jjokbang | toast | 나 | `flag:day1_slept` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 창밖에 바람 소리가 요란하다. 이불이 따뜻하다. | `weather_id==storm` | |
| 2 | | 나 | - | 창밖이 환하다. 눈만 잠깐 붙이자. | `weather_id==clear` | |
| 3 | | 나 | - | 흐린 하늘 아래 이불 속이 제일이다. | `weather_id==cloudy` | |
| 4 | | 나 | - | 안개 낀 창밖이 뿌옇다. 소리도 멀다. | `weather_id==foggy` | |
| 5 | | 나 | - | 창밖에 오로라가 흐른다. 보다 잠들 것 같다. | `weather_id==aurora` | |

### 7-8. bark_sleep_b

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_sleep_b | 토스트 | room_jjokbang | toast | 나, 사장님 | `flag:day1_slept` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 기본 | (위층에서) 푹 자. 반죽은 또 있어. | `last_job==stall` | |
| 2 | | 나 | - | 다리가 천근이다. 좀 눕자. | `last_job==delivery` | |
| 3 | | 나 | - | 바코드 소리가 아직 귀에 남았다. | `last_job==conv` | |
| 4 | | 나 | - | 커피 향이 아직 코끝에 남았다. | `last_job==cafe` | |
| 5 | | 나 | - | 허리가 이불에 녹는다. | `last_job==dock` | |

### 7-9. bark_sleep_c

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_sleep_c | 토스트 | room_jjokbang | toast | 나 | `flag:day1_slept` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 머리가 복잡하다. 일단 눈부터 감자. | `stress>=70` | |
| 2 | | 나 | - | 배가 고파서 잠이 올까. | `stress<70 and hunger>=60` | |
| 3 | | 나 | - | 일어나면 뭘 해 볼까. | `stress<70 and hunger<60` | |

### 7-10. bark_move_a

이동 직후 말풍선(위쪽 "지하철 · −1,500원 · 체력 −3" 한 줄 연출 다음에 나온다).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_move_a | 토스트 | 현재 장소 | toast | 나 | `flag:map_seen` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 걷는 길도 동네 구경이다. | `last_move==walk` | |
| 2 | | 나 | - | 지하철 창밖으로 불빛이 스친다. | `last_move==subway` | |
| 3 | | 나 | - | 택시는 편하다. 요금만 빼고. | `last_move==taxi` | |
| 4 | | 나 | - | 시동 걸고 한 번에 간다. | `last_move==car` | |

### 7-11. bark_move_b

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_move_b | 토스트 | 현재 장소 | toast | 나 | `flag:map_seen` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 다리가 조금 무겁다. | `last_move==walk` | |
| 2 | | 나 | - | 사람 틈에 끼어 서 있었다. | `last_move==subway` | |
| 3 | | 나 | - | 미터기 숫자가 무섭다. | `last_move==taxi` | |
| 4 | | 나 | - | 기름값이 눈에 밟힌다. | `last_move==car` | |

### 7-12. bark_move_c

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| bark_move_c | 토스트 | 현재 장소 | toast | 나 | `flag:map_seen` | 1 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 걷는 만큼 배가 꺼진다. | `last_move==walk` | |
| 2 | | 나 | - | 환승 안내가 귀에 맴돈다. | `last_move==subway` | |
| 3 | | 나 | - | 기사님이 날씨 얘기를 하셨다. | `last_move==taxi` | |
| 4 | | 나 | - | 창문 너머로 동네를 구경한다. | `last_move==car` | |

---

# 1나: 둘째 날 아침, 카페·상하차, 쓰러짐, 첫 월요일 정산, 외상 장부, 돌아왔을 때

1나에서 더 쓰는 이름: `{mood_text}`, `mood_ok`, `{news_1}`, `{news_2}`, `{news_1_src}`, `{news_2_src}`, `news_1_ok`, `news_2_ok`, `yesterday_job_id`, `yesterday_job_count`, `yesterday_weather_id`(1단계와 같음), `settle_today`(오늘이 정산일), `{settle.before}`(정산 직전 통장, 2026-12-16 새 이름), `{settle.rent}`, `{settle.phone}`, `{settle.days_left}`, `{credit}`, `{ledger.share}`("30%"), `collapse_reason`(`overwork` 또는 `stress`), `collapse_count`, `{collapse.stamina}`, `away_hours`, `away_settles`, `away_owed`, `{away.settles}`, `{away.total}`.
새 플래그: `morning_seen`, `boss_remembered`(1단계와 같음), `collapsed_now`(개발이 켜고 장면이 끈다), `home_zero`(집에서 체력 0, 개발이 켜고 장면이 끈다), `settle_ready`(정산 처리 직후 개발이 켠다), `first_settled`, `first_rent_paid`, `settle_boss_seen`, `had_ledger`, `ledger_seen`, `ledger_cleared_seen`.

## 8. 둘째 날 아침

### 8-1. hint_weather_storm

둘째 날부터 `day2_remember`가 부르는 날씨 한마디(d2만). 1단계 `sig_weather_storm`을 옮기고 `{player.name}`으로 바꿨다. 첫날은 `boss_meet`가 날씨 권유를 직접 한다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| hint_weather_storm | 장소 | place_npc_alley + weather_overlay | dialogue | 사장님 | `weather_id==storm and !flag:weather_hint_seen_today` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | d2 | 사장님 | 걱정 | 반죽 약속은 미루자. 바람이 거세. | `flag:promised_dough` | |
| 2 | d2 | 사장님 | 걱정 | 바람이 거세다. 노점은 접고 배달이 낫겠어. | `!flag:promised_dough` | |

장면 끝 효과: `flag weather_hint_seen_today`.

### 8-2. hint_weather_clear

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| hint_weather_clear | 장소 | place_npc_alley + weather_overlay | dialogue | 사장님 | `weather_id==clear and !flag:weather_hint_seen_today` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | d2 | 사장님 | 웃음 | 맑네, {player.name} 씨. 약속대로 반죽 같이 하자. | `flag:promised_dough` | |
| 2 | d2 | 사장님 | 웃음 | 맑네, {player.name} 씨. 노점에 손님 올 날씨야. | `!flag:promised_dough` | |

장면 끝 효과: `flag weather_hint_seen_today`.

### 8-3. hint_weather_fog

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| hint_weather_fog | 장소 | place_npc_alley + weather_overlay | dialogue | 사장님 | `weather_id==foggy and !flag:weather_hint_seen_today` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | d2 | 사장님 | 기본 | 반죽 약속은 미안한데, 안개라 배달이 낫겠어. | `flag:promised_dough` | |
| 2 | d2 | 사장님 | 기본 | 안개가 짙네. 손님은 줄고 배달이 낫겠어. | `!flag:promised_dough` | |

장면 끝 효과: `flag weather_hint_seen_today`.

### 8-4. day2_morning

휴대폰 알림 앱 맨 위 아침 묶음(펼침 화면이 아니다). 정산 줄은 정산일(월요일) 한 줄과 다음 정산까지 남은 날 한 줄. 시세·일자리 줄은 앱이 생기는 2단계에서 더한다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day2_morning | 폰 | room_jjokbang + weather_overlay | phone | 나 | `day>=2 and !flag:morning_seen` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 창밖 날씨: {weather} | | |
| 2 | | 나 | - | 도시 분위기는 "{mood_text}"래. | `mood_ok` | |
| 3 | | 나 | - | 오늘은 도시 소식이 조용하네. | `!mood_ok` | |
| 4 | | 시스템 | - | 진짜 도시 소식 · {news_1} ({news_1_src}) | `news_1_ok` | |
| 5 | | 시스템 | - | 진짜 도시 소식 · {news_2} ({news_2_src}) | `news_2_ok` | |
| 6 | | 시스템 | - | 오늘은 도시 신문이 쉬어요. | `!news_1_ok and !news_2_ok` | |
| 7 | | 시스템 | - | 오늘 정산일 · 집세 −{settle.rent}, 통신비 −{settle.phone} | `settle_today` | |
| 8 | | 시스템 | - | 다음 정산까지 {settle.days_left}일 · 집세 {rent.room} | `!settle_today` | |
| 9 | | 시스템 | - | 외상 장부에 {owed}이 있어요. 이자는 없어요. | `owed>0` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | (탭) 사장님께 가 보기 | `!flag:boss_remembered and yesterday_job_count>=1` | `flag morning_seen` | day2_remember |
| 2 | (탭) 오늘 시작하기 | `flag:boss_remembered or yesterday_job_count==0` | `flag morning_seen` | hub |

옛 효과 `flag_clear weather_hint_seen_today; count job_count_today =0`은 뺐다(선택지가 횟수를 바꾸지 않음). 두 값은 hooks `daily_reset`이 새 날마다 이미 지운다.

### 8-5. day2_remember

어제를 기억하는 사장님. 1단계 장면을 그대로 살리고, 상하차 줄 하나(2번)와 약속 없는 날 줄만 바꿨다. 새 날 첫 노점 방문 때 한 번.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day2_remember | 장소 | place_npc_alley + weather_overlay | dialogue | 사장님 | `day>=2 and flag:morning_seen and !flag:boss_remembered` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 놀람 | 어제 손이 빠르더라. 반죽 감이 있어. | `yesterday_job_id==stall` | |
| 2 | | 사장님 | 걱정 | 어제 상하차 뛰었다며? 허리는 괜찮아? | `yesterday_job_id==dock` | |
| 3 | | 사장님 | 걱정 | 어제 바람 센데 배달 다녔다며? 안 다쳤어? | `yesterday_job_id==delivery and yesterday_weather_id==storm` | |
| 4 | | 사장님 | 기본 | 어제 배달 다녔다며? 다리는 괜찮아? | `yesterday_job_id==delivery and yesterday_weather_id!=storm` | |
| 5 | | 사장님 | 기본 | 어제 편의점이었다며? 날씨 안 타는 자리지. | `yesterday_job_id==conv` | |
| 6 | | 사장님 | 웃음 | 어제 맑은 날 카페 일했다며? 커피 잘 팔렸지? | `yesterday_job_id==cafe and yesterday_weather_id==clear` | |
| 7 | | 사장님 | 기본 | 어제 흐린 날 카페 봤다며? 꾸준했겠구먼. | `yesterday_job_id==cafe and yesterday_weather_id==cloudy` | |
| 8 | | 사장님 | 기본 | 어제 안개 속에서 카페 봤다며? 수고했어. | `yesterday_job_id==cafe and yesterday_weather_id==foggy` | |
| 9 | | 사장님 | 걱정 | 어제 비바람에 카페 지켰다며? 손님 없었지? | `yesterday_job_id==cafe and yesterday_weather_id==storm` | |
| 10 | | 사장님 | 놀람 | 어제 오로라 날 카페 봤다며? 손님 몰렸겠네. | `yesterday_job_id==cafe and yesterday_weather_id==aurora` | |
| 11 | | [삽입] | - | hint_weather_storm#d2 | `weather_id==storm` | |
| 12 | | [삽입] | - | hint_weather_clear#d2 | `weather_id==clear` | |
| 13 | | [삽입] | - | hint_weather_fog#d2 | `weather_id==foggy` | |
| 14 | | 사장님 | 기본 | 흐리네. 약속대로 반죽 같이 하자. | `weather_id==cloudy and flag:promised_dough` | |
| 15 | | 사장님 | 기본 | 흐리네. 오늘은 뭘 할래? | `weather_id==cloudy and !flag:promised_dough` | |
| 16 | | 사장님 | 놀람 | 오로라 뜬 날이네. 약속한 반죽, 같이 하자. | `weather_id==aurora and flag:promised_dough` | |
| 17 | | 사장님 | 놀람 | 오로라 뜬 날이네. 오늘은 뭘 할래? | `weather_id==aurora and !flag:promised_dough` | |

선택지는 **오늘 날씨에 맞는 알바**(맑음·흐림·오로라는 노점 돕기, 폭풍·안개는 배달)와 "다른 일 보기"(장소 화면과 일자리 앱). 여름(6~8월)에는 1번(노점 돕기) 대신 2번(카페)이 나온다(개발이 계절로 거른다).

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 노점 돕기 · 예상 {pay.stall} | `stamina>={act.job.stamina} and (weather_id==clear or weather_id==cloudy or weather_id==aurora)` | `flag boss_remembered; flag_clear promised_dough; flag weather_hint_seen_today; act job.stall` | after |
| 2 | 카페 · 예상 {pay.cafe} | `stamina>={act.job.stamina} and (weather_id==clear or weather_id==cloudy or weather_id==aurora)` | `flag boss_remembered; flag_clear promised_dough; flag weather_hint_seen_today; act job.cafe` | after |
| 3 | 배달 · 예상 {pay.delivery} | `stamina>={act.job.stamina} and (weather_id==storm or weather_id==foggy)` | `flag boss_remembered; flag_clear promised_dough; flag weather_hint_seen_today; act job.delivery` | after |
| 4 | 알겠어요 | | `flag boss_remembered; flag_clear promised_dough; flag weather_hint_seen_today` | hub |

## 9. 카페와 상하차 결과

### 9-1. job_result_cafe

여름(6~8월)에 노점 돕기 대신 나오는 카드의 결과.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_result_cafe | 장소 | 현재 장소 | dialogue | 나, 사장님 | `last_job==cafe and job_cafe<=1` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 에스프레소 기계 앞에서 컵을 날랐다. | | |
| 2 | | 나 | - | 맑은 날이라 아이스 주문이 줄을 이었다. | `weather_id==clear` | |
| 3 | | 나 | - | 흐린 날이라 따뜻한 잔이 꾸준히 나갔다. | `weather_id==cloudy` | |
| 4 | | 나 | - | 안개 낀 창가 자리가 오늘따라 인기였다. | `weather_id==foggy` | |
| 5 | | 나 | - | 비바람에 손님이 뜸했다. 가게가 조용했다. | `weather_id==storm` | |
| 6 | | 나 | - | 오로라 구경하던 손님이 커피를 사 갔다. | `weather_id==aurora` | |
| 7 | | [삽입] | - | event_first_money | `job_count==1` | |
| 9 | | 시스템 | - | 외상 갚음 −{repaid} → 남은 외상 {owed} | `repaid>0 and owed>0` | |
| 10 | | 시스템 | - | 외상 다 갚음 −{repaid} | `repaid>0 and owed==0` | |
| 11 | | 사장님 | 웃음 | 갚았구먼. 장부 쓸 맛이 나네. | `repaid>0 and !flag:first_repaid` | do:flag first_repaid |
| 12 | | 사장님 | 웃음 | 카페 일도 해 봤구먼. 커피 한 잔 얻어먹을까. | | |

8번("받은 돈")과 13번(두 번째 카페, 이제 장면이 안 나옴) 줄은 지웠다.

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | (탭) | `!flag:rent_told and zone==npc_alley` | | boss_rent |

장면 끝 효과: `like boss +{like.talk}`.

### 9-2. job_result_dock

상하차는 브릿지 게이트 첫 방문 뒤에 열린다(첫 돈이 될 수 없어 첫 돈 줄이 없다). 배경 그림이 아직 없어 시티 게이트로 둔다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_result_dock | 장소 | place_citygate | dialogue | 나 | `last_job==dock and job_dock<=1` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 컨테이너 앞에서 상자를 날랐다. | | |
| 2 | | 나 | - | 어깨가 뻐근하다. 그래도 한 번에 제일 세다. | | |
| 4 | | 시스템 | - | 외상 갚음 −{repaid} → 남은 외상 {owed} | `repaid>0 and owed>0` | |
| 5 | | 시스템 | - | 외상 다 갚음 −{repaid} | `repaid>0 and owed==0` | |
| 6 | | 나 | - | 허리가 벌써 걱정이다. | | |

3번("받은 돈") 줄과 선택지([밥 먹으러 가기]/[나가기])를 지웠다. 탭으로 닫는다. hooks에 `after.job.dock`이 아직 없다(개발이 다른 일처럼 [`job_result_dock`, 말풍선 셋]으로 더해 주세요).

## 10. 쓰러짐

쓰러짐은 **무리해서 일할 때(체력이 모자란데 일을 눌렀을 때)와 스트레스 100**에만 생긴다(디렉터). 집으로 가는 길에 체력이 0이 되면 쓰러지지 않고 집에 닿아 그냥 잠든다(10-3).

### 10-1. collapse_outside

개발이 `collapsed_now`와 `collapse_reason`(`overwork` 또는 `stress`)을 켠다. 규칙은 체력 +10, 스트레스 +10, 병 기운 +1이고 한 시간 동안 돈 버는 일을 못 한다. 이 장면은 그것을 말로만 알려 준다. 붕어빵 사장님 동네면 사장님이 나오고, 다른 구역이면 지나던 주민이 눕혀 준다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| collapse_outside | 장소 | ev_collapse | dialogue | 사장님, 나 | `flag:collapsed_now` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 무리하던 다리가 먼저 풀렸다. 눈앞이 하얘졌다. | `collapse_reason==overwork` | |
| 2 | | 해설 | - | 숨이 막히더니 눈앞이 꺼졌다. | `collapse_reason==stress` | |
| 3 | | 해설 | - | … | | |
| 4 | | 해설 | - | 눈을 뜨니 낯선 평상. 붕어빵 냄새가 났다. | `zone==npc_alley` | |
| 5 | | 사장님 | 걱정 | 몸 아끼면서 해. 쓰러지면 일도 못 해. | `zone==npc_alley and collapse_count==0` | |
| 6 | | 사장님 | 걱정 | 또야? 오늘은 몸부터 챙겨. | `zone==npc_alley and collapse_count>=1` | |
| 7 | | 해설 | - | 눈을 뜨니 낯선 벤치. 지나던 주민이 눕혀 줬다. | `zone!=npc_alley` | |
| 8 | | 나 | - | 다음엔 체력부터 보자. | `zone!=npc_alley` | |
| 9 | | 시스템 | - | 체력 +{collapse.stamina} · 한 시간은 돈 버는 일을 못 해요 | | |
| 10 | | 시스템 | - | 마음이 먼저 무너졌어요. 쉬는 곳을 찾아봐요. | `collapse_reason==stress` | |
| 11 | | [삽입] | - | event_collapse | | |

장면 끝 효과: `count collapse_count +1; flag_clear collapsed_now`.

### 10-2. event_collapse

사건 카드. 쓰러짐은 첫 판 카드 5종 중 하나다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| event_collapse | 카드 | ev_collapse | card | 사장님 | `flag:collapsed_now` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 쓰러짐 | | card_chip |
| 2 | | 시스템 | - | 몸이 먼저 멈췄다 | | card_title |
| 3 | | 시스템 | - | 체력 0 → {stamina} | | count_up |
| 4 | | 사장님 | 걱정 | 몸 아끼면서 해. | `zone==npc_alley` | |

### 10-3. home_zero_sleep

집으로 가는 길에 체력이 모자라도 쓰러지지 않는다. 집에 닿아 그냥 잠든다(한 줄 말풍선). 개발이 `home_zero`를 켠다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| home_zero_sleep | 토스트 | room_jjokbang | toast | 해설 | `flag:home_zero` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 단칸방에 닿자마자 다리가 풀렸다. 그대로 잠들었다. | | |

장면 끝 효과: `flag_clear home_zero`.

## 11. 첫 월요일 정산, 외상 장부

첫 정산은 이주한 날부터 일할로 센 값이다(16번 3번). 정산 처리가 끝나면 개발이 `settle_ready`를 켠다. 첫 월급·개업 알림은 3단계 대본에서 쓴다.

### 11-1. event_first_settle

사건 카드 5종 중 둘째(첫 정산서). 그림은 장부와 영수증(`ev_ledger`, 새 키). 주인공은 그리지 않는다(1인칭). 옛 `ev_first_salary`(월급 그림)는 뜻이 반대라 바꿨다. 정산서 숫자는 금빛이 아니고, 통장은 정산 전에서 후로 세어 내려간다(기획자 2-1 6번). 위 띠 돈은 이 카드가 세어 내려간 뒤 함께 바뀐다(개발).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| event_first_settle | 카드 | ev_ledger | card | 사장님 | `flag:settle_ready and !flag:first_settled` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 정산 | | card_chip |
| 2 | | 시스템 | - | 첫 정산서가 나왔다 | | card_title |
| 3 | | 시스템 | - | 집세 −{settle.rent} | | card_row |
| 4 | | 시스템 | - | 통신비 −{settle.phone} | | card_row |
| 5 | | 시스템 | - | 첫 주라 지낸 날만큼만 냈어요 | | card_row |
| 6 | | 시스템 | - | 통장 {settle.before} → {balance} | | count_down |
| 7 | | 시스템 | - | 모자란 {owed}은 외상 장부에 적었어요 | `owed>0` | card_row |
| 8 | | 시스템 | - | 신용 점수 {credit} · 이제부터 보여요 | | card_row |
| 9 | | 사장님 | 기본 | 버텼구먼. 다음 주도 이래만 가. | `owed==0` | |
| 10 | | 사장님 | 기본 | 모자란 건 달아 뒀어. 이자는 없어. | `owed>0` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 확인 | `owed==0` | `flag first_settled; flag_clear settle_ready` | hub |
| 2 | 확인 | `owed>0` | `flag first_settled; flag_clear settle_ready; flag had_ledger` | hub |

### 11-2. settle_boss

월요일 뒤 NPC 골목 노점 앞. 1단계 "월세 정산 대화"를 살렸다("왜 반만 받아요?"는 정착 반값이 없어져 뺐다).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| settle_boss | 장소 | place_npc_alley | dialogue | 사장님 | `flag:first_settled and !flag:settle_boss_seen and zone==npc_alley` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 기본 | 왔구먼, {player.name} 씨. 첫 정산했지? | | |
| 2 | | 사장님 | 기본 | 집세는 일주일에 {rent.room}. 월요일마다 빠져. | | |
| 3 | | 사장님 | 기본 | {balance} 남았네. 빈손은 면했구먼. | `owed==0` | |
| 4 | | 사장님 | 걱정 | 빠듯하네. 이번 주도 벌어야겠다. | `owed>0` | |
| 5 | | 사장님 | 기본 | 단칸방에 사는 동안은 모자라면 달아 둘게. | | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 장부가 뭐예요? | `owed>0 and !flag:ledger_seen` | `flag settle_boss_seen` | ledger_first |
| 2 | 고맙습니다. | | `flag settle_boss_seen; flag first_rent_paid; like boss +{like.talk}` | hub |

### 11-3. ledger_first

외상 장부 장면. 지하 단칸방을 떠나면 이 안전망이 끝난다는 말이 핵심이다(16번 7-3).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| ledger_first | 장소 | place_npc_alley | dialogue | 사장님, 나 | `owed>0 and !flag:ledger_seen` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 기본 | 장부야. 모자란 돈은 여기 적어. | | |
| 2 | | 사장님 | 기본 | 이자는 없어. 신용에도 안 걸려. | | |
| 3 | | 시스템 | - | 버는 돈의 {ledger.share}는 장부부터 갚아요. | | |
| 4 | | 사장님 | 걱정 | 다만 방을 옮기면 못 달아 줘. 알지? | | |
| 5 | | 나 | - | 달아 둔다는 말이 이렇게 든든할 줄이야. | | |

장면 끝 효과: `flag ledger_seen; like boss +{like.talk}`.

### 11-4. ledger_cleared

외상을 모두 갚은 첫 날. 한 번만.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| ledger_cleared | 장소 | place_npc_alley | dialogue | 사장님, 나 | `flag:had_ledger and owed==0 and !flag:ledger_cleared_seen and zone==npc_alley` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 웃음 | 장부에 줄 그었다. 이제 빈손 아니구먼. | | |
| 2 | | 시스템 | - | 외상 장부 0원 | | |
| 3 | | 나 | - | 처음으로 갚을 게 없다. | | |

장면 끝 효과: `flag ledger_cleared_seen`.

### 11-5. noti_settle_weekly

두 번째 월요일부터의 정산 알림(카드가 아니라 알림 한 묶음, 사건 카드는 5종뿐).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| noti_settle_weekly | 폰 | 현재 장소 | phone | 시스템 | `flag:settle_ready and flag:first_settled` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 이번 주 정산 · 집세 −{settle.rent}, 통신비 −{settle.phone} | | |
| 2 | | 시스템 | - | 남은 돈 {balance} | | |
| 3 | | 시스템 | - | 모자란 {owed}은 외상 장부에 적었어요 | `owed>0` | |

장면 끝 효과: `flag_clear settle_ready`.

## 12. 돌아왔을 때

한참 만에 돌아왔을 때 알림 하나로 묶는다(16번 3번 "돌아왔을 때"). 아침 알림보다 먼저 나온다.

### 12-1. welcome_back

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| welcome_back | 폰 | 현재 장소 | phone | 시스템 | `away_hours>=1` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 체력이 {stamina}까지 찼어요. | | |
| 2 | | 시스템 | - | 그동안 정산 {away.settles}번 · −{away.total} | `away_settles>=1` | |
| 3 | | 시스템 | - | 모자란 돈은 외상 장부에 적었어요. | `away_owed>0` | |

"다녀오셨어요"는 자고 깬 뒤에도 떠서 뺐다(일어난 일만 쓴다, 기획자 2-2 15번). [닫기] 선택지는 탭으로 바꿨다.
