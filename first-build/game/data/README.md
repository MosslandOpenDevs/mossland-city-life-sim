# game/data 안내 (큰 줄기 첫 판, 1가·1나)

수치·대사·화면 글은 모두 여기 JSON에 둔다. 화면 코드에는 숫자와 대사를 쓰지 않는다.
JSON 숫자는 고도에서 실수(float)로 읽힌다. 코드는 `int()`로 바꿔 쓴다. 수치 파일의 `_source` 칸이 출처(기획서 16·17번).

| 폴더 | 파일 | 무엇 |
|---|---|---|
| numbers | start | 시작 값(돈 0, 체력 100, 시티 게이트), 지금 판(`stage` 1b), 판 순서, 이름·나이 기본값 |
| numbers | body | 체력 회복(시간당 4), 잠(방별 체력·스트레스, 8시간 간격), 쓰러짐, 배고픔·스트레스 문턱, 잠잘 때 병 기운 선(스트레스 75·88) |
| numbers | jobs, food | 알바(기본 수입 x 날씨 x 계절, 체력·배고픔·스트레스), 밥(값, 배고픔, 외상 되는 것: 첫날 방을 튼 뒤로는 어디 살든). `stage`가 지금 판보다 뒤면 안 보이고, `never`면 지도·앱에도 없음(물류 상하차). `boss_pick_swap`: 사장님 권유에 노점·카페가 함께 보이면 여름엔 카페 |
| numbers | travel | 구역 사이 칸 수, 탈것(걷기·지하철·택시·차) |
| numbers | bank | 주 집세, 통신비, 외상 갚는 비율(수입의 30%, 최소 1만), 첫 정산 일할 반올림 단위, 신용(시작 600, 다 내면 +10), 정산 모자람을 외상 장부에 적는 방(`ledger_rooms`, 단칸방) |
| numbers | relations | 호감(`like.talk`, `like.meal`), 밥 안내 문턱 |
| numbers | time | 한국 시간, 하루 경계 오전 5시, 정산 월요일·주급 금요일 |
| world | places | 구역(그림, 자를 세로 기준, 서 있는 주민과 그 주민이 서는 때 `resident_after`, 말풍선에 띄울 주민의 대표 일 `resident_job`, 지도 판 위 자리 `map_pos`(0~1), 이곳에서 할 수 있는 것), 지도 선 `map_links`, 그림 경로 |
| world | apps | 휴대폰 판의 앱 칸과 나오는 판(1나: 맛집·일자리). 지도는 아래 바, 알림은 앱 칸 아래 목록. 앱을 열면 훅 `app.<앱>` |
| world | items | 가방 물건(이름, 아이콘, 설명, 쓰는 법 `use: eat`, 배고픔). 대본 효과 `item add <id>`로 들어온다(방 열쇠·붕어빵 봉지는 boss_rent) |
| city | feed, filter, default_state, recorded_states | 공개 상태 주소, 거르기 규칙, 못 읽을 때 기본값, 녹화 신호 |
| script | first_scenes | 대본(원고 `design/script/first-version/scenes.md`를 도구로 옮긴 것, 손으로 고치지 않음) |
| script | speakers, hooks | 화자(이름, 그림, 얼굴 자리), 어느 때 어떤 장면을 틀지(손으로 씀) |
| text | ui_ko, cards_ko | 화면 글(외상 장부·맛집·일자리 쪽 글 포함), 원고 장면을 틀 수 없을 때의 대체 사건 카드(쓰러짐) |
| ui | style, juice | 색(모두 단색, 그라데이션·광택 없음)·글자 크기·여백(디자인 토큰: 위 띠 `top_h`, 오른쪽 줄 `rail_*`, 아래 바 `bottom_h`, 판 `board_*`), 아이콘 바꿔 찾기 `icon_alias`, 손맛 시간·크기 |

아이콘은 `assets/art/icons/<이름>.png`(128x128 투명). 코드는 `UiStyle.icon(이름)`으로 부르고, 이름이 파일과 다르면 `ui/style.json` `icon_alias`가 바꿔 찾는다(예: 밥 단추 `food` -> `meal`, 안개 `weather_foggy` -> `weather_fog`, 알바 `stall` -> `job_stall`). 없으면 글자만 나온다.

## 대본 옮기기

원고를 고친 뒤 MossLandCity 폴더에서 `python -I game/tools/script_convert.py .` → `script/first_scenes.json`.
문장·조건은 원고 칸 그대로다. **원고와 다른 점**(도구가 바꾸는 것)은 하나뿐이다: 알바·밥을 흉내 내는 효과 묶음(`bar stamina -{act.job.stamina}; money +{pay.stall}; count job_stall +1; ...`)을 `act job.stall`로, `money -{price.bread3}; bar hunger ...`를 `act food.bread3`로 바꾼다. 날씨 수입·스트레스·외상 갚기·쓰러짐이 장소 화면 단추와 똑같이 붙게 하려고. 외상으로 먹기(`debt +...`)는 그대로. (화면 이동 두 곳은 2026-12-15부터 원고 효과 칸에 직접 있다.)
`# 1나` 제목 아래 장면은 `part: "1b"`로 적혀, `numbers/start.json`의 `stage`가 1b가 되기 전에는 나오지 않는다.

## 장면 JSON 칸

| 원고 칸 | JSON | 뜻 |
|---|---|---|
| 화면 | `screen` | intro(인트로), place(장소 위 대화), card(사건 카드), phone(휴대폰 안), toast(한 줄 말풍선) |
| 장소(배경) | `place` | 그림 이름(`world/places.json` art). 비면 지금 구역 그림 |
| display | `display` | dialogue, intro(한 장에 한 줄), card(줄을 모아 카드 한 장), phone, toast |
| 가중치 | `weight` | 말풍선 묶음에서 고를 때(최근 본 것은 빼고) |
| 표시 | `mark` | `card_chip`, `card_title`, `card_row`, `count_up`(글의 마지막 빈칸이 0부터 세어 오름: `{balance}`는 돈, `{stamina}`는 수) |
| 그 밖 | `when`, `interval`(once/-/N), `daily_limit`, `lines[].if/do/insert`, `choices[].if/do/next` | 1단계와 같음 |

**효과**(`;`로 이음): `act job.X|food.X|sleep`, `travel 구역 탈것`, `money +N`, `debt +N`, `bar stamina|hunger|stress N`, `like 누구 N`, `flag 이름`, `flag_clear 이름`, `var 이름="글"`, `count 이름 +1|=0`, `ui open name_age|travel:구역`, `ui highlight 이름`(첫 판에서는 무시).

**빈칸·조건 이름**은 원고 0-1번과 같다: `zone`(지금 구역), `stamina`(체력), `player_age`, `{player.name}`, `{balance}`, `{owed}`, `{repaid}`, `last_job`, `last_meal`, `{meal.name}`, `meal_count`, `last_move`, `{rent.room}`(주 집세), `{sleep.stamina}`, `{sleep.gap}`, `{travel.walk.stamina}`, `{travel.subway.fare}`, `{travel.taxi.fare}`, `{act.job.stamina}`, `{pay.*}`, `{price.*}`, `{food.*.hunger}`, `{like.*}`, `{need.hunger_notice}`, `{weather}`, `weather_id`. 한 번도 세지 않은 횟수·var는 0·""으로 본다.
1나 빈칸·조건: `{settle.rent}`·`{settle.phone}`·`{settle.total}`(오늘 정산했으면 그 금액, 아니면 다음 정산 예상), `{settle.days_left}`, `settle_today`, `{credit}`, `away_hours`·`away_settles`·`away_owed`·`{away.settles}`·`{away.total}`(돌아왔을 때 묶음), `{news_1}`·`{news_2}`·`news_1_ok`·`news_2_ok`(도시 신문), `yesterday_job_id`·`yesterday_job_count`·`yesterday_weather_id`, `{collapse.stamina}`, `collapse_reason`.
코드가 켜는 플래그: `day1_roomed`(원고), `first_money`, `collapsed_now`(쓰러짐, 원고 collapse_outside가 끄고 `collapse_count`를 셈), `home_zero`(집에 체력 0으로 도착, 원고 home_zero_sleep이 끔), `chose_meal_<bread|gukbap>`·`meal_on_credit`(밥 행동), `settle_ready`(월요일 정산, 원고 event_first_settle·noti_settle_weekly가 끔), `had_ledger`(정산 모자람이 외상 장부에 적힘).

## 화면 표시(1나)

- `display: phone`(알림 묶음): 장면 줄을 화자와 상관없이 한 번에(최대 8줄), "알림" 칩. 장소 화면에서 이 장면이 훅으로 오면 휴대폰 알림 앱을 열고 그 위에 띄우고, 끝나면 닫는다.
- `display: card`가 장면 전체면(첫 정산서) 대화창 없이 카드만, 선택지가 하나만 보이면 카드 [확인]이 그것을 고른다. `ui/juice.json` `shake_cards`의 카드(쓰러짐)만 흔들린다.
- 시간 흐름은 `core/days.gd`: 지나간 오전 5시마다 하루 초기화, 월요일 정산, 아침 알림. 한 시간 넘게 비웠다 오면 돌아왔을 때 묶음(개발판 시계 넘기기도 같음).
- 홈(2026-12-15 홈 UI 회의 결론): 장소 그림이 화면 전체, 위 띠 두 줄(얼굴·날짜·돈·설정 / 체력·배고픔·스트레스 막대, 막대를 누르면 "나" 판), 오른쪽 줄(휴대폰·오늘), 아래 바 다섯 칸(지도·일·밥·쉬기·가방, 가방은 물건이 생기면). 장면 위에는 장소 칩과 주민 머리 위 금빛 말풍선(대표 일, 누르면 그 일 세부)만.
- **판 하나**(`ui/board.gd`): 모든 창(일·밥·쉬기·가방·지도·휴대폰·오늘·나·지갑·설정)이 같은 틀이다. 제목 줄([‹]·지나온 길·[✕]), 탭(하나면 숨김), 2열 카드(아이콘·이름·둘째 줄 값), 아래 금빛 단추 하나. 깊이 2단, [‹]는 한 단 뒤로, [✕]·어두운 곳·같은 단추 다시 누르기는 닫기. 판 내용은 `core/pages.gd`(`build(쪽, 인자)` -> 설명서 Dictionary), 누름은 모두 `main.run_cmd`, 배치는 `screens/home_frame.gd`.
- 카드 이름은 "무엇"만 2~5자, 수량·값은 둘째 줄(`food.json` `qty`).
- 1나: 일·밥 판의 칸 줄 [여기][다른 곳](다른 구역 카드는 누르면 그 구역을 골라 둔 지도 판), 휴대폰 맛집·일자리 앱(같은 카드, 여기 것은 일·밥 판 세부로, 가까운 차례, `core/pages_away.gd`), 새 날 첫 접속: 아침 묶음 장면(돌아왔을 때, 주간 정산 알림, 아침 소식)은 띄우지 않고 휴대폰 알림에만 접고(`script/hooks.json` `morning_fold`: notice는 줄을 알림 하나로, skip은 효과만) 오늘 카드 하나만 엶, 닫으면 남은 장면(첫 정산서, 사장님)을 이음(`numbers/start.json` `today_auto`, 빈 글자면 끔). 그림 지도(`world/places.json` `map_art`, 구역 자리는 `map_zones` 파일(그림 담당 것)이 먼저, 이름표 높이 `map_label_dy`, 글자 `ui/style.json` `map_label`): 판 틀 없이 위 띠와 아래 바 사이를 가득(넓은 세계 한 장을 `map_scale` 배율로, 상하좌우 끌기, 처음엔 지금 있는 곳 가운데, 확대 없음, [✕]만, `ui/map_screen.gd`; 이름 없는 동네·안 열린 구역은 덮개 없이 누르면 자물쇠가 잠깐, 구름 `map_clouds`가 곧게 흐름), 구역을 누르면 아래 시트(이름·대표 장소, 탈것 알약, 금빛 [이동]), 빈 곳을 누르면 내려감. 이름표 알약, 지금 여기 초록 핀, 집 표시, 이동하면 핀이 길을 따라 0.4초. 첫 지도 안내처럼 판 위에서 대화할 때는 대화창이 위로 가고, 판을 누르면 넘기기(고를 것이 하나면 그것).
- 말풍선(2026-12-16): 화면에 서 있는 주민의 대사는 아래 대화창 대신 머리 위 말풍선(`ui/speech_bubble.gd`). 꼬리가 가리킬 입 자리는 `script/speakers.json`의 `bubble_anchor` [가로, 세로](전신 그림 비율, 없으면 `face` 칸에서 셈). 색·크기는 `ui/style.json` `bubble_bg`·`bubble_line`·`bubble_text`, 글자 `font_sizes.bubble`, 너비 `sizes.bubble_w_pct`. 한 풍선 2줄까지, 넘으면 문장 끝에서 나눠 차례로. 해설·나·그림 없는 화자·휴대폰은 아래 대화창(아래 바 바로 위). 대화 중에도 아래 바는 보이고, 누르면 흐린 채 살짝 흔들리기만(판은 안 엶).
- 모스폰(2026-12-16, `ui/phone_screen.gd`·`ui/phone_parts.gd`, 쪽은 `core/pages_phone.gd`): 판 틀 대신 기기 틀. 앱은 `world/apps.json`(dock true는 아래 고정 줄, art 앱 그림, color 바탕 단색, wallpaper 배경화면), 이름 `text/ui_ko.json` `phone.apps.*`. 소식 앱은 알림을 앱(알림의 `app`, 없으면 모스폰)별로 묶고 같은 글 ×n, 3개 넘으면 접음, 상대 시각(`time.now`·`min_ago`·`hour_ago`·`yesterday`). 새 알림 수는 소식 앱 그림 위 숫자, 소식 앱을 열면 0. 판이 열린 채 안내 대화가 나오면 판(지도·휴대폰)이 대화창 밖으로 줄어든다. 주민을 누르면 장면(`tap.<주민>`) -> 주된 일 세부 -> 머리 위 한마디(그 주민의 말풍선 대본 줄, 괄호로 시작하는 지문 줄은 뺌).

## 훅(`script/hooks.json`)

`start`, `here.<구역>`, `here.any`(돌아왔을 때 -> 첫 정산서·주간 정산 알림 -> 아침 묶음), `toast.place`, `phone.open`, `app.<앱>`, `after.job.<알바>`, `after.food.<메뉴>`, `after.food`, `after.sleep`, `after.travel`, `after.collapse`. 목록에서 들어갈 수 있는 첫 장면 하나를 튼다. 목록 안의 목록은 말풍선 묶음(최근 본 것을 빼고 하나).
- 동네 지도(2026-12-16, 기획 18번, `core/places.gd`·`core/pages_town.gd`·`ui/town_labels.gd`): `world/places.json` 구역의 `town_map`(그림 키) + `places`(id·name·kind·stage·entry·pin·art·actions·needs_flag·resident·hours_note·teaser, 선택 `label: "up"`). 장소 id와 pin은 그림 담당 `assets/art/map/town_spots.json` 그대로. 열림 = 단계가 왔고 needs_flag가 켜졌고 할 것(actions)이 있거나 입구. 할 것이 없는 곳(게시판·찜질방·은행 등 1나 구경)은 대본·판이 생길 때까지 닫힘으로 보인다. [지도]는 지금 동네 지도가 먼저, 세계 지도 시트에 [동네 보기]. 이름표는 겹치지 않게 저절로 엇갈린다(아래 -> 위 -> 좌우). 지금 장소는 저장의 `place`, 동 사이 이동은 입구(주민을 아직 안 만났으면 `arrive_first`)에 선다. [일]·[밥]·[쉬기] 판은 동 전체, 지금 장소 것이 먼저, 다른 장소 것을 하면 그 장소로 옮겨 간다.
