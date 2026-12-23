# 1단계 대본: 0원 첫 아침 (장면)

> 작성: 시나리오 작가, 2026-12-15. 검토 결정 반영판(디렉터·금융 감수 18개 항목). 대상: `기획/기획서/12_단계계획.md` 2번(첫날·둘째 날). 형식: `10_화면과_대화.md` 3-1.
> 신호 조건 대본 5개는 `signal-script.md`. 이 문서의 `[삽입]` 줄이 그것을 부른다.
> 금융 감수 대상 장면은 맨 아래 4번. 2단계로 넘긴 것은 5번.

## 0. 읽는 법 (개발 담당용)

장면마다 표 셋이다: **머리 1줄 / 대사 줄 / 선택지**. 효과와 다음 장면은 선택지 표(또는 장면 끝 효과 줄)에 있다.

### 0-1. 칸 설명

| 칸 | 뜻 |
|---|---|
| 장소(배경) | 배경 그림 이름. 1단계 배경은 `bg_city_gate`(하늘에 돔과 지구), `bg_room_window`, `bg_signal_tower` 셋. 날씨는 배경 위에 얹는 겹 `weather_overlay`(날씨 5종)로 낸다 |
| 화면 | 어느 화면 위에서 나오나(S01~S06, 10_화면과_대화.md 2번) |
| display | `dialogue`(기본, 대사 넘기기), `panel`(한 화면에 펼쳐 놓고 탭 한 번으로 넘김). 생략하면 dialogue |
| 가중치·간격·하루상한 | 고르기 규칙. `고정`은 조건이 맞으면 반드시 나옴, `1회`는 평생 한 번, `-`는 제한 없음 |
| 대사 `구간` | 한 장면 안의 가지. 비워 두면 `main`. 선택지 "다음 장면"에 `장면#구간`으로 가리킨다 |
| 대사 `화자` | `사장님`(id boss), `알파`(알파 리포터, id alpha), `오마이갓`(박오마이갓, id omg), `나`(주인공 혼잣말, 그림 없음), `해설`(글만), `시스템`(화면 문구 줄, 그림 없음) |
| 대사 `표정` | 기본, 웃음, 화남, 슬픔, 놀람, 걱정 중 하나. 그림 없는 화자는 `-` |
| 대사 `조건` | 이 줄이 나오는 조건. 비어 있으면 늘 나옴 |
| 대사 `표시` | `interest` = 이름 옆에 **"이해관계 있음"** 표시(오마이갓의 모든 줄). `count_up` = 숫자가 올라가는 연출 |
| `[삽입]` 줄 | 화자 칸에 `[삽입]`, 글 칸에 부를 장면(`signal-script.md`). 그 장면이 끝나면 다음 줄로 돌아온다 |
| 글 안의 `{...}` | 빈칸. 실제 값을 끼운다. 목록은 3번 |

### 0-2. 효과 쓰는 법

| 쓰는 모양 | 뜻 |
|---|---|
| `money +{수치이름}` / `money -{수치이름}` | 돈 |
| `bar energy -{...}` `bar hunger +{...}` `bar hunger -{...}` | 막대(기운, 배고픔). 숨은 막대(피로·스트레스)는 수치 파일이 정하고 대본은 건드리지 않는다 |
| `like boss +{like.talk}` | 호감(주민 id, 수치 이름) |
| `flag 이름` / `flag_clear 이름` | 플래그 켜기 / 끄기 |
| `var 이름="글"` | 글 값 저장 |
| `debt +{수치이름}` | 외상 장부에 더함(잔고는 그대로, 이자 없음). 정산 뒤 모자란 돈 더하기와 알바 수입 갚기는 개발이 규칙으로 처리 |
| 대사 `표시` 칸의 `do:flag 이름` | 그 줄이 나올 때 플래그 켜기(줄 효과, 새로 필요) |
| `count 이름 +1` / `count 이름 =0` | 횟수 올리기 / 값 정하기 |
| `ui highlight work` | 도시 메뉴 단추 강조(work, meal, tower, rest) |
| 다음 장면 | 장면 이름, `장면#구간`, 또는 `hub`(도시 메뉴 S03로 돌아감) |

- 조건 모양: `day==1`, `weather_id==storm`, `btc_pct>=3.0`, `flag:이름`(켜져 있음), `!flag:이름`, `energy<{act.job.energy}`, `A and B`, `A or B`.
- 돈 빈칸은 항상 "원"으로 끝나므로 이·은·을을 쓴다. 이름 빈칸은 `{player_name} 씨`로 쓴다.
- 글자 수: 대사 한 줄 40자 이내(빈칸은 6자로 셈), 선택지 20자 이내. 검사해 두었다.
- **하루의 끝은 쉬기에 묶지 않는다.** 날짜가 바뀌는 첫 접속(새 달)에 개발 담당이 어제 값을 저장한다(3-1번 아래 규칙).

### 0-3. 등장 인물과 필요한 표정(그림 담당 참고)

| 인물 | 쓰는 표정 |
|---|---|
| 사장님(붕어빵 사장님) | 기본, 웃음, 놀람, 걱정, 화남(한 줄) |
| 알파 리포터 | 기본, 웃음, 걱정 |
| 오마이갓(박오마이갓) | 기본, 웃음, 놀람 |

## 1. 장면 목록 (15개 + 신호 5개)

| # | 장면 이름 | 때 | 한 줄 |
|---|---|---|---|
| 1 | `day1_welcome` | 첫날 | S01 환영과 오늘 날씨(돔과 지구 위에 날씨 겹), [이주하기] |
| 2 | `day1_arrive` | 첫날 | 시티 게이트, 0원, "빈손이구먼", 쪽방과 월세 안내 |
| 3 | `job_pick` | 첫날·둘째 날 | 알바 카드 3장(예상 수입), 날씨 한마디 삽입 |
| 4 | `job_result_stall` | 첫날 이후 | 노점 돕기 결과(첫 회는 "0원 → 잔고" 연출) |
| 5 | `job_result_delivery` | 첫날 이후 | 배달 결과 |
| 6 | `job_result_conv` | 첫날 이후 | 편의점 결과 |
| 7 | `meal` | 첫날 이후 | 밥 2메뉴(붕어빵 세 개, 국밥) |
| 8 | `meal_done` | 첫날 이후 | 먹은 뒤 반응, 안 먹으면 잔소리 |
| 9 | `tower_visit` | 첫날 이후 | 시그널 타워 한 화면, 주문 없음, 고지 문구 |
| 10 | `day1_rest` | 첫날 | 쉬기, 창밖 지구, 기운 차는 시각, "내일 아침 반죽 같이 하자" |
| 11 | `day2_morning` | 날마다 | 첫 아침 장면(panel): 창밖, 정산 한 줄, 구역 소식, 지구 시장 |
| 12 | `day2_remember` | 둘째 날 | 사장님이 어제 고른 알바를 기억(3갈래 줄) + 오늘 날씨와 약속 |
| 13 | `day2_notebook` | 둘째 날 | 주민 수첩 첫 줄 |
| 14 | `job_result_cafe` | 여름 | 카페 결과(여름엔 노점 돕기 대신 나오는 카드) |
| 15 | `rest_daily` | 둘째 날 이후 | 쉬기 짧은 장면, 날씨·오늘 한 일에 따라 갈림 |

흐름: 1 → 2 → 3 → (4·5·6) → 7 → 8 → 9 → 3(한두 번 더) → 10 → [날짜 바뀜] → 11 → 12 → (4·5) → 도시 메뉴 → 13.
3~9번은 도시 메뉴 단추(일, 밥, 시그널 타워, 쉬기)로도 부른다. 쉬기를 안 누르고 떠나도 알바 한 번 이상이면 다음 날 11번이 열린다.

---

## 2. 장면

### 2-1. day1_welcome

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day1_welcome | S01 | bg_city_gate + weather_overlay | dialogue | 해설 | `!flag:seen_welcome` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 모스랜드 시티에 오신 걸 환영합니다. | | |
| 2 | | 해설 | - | 오늘 도시 날씨는 {weather}입니다. | | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 이주하기 | | `flag seen_welcome` | day1_arrive |

### 2-2. day1_arrive

쪽방 안내를 이 장면 뒤쪽(`after`)에 붙였다. 장소는 시티 게이트 한 곳이다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day1_arrive | S04 | bg_city_gate | dialogue | 사장님 | `flag:seen_welcome and !flag:day1_roomed` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 시티 게이트. 통장에는 {balance}이 찍혀 있다. | | |
| 2 | | 사장님 | 기본 | 빈손이구먼. | | |
| 3 | | 사장님 | 기본 | 가게 2층 쪽방 비었어. 월세는 벌어서 내. | | |
| 4 | after | 사장님 | 기본 | 고맙긴. 월세는 받을 거야. | `flag:arrive_thanks` | |
| 5 | after | 사장님 | 기본 | 죄송할 게 뭐 있어. 벌면 되지. | `flag:arrive_sorry` | |
| 6 | after | 사장님 | 기본 | 월세는 {rent.room}. 첫 정산은 내일 아침이야. | | |
| 7 | after | 사장님 | 기본 | 돈부터 벌어. 알바는 날씨 보고 골라. | | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 고맙습니다. | 구간 `main` | `flag arrive_thanks; like boss +{like.talk}` | day1_arrive#after |
| 2 | 빈손이라 죄송해요. | 구간 `main` | `flag arrive_sorry; like boss +{like.talk}` | day1_arrive#after |
| 3 | 알바 자리 보러 가기 | 구간 `after` 뒤 | `flag day1_roomed; ui highlight work` | job_pick |

### 2-3. job_pick

도시 메뉴의 [일] 단추로도 부른다. 선택지가 S05 알바 카드 3장이다(카드 글에 오늘 날씨로 계산한 예상 수입 숫자 하나).
둘째 날부터는 어제 밤의 "반죽 같이 하자" 약속(`flag:promised_dough`)을 먼저 받고 날씨로 이유를 댄다. 약속을 안 한 사람(쉬기를 안 누르고 떠난 사람)은 약속 없는 줄을 쓴다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_pick | S05 | bg_city_gate | dialogue | 사장님 | `flag:day1_roomed` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 기본 | 또 하게? 기운은 남았어? | `job_count_today>=1 and energy>={act.job.energy}` | |
| 2 | | 사장님 | 걱정 | 기운이 없네. 올라가서 좀 쉬어. | `energy<{act.job.energy}` | |
| 3 | | [삽입] | - | sig_weather_storm#d1 | `!flag:weather_hint_seen_today and day==1 and weather_id==storm` | |
| 4 | | [삽입] | - | sig_weather_clear#d1 | `!flag:weather_hint_seen_today and day==1 and weather_id==clear` | |
| 5 | | [삽입] | - | sig_weather_fog#d1 | `!flag:weather_hint_seen_today and day==1 and weather_id==foggy` | |
| 6 | | 사장님 | 기본 | 흐리네. 카드 보고 골라. | `!flag:weather_hint_seen_today and day==1 and weather_id==cloudy` | |
| 7 | | 사장님 | 놀람 | 오로라 뜬 날이네. 이 도시에서만 보는 하늘이야. | `!flag:weather_hint_seen_today and day==1 and weather_id==aurora` | |
| 8 | | [삽입] | - | sig_weather_storm#d2 | `!flag:weather_hint_seen_today and day>=2 and weather_id==storm` | |
| 9 | | [삽입] | - | sig_weather_clear#d2 | `!flag:weather_hint_seen_today and day>=2 and weather_id==clear` | |
| 10 | | [삽입] | - | sig_weather_fog#d2 | `!flag:weather_hint_seen_today and day>=2 and weather_id==foggy` | |
| 11 | | 사장님 | 기본 | 흐리네. 어젯밤 약속대로 반죽 같이 하자. | `!flag:weather_hint_seen_today and day>=2 and weather_id==cloudy and flag:promised_dough` | |
| 12 | | 사장님 | 기본 | 흐리네. 카드 보고 골라. | `!flag:weather_hint_seen_today and day>=2 and weather_id==cloudy and !flag:promised_dough` | |
| 13 | | 사장님 | 놀람 | 오로라 뜬 날이네. 약속한 반죽, 같이 하자. | `!flag:weather_hint_seen_today and day>=2 and weather_id==aurora and flag:promised_dough` | |
| 14 | | 사장님 | 놀람 | 오로라 뜬 날이네. 카드 보고 골라. | `!flag:weather_hint_seen_today and day>=2 and weather_id==aurora and !flag:promised_dough` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 노점 돕기 · 예상 {pay.stall} | `energy>={act.job.energy}` | `bar energy -{act.job.energy}; bar hunger +{act.job.hunger}; money +{pay.stall}; flag chose_job_stall; count job_stall +1; count job_count +1; count job_count_today +1; var last_job="stall"; flag weather_hint_seen_today` | job_result_stall |
| 2 | 배달 · 예상 {pay.delivery} | `energy>={act.job.energy}` | `bar energy -{act.job.energy}; bar hunger +{act.job.hunger}; money +{pay.delivery}; flag chose_job_delivery; count job_delivery +1; count job_count +1; count job_count_today +1; var last_job="delivery"; flag weather_hint_seen_today` | job_result_delivery |
| 3 | 편의점 · 예상 {pay.conv} | `energy>={act.job.energy}` | `bar energy -{act.job.energy}; bar hunger +{act.job.hunger}; money +{pay.conv}; flag chose_job_conv; count job_conv +1; count job_count +1; count job_count_today +1; var last_job="conv"; flag weather_hint_seen_today` | job_result_conv |
| 4 | 카페 · 예상 {pay.cafe} | `energy>={act.job.energy}` | `bar energy -{act.job.energy}; bar hunger +{act.job.hunger}; money +{pay.cafe}; flag chose_job_cafe; count job_cafe +1; count job_count +1; count job_count_today +1; var last_job="cafe"; flag weather_hint_seen_today` | job_result_cafe |
| 5 | 쪽방에서 쉬기 | `energy<{act.job.energy} and day==1` | | day1_rest |
| 6 | 쪽방에서 쉬기 | `energy<{act.job.energy} and day>=2` | | rest_daily |
| 7 | 도시 메뉴로 | | | hub |

카드 4번(카페)은 여름(6~8월)에만 나온다. 개발은 여름에 1번(노점 돕기)을 빼고 4번을 보인다(`Rules.stage_jobs()`가 이미 그렇게 거른다). 카페 수입은 13번 4번 표(22만, 계절 안 탐, 날씨 배수 맑음 ×1.1·흐림 ×1.0·안개 ×1.0·폭풍 ×0.8·오로라 ×1.3)다.

### 2-4. job_result_stall

첫 회(`job_count==1`)에는 "통장 0원 → 잔고" 숫자가 올라가는 연출(`count_up`)을 넣는다. 첫 1분의 꼭짓점이다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_result_stall | S04 | bg_city_gate | dialogue | 사장님 | 노점 돕기를 고른 직후 | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 붕어빵 틀에 반죽을 붓고, 뒤집고, 또 붓는다. | | |
| 2 | | 사장님 | 놀람 | 어라, 손이 제법 빠르네. | `job_stall<=1` | |
| 3 | | 시스템 | - | 통장 0원 → {balance} | `job_count==1` | count_up |
| 4 | | 시스템 | - | 받은 돈 +{pay.stall} | `job_count>=2` | |
| 5 | | 시스템 | - | 외상 갚음 −{repaid} → 남은 외상 {owed} | `repaid>0 and owed>0` | |
| 6 | | 시스템 | - | 외상 다 갚음 −{repaid} | `repaid>0 and owed==0` | |
| 7 | | 사장님 | 웃음 | 갚았구먼. 장부 쓸 맛이 나네. | `repaid>0 and !flag:first_repaid` | do:flag first_repaid |
| 8 | | 사장님 | 기본 | 맑은 날은 이래야지. 손님이 줄을 섰어. | `weather_id==clear` | |
| 9 | | 사장님 | 놀람 | 오로라 뜬 날이라 그런가, 손님이 몰렸네. | `weather_id==aurora` | |
| 10 | | 사장님 | 걱정 | 이런 날 노점은 파리만 날리지. 고맙다. | `weather_id==storm` | |
| 11 | | 사장님 | 기본 | 안개 낀 날은 손님이 뜸해. 그래도 해냈네. | `weather_id==foggy` | |
| 12 | | 사장님 | 기본 | 흐린 날은 무난하지. 꾸준히 팔렸어. | `weather_id==cloudy` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 밥 먹으러 가기 | `hunger>={need.hunger_notice}` | `ui highlight meal; like boss +{like.talk}` | meal |
| 2 | 한 번 더 일하기 | `energy>={act.job.energy}` | `like boss +{like.talk}` | job_pick |
| 3 | 도시 메뉴로 | | `like boss +{like.talk}` | hub |

### 2-14. job_result_cafe

여름(6~8월)에 노점 돕기 대신 나오는 카드의 결과. 첫 회(`job_count==1`)에 `count_up`을 넣는다. 날씨는 수입 배수(맑음·오로라가 좋고 폭풍이 나쁨)에 맞췄다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_result_cafe | S04 | bg_city_gate | dialogue | 사장님 | 카페를 고른 직후 | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 에스프레소 기계 앞에서 컵을 날랐다. | | |
| 2 | | 나 | - | 맑은 날이라 아이스 주문이 줄을 이었다. | `weather_id==clear` | |
| 3 | | 나 | - | 흐린 날이라 따뜻한 잔이 꾸준히 나갔다. | `weather_id==cloudy` | |
| 4 | | 나 | - | 안개 낀 창가 자리가 오늘따라 인기였다. | `weather_id==foggy` | |
| 5 | | 나 | - | 비바람에 손님이 뜸했다. 가게가 조용했다. | `weather_id==storm` | |
| 6 | | 나 | - | 오로라 구경하던 손님이 커피를 사 갔다. | `weather_id==aurora` | |
| 7 | | 시스템 | - | 통장 0원 → {balance} | `job_count==1` | count_up |
| 8 | | 시스템 | - | 받은 돈 +{pay.cafe} | `job_count>=2` | |
| 9 | | 시스템 | - | 외상 갚음 −{repaid} → 남은 외상 {owed} | `repaid>0 and owed>0` | |
| 10 | | 시스템 | - | 외상 다 갚음 −{repaid} | `repaid>0 and owed==0` | |
| 11 | | 사장님 | 웃음 | 갚았구먼. 장부 쓸 맛이 나네. | `repaid>0 and !flag:first_repaid` | do:flag first_repaid |
| 12 | | 사장님 | 웃음 | 카페 일도 해 봤구먼. 커피 한 잔 얻어먹을까. | `job_cafe<=1` | |
| 13 | | 사장님 | 기본 | 고생했어. 팔은 괜찮아? | `job_cafe>=2` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 밥 먹으러 가기 | `hunger>={need.hunger_notice}` | `ui highlight meal; like boss +{like.talk}` | meal |
| 2 | 한 번 더 일하기 | `energy>={act.job.energy}` | `like boss +{like.talk}` | job_pick |
| 3 | 도시 메뉴로 | | `like boss +{like.talk}` | hub |

### 2-5. job_result_delivery

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_result_delivery | S04 | bg_city_gate | dialogue | 사장님 | 배달을 고른 직후 | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 배달 가방을 메고 도시를 가로질렀다. | | |
| 2 | | 나 | - | 바람이 장난 아니다. 그래도 팁이 짭짤했다. | `weather_id==storm` | |
| 3 | | 나 | - | 맑아서 주문이 뜸하다. 걷는 시간이 길었다. | `weather_id==clear` | |
| 4 | | 나 | - | 안개 속에서 길을 헤맸지만 주문은 많았다. | `weather_id==foggy` | |
| 5 | | 나 | - | 무난한 하루였다. 주문이 꾸준히 들어왔다. | `weather_id==cloudy` | |
| 6 | | 나 | - | 오로라 뜬 날이라 다들 하늘만 본다. 주문은 보통. | `weather_id==aurora` | |
| 7 | | 시스템 | - | 통장 0원 → {balance} | `job_count==1` | count_up |
| 8 | | 시스템 | - | 받은 돈 +{pay.delivery} | `job_count>=2` | |
| 9 | | 시스템 | - | 외상 갚음 −{repaid} → 남은 외상 {owed} | `repaid>0 and owed>0` | |
| 10 | | 시스템 | - | 외상 다 갚음 −{repaid} | `repaid>0 and owed==0` | |
| 11 | | 사장님 | 웃음 | 갚았구먼. 장부 쓸 맛이 나네. | `repaid>0 and !flag:first_repaid` | do:flag first_repaid |
| 12 | | 사장님 | 걱정 | 고생했구먼. 몸부터 챙겨. | `weather_id==storm` | |
| 13 | | 사장님 | 기본 | 고생했어. 다리 좀 주무르고. | `weather_id!=storm` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 밥 먹으러 가기 | `hunger>={need.hunger_notice}` | `ui highlight meal; like boss +{like.talk}` | meal |
| 2 | 한 번 더 일하기 | `energy>={act.job.energy}` | `like boss +{like.talk}` | job_pick |
| 3 | 도시 메뉴로 | | `like boss +{like.talk}` | hub |

### 2-6. job_result_conv

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| job_result_conv | S04 | bg_city_gate | dialogue | 사장님 | 편의점을 고른 직후 | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 편의점 계산대에 서서 바코드를 찍었다. | | |
| 2 | | 나 | - | 날씨가 어떻든 오늘도 한결같은 하루다. | | |
| 3 | | 시스템 | - | 통장 0원 → {balance} | `job_count==1` | count_up |
| 4 | | 시스템 | - | 받은 돈 +{pay.conv} | `job_count>=2` | |
| 5 | | 시스템 | - | 외상 갚음 −{repaid} → 남은 외상 {owed} | `repaid>0 and owed>0` | |
| 6 | | 시스템 | - | 외상 다 갚음 −{repaid} | `repaid>0 and owed==0` | |
| 7 | | 사장님 | 웃음 | 갚았구먼. 장부 쓸 맛이 나네. | `repaid>0 and !flag:first_repaid` | do:flag first_repaid |
| 8 | | 사장님 | 기본 | 이런 날 안 변하는 자리를 골랐네. 나쁘지 않아. | `weather_id==storm or weather_id==foggy` | |
| 9 | | 사장님 | 웃음 | 맑은 날엔 노점이 더 벌었겠지. 든든한 게 좋지. | `weather_id==clear` | |
| 10 | | 사장님 | 놀람 | 오로라 구경꾼이 노점에 몰렸을 텐데. 뭐, 든든하지. | `weather_id==aurora` | |
| 11 | | 사장님 | 기본 | 날씨 안 타는 자리가 든든하긴 하지. | `weather_id==cloudy` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 밥 먹으러 가기 | `hunger>={need.hunger_notice}` | `ui highlight meal; like boss +{like.talk}` | meal |
| 2 | 한 번 더 일하기 | `energy>={act.job.energy}` | `like boss +{like.talk}` | job_pick |
| 3 | 도시 메뉴로 | | `like boss +{like.talk}` | hub |

### 2-7. meal

도시 메뉴의 [밥] 단추로도 부른다. 알바를 한 번도 안 했으면(돈이 없으면) 단추가 잠겨 있다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| meal | S04 | bg_city_gate | dialogue | 사장님 | `job_count>=1` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 기본 | 붕어빵 세 개 쥐여 줄까? 저기 국밥집도 있고. | `money>={price.bread3}` | |
| 2 | | 사장님 | 기본 | 이런 날은 뜨끈한 국물이지. | `money>={price.bread3} and (weather_id==storm or weather_id==foggy)` | |
| 3 | | 사장님 | 걱정 | 돈 없으면 말을 해. 달아 둘게. | `money<{price.bread3}` | |

돈이 붕어빵 세 개 값보다 적으면(가장 싼 밥값 미만) 3번 줄과 외상 선택지가 나온다. 외상은 이자 없이 장부에 더해지고, 다음 알바 수입에서 먼저 갚는다(`job_result_*`).

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 붕어빵 세 개 · {price.bread3} | `money>={price.bread3}` | `money -{price.bread3}; bar hunger -{food.bread3.hunger}; flag chose_meal_bread; like boss +{like.meal}` | meal_done |
| 2 | 국밥 · {price.gukbap} | `money>={price.gukbap}` | `money -{price.gukbap}; bar hunger -{food.gukbap.hunger}; flag chose_meal_gukbap` | meal_done |
| 3 | 외상으로 붕어빵 | `money<{price.bread3}` | `debt +{price.bread3}; bar hunger -{food.bread3.hunger}; flag chose_meal_bread; flag meal_on_credit; like boss +{like.meal}` | meal_done |
| 4 | 나중에 먹을게요 | | `flag skipped_meal` | meal_done |

### 2-8. meal_done

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| meal_done | S04 | bg_city_gate | dialogue | 사장님 | meal 직후 | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 따끈한 붕어빵이 속을 데웠다. | `flag:chose_meal_bread` | |
| 2 | | 사장님 | 웃음 | 팥 듬뿍 넣었다. 식기 전에 먹어. | `flag:chose_meal_bread` | |
| 3 | | 해설 | - | 뜨끈한 국물이 속까지 내려갔다. | `flag:chose_meal_gukbap` | |
| 4 | | 나 | - | 살 것 같다. 배가 든든하다. | `flag:chose_meal_gukbap` | |
| 5 | | 사장님 | 기본 | 장부에 달았어. 벌면 갚아. 이자 없어. | `flag:meal_on_credit` | |
| 6 | | 사장님 | 화남 | 밥은 먹고 다녀! 쓰러지면 월세는 누가 내! | `flag:skipped_meal and money>={price.bread3}` | |
| 7 | | 사장님 | 걱정 | 배곯지 마. 돈 없으면 달아 둘 테니 와. | `flag:skipped_meal and money<{price.bread3}` | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 시그널 타워 가 보기 | `!flag:seen_tower` | `flag_clear skipped_meal; flag_clear meal_on_credit; ui highlight tower` | tower_visit |
| 2 | 일하러 가기 | `energy>={act.job.energy}` | `flag_clear skipped_meal; flag_clear meal_on_credit` | job_pick |
| 3 | 도시 메뉴로 | | `flag_clear skipped_meal; flag_clear meal_on_credit` | hub |

### 2-9. tower_visit

도시 메뉴의 [시그널 타워] 단추로 부른다. **사고파는 선택지도, 주문 화면으로 가는 단추도 없다.** 고지 문구와 출처 줄은 화면 아래에 늘 보인다.
시장 신호 조건 대본(`signal-script.md`)이 오르거나 내린 날에는 가운데 대화(구간 `exchange`)를 바꿔 끼운다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| tower_visit | S06 | bg_signal_tower | dialogue | 알파, 오마이갓 | `flag:day1_roomed` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 알파 | 기본 | 시그널 타워예요. 지구 시장 소식을 전해요. | `!flag:seen_tower` | |
| 2 | | 알파 | 기본 | 다시 오셨네요. 오늘 신호를 볼까요? | `flag:seen_tower` | |
| 3 | | 시스템 | - | 지구 시장: 비트코인 {btc_change}({btc_period}) · 코스피 {kospi_change}({kospi_period}) | `market_ok` | |
| 4 | | 알파 | 기본 | 오늘은 지구 신호가 늦어요. | `!market_ok` | |
| 5 | | [삽입] | - | sig_market_up#main | `market_ok and btc_pct>=3.0` | |
| 6 | | [삽입] | - | sig_market_down#main | `market_ok and btc_pct<=-3.0` | |
| 7 | exchange | 오마이갓 | 웃음 | 오늘 밤 간다! 느낌 딱 왔어, 느낌! | `!market_ok or (btc_pct<3.0 and btc_pct>-3.0)` | interest |
| 8 | exchange | 알파 | 기본 | 느낌은 숫자가 아니에요. 말과 그 뒤 흐름을 적어 둘게요. | `!market_ok or (btc_pct<3.0 and btc_pct>-3.0)` | |
| 9 | | 알파 | 기본 | 여기엔 사고파는 창구가 없어요. 보기만 해요. | `!flag:seen_tower` | |
| 10 | | 알파 | 기본 | 비트코인은 큰 움직임이 없네요. 지켜보기만 해요. | `flag:seen_tower and market_ok and btc_pct<3.0 and btc_pct>-3.0` | |
| 11 | | 시스템 | - | {notice.full} | | |
| 12 | | 시스템 | - | 실제 시장 참고 값 · 출처 {market_source} · {market_time} 기준 | `market_ok` | |
| 13 | note | 알파 | 기본 | 그 자산을 들고 있거나, 오르면 이득 보는 사람이란 표시예요. | | |
| 14 | note | 오마이갓 | 웃음 | 들고 있지! 숨길 거 없잖아? | | interest |
| 15 | note | 알파 | 웃음 | 솔직한 분이에요. 이 표시가 있는 말은 걸러 들어요. | | |
| 16 | note | 알파 | 기본 | 저희는 게임 속 주민이에요. 실제 주민의 의견은 아니에요. | | |

- 7번에서 `var omg_quote="오늘 밤 간다!"`를 저장한다(장면 끝 효과). 오르거나 내린 날은 신호대본 쪽 값이 덮어쓴다.
- 11번 `{notice.full}`은 고정 문구다: "게임 속 돈과 자산은 모두 가상입니다. 실제 돈과 바꿀 수 없고, 투자 조언이 아닙니다. 지난 값과 지금 값은 앞날을 보장하지 않습니다."(`06_투자와_설명듣기.md` 6번). 12번 출처 줄과 함께 대사창이 아니라 화면 아래 고정 줄로 보여 준다(두 줄 규칙의 예외).
- 시장 줄 3번: 두 숫자 모두 기간이 따로 있다. 비트코인은 `{btc_period}`(예: "24시간"), 코스피는 `{kospi_period}`(예: "직전 마감", "5분")를 쓰고, 값은 원화 비트코인이다. 기간 글은 개발이 실제 자료에서 채운다.
- 13번~16번 `note` 구간은 [이해관계 표시가 뭐예요?]를 눌렀을 때만 나온다.
- 같은 날 다시 와도 `exchange`는 같은 줄이다(하루 한 번 값만 바뀜).

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 이해관계 표시가 뭐예요? | `!flag:learned_interest_tag` | `flag learned_interest_tag` | tower_visit#note |
| 2 | 밖으로 나가기 | | | hub |
| 3 | 알겠어요 | 구간 `note` 뒤 | | hub |

장면 끝 효과(들어올 때 한 번): `flag seen_tower; var omg_quote="오늘 밤 간다!"`(오르거나 내린 날은 신호 장면이 덮어씀).

### 2-10. day1_rest

도시 메뉴의 [쉬기]로도 부른다(기운이 {act.job.energy}보다 적을 때만 단추가 켜진다). **이 장면이 하루를 끝내지는 않는다.** 새 달이 되면 시스템이 알아서 넘어간다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day1_rest | S04 | bg_room_window | dialogue | 사장님 | `day==1 and job_count>=1` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 기운이 바닥났다. 쪽방 이불 속으로 들어갔다. | | |
| 2 | | 해설 | - | 창밖으로 돔 너머 지구가 보인다. | | |
| 3 | | 시스템 | - | 기운이 다 차는 시각: {energy_full_time} | | |
| 4 | | 해설 | - | 아래층에서 사장님 목소리가 올라온다. | | |
| 5 | | 사장님 | 기본 | 불 끄고 자. 내일 아침 반죽 같이 하자. | | |
| 6 | | 나 | - | 이 도시에서 누가 나를 기다리는 건 처음이다. | | |
| 7 | | 시스템 | - | 내일 아침, 도시 소식과 어제의 결과가 기다려요. | | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 잠들기 | | `flag promised_dough; like boss +{like.talk}` | hub |

### 2-11. day2_morning

S02 아침 장면. **대사 넘기기가 아니라 한 화면에 펼치는 panel**이다. 조건이 맞는 줄이 한 화면에 모두 보이고, 탭 한 번으로 넘긴다(건너뛰기도 같은 단추). 4항목(오늘 고를 것)은 이어지는 `day2_remember`다.
열리는 조건은 "어제 알바를 한 번 이상 했고 날짜가 바뀐 첫 접속"이다(쉬기를 눌렀는지와 무관).

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day2_morning | S02 | bg_room_window + weather_overlay | panel | 나 | `day>=2 and !flag:morning_seen` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 시스템 | - | 창밖 날씨: {weather} | | |
| 2 | | 나 | - | 도시 분위기는 "{mood_text}"래. | `mood_ok` | |
| 3 | | 나 | - | 오늘은 도시 소식이 조용하네. | `!mood_ok` | |
| 4 | | 시스템 | - | 첫 월세·생활비 −{settle.total}(정착 7일 반값) → 잔고 {balance} | `day==2 and owed==0` | |
| 5 | | 시스템 | - | 월세·생활비 −{settle.total}(정착 반값) → 잔고 {balance} | `day>=3 and day<=7 and owed==0` | |
| 6 | | 시스템 | - | 월세·생활비 −{settle.total} → 잔고 {balance} | `day>=8 and owed==0` | |
| 7 | | 시스템 | - | 첫 월세·생활비 −{settle.total}(정착 7일 반값) → 잔고 0원 | `day==2 and owed>0` | |
| 8 | | 시스템 | - | 월세·생활비 −{settle.total}(정착 반값) → 잔고 0원 | `day>=3 and day<=7 and owed>0` | |
| 9 | | 시스템 | - | 월세·생활비 −{settle.total} → 잔고 0원 | `day>=8 and owed>0` | |
| 10 | | 시스템 | - | 모자란 {owed}은 사장님 외상 장부에 적었어요. 이자는 없어요. | `owed>0` | |
| 11 | | 시스템 | - | 진짜 도시 소식 · {news_1} ({news_1_src}) | `news_1_ok` | |
| 12 | | 시스템 | - | 진짜 도시 소식 · {news_2} ({news_2_src}) | `news_2_ok` | |
| 13 | | 시스템 | - | 오늘은 도시 신문이 쉬어요. | `!news_1_ok and !news_2_ok` | |
| 14 | | 시스템 | - | 지구 시장: 비트코인 {btc_change}({btc_period}) · 코스피 {kospi_change}({kospi_period}) | `market_ok` | |
| 15 | | 시스템 | - | 오늘은 지구 신호가 늦어요. | `!market_ok` | |

- 참고(날마다 나옴): 이 아침 장면은 둘째 날뿐 아니라 날마다 나온다(장면 이름은 그대로). 4~10번 정산 줄만 날짜로 갈린다: 둘째 날은 "첫 월세·생활비", 셋째 날부터는 "월세·생활비", 정착 반값 표시는 처음 7일(`day<=7`)만. 사장님 기억(`day2_remember`)과 수첩(`day2_notebook`)은 지금처럼 한 번만 나온다.
- 외상: 정산 뒤 잔고가 0 아래면 모자란 만큼은 외상 장부에 적고(이자 없음) 잔고는 0으로 둔다. 7~9번이 그 날의 정산 줄, 10번이 외상 합. `{owed}`는 장부에 쌓인 외상 전체다.
- 11~12번 `{news_1}` `{news_2}`는 시세 줄이 아니라 구역 소식(`districts[].headline`을 거른 것)이다. 줄마다 거르기를 따로 통과해야 나온다(`news_1_ok`, `news_2_ok`).
- 2번 `{mood_text}`는 거르기를 통과한 `state.mood` 문장이다. 못 통과하면 3번이 나온다.
- 지구 시장 한 줄은 날짜가 바뀐 이 시점의 값이다.

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | (탭) 사장님께 가 보기 | `!flag:boss_remembered and yesterday_job_count>=1` | `flag morning_seen; flag_clear weather_hint_seen_today; count job_count_today =0` | day2_remember |
| 2 | (탭) 오늘 시작하기 | `flag:boss_remembered or yesterday_job_count==0` | `flag morning_seen; flag_clear weather_hint_seen_today; count job_count_today =0` | hub |

### 2-12. day2_remember

주민이 어제의 나를 기억한다(어제 가장 많이 한 알바가 `yesterday_job_id`). 아침 장면 4항목째 "오늘 고를 것 하나"다. **대사 2줄 + 선택지 2개**: 1줄은 어제 알바 기억(아래 1~9번 중 하나. 카페는 어제 날씨별 5줄), 2줄은 어제 밤 "반죽 같이 하자" 약속과 오늘 날씨(10~16번 중 하나). 약속은 날씨로 이유를 대며 받는다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day2_remember | S04 | bg_city_gate + weather_overlay | dialogue | 사장님 | `day>=2 and flag:morning_seen and !flag:boss_remembered` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 사장님 | 놀람 | 어제 손이 빠르더라. 반죽 감이 있어. | `yesterday_job_id==stall` | |
| 2 | | 사장님 | 걱정 | 어제 바람 센데 배달 다녔다며? 안 다쳤어? | `yesterday_job_id==delivery and yesterday_weather_id==storm` | |
| 3 | | 사장님 | 기본 | 어제 배달 다녔다며? 다리는 괜찮아? | `yesterday_job_id==delivery and yesterday_weather_id!=storm` | |
| 4 | | 사장님 | 기본 | 어제 편의점이었다며? 날씨 안 타는 자리지. | `yesterday_job_id==conv` | |
| 5 | | 사장님 | 웃음 | 어제 맑은 날 카페 일했다며? 커피 잘 팔렸지? | `yesterday_job_id==cafe and yesterday_weather_id==clear` | |
| 6 | | 사장님 | 기본 | 어제 흐린 날 카페 봤다며? 꾸준했겠구먼. | `yesterday_job_id==cafe and yesterday_weather_id==cloudy` | |
| 7 | | 사장님 | 기본 | 어제 안개 속에서 카페 봤다며? 수고했어. | `yesterday_job_id==cafe and yesterday_weather_id==foggy` | |
| 8 | | 사장님 | 걱정 | 어제 비바람에 카페 지켰다며? 손님 없었지? | `yesterday_job_id==cafe and yesterday_weather_id==storm` | |
| 9 | | 사장님 | 놀람 | 어제 오로라 날 카페 봤다며? 손님 몰렸겠네. | `yesterday_job_id==cafe and yesterday_weather_id==aurora` | |
| 10 | | [삽입] | - | sig_weather_storm#d2 | `weather_id==storm` | |
| 11 | | [삽입] | - | sig_weather_clear#d2 | `weather_id==clear` | |
| 12 | | [삽입] | - | sig_weather_fog#d2 | `weather_id==foggy` | |
| 13 | | 사장님 | 기본 | 흐리네. 어젯밤 약속대로 반죽 같이 하자. | `weather_id==cloudy and flag:promised_dough` | |
| 14 | | 사장님 | 기본 | 흐리네. 카드 보고 골라. | `weather_id==cloudy and !flag:promised_dough` | |
| 15 | | 사장님 | 놀람 | 오로라 뜬 날이네. 약속한 반죽, 같이 하자. | `weather_id==aurora and flag:promised_dough` | |
| 16 | | 사장님 | 놀람 | 오로라 뜬 날이네. 카드 보고 골라. | `weather_id==aurora and !flag:promised_dough` | |

선택지는 두 개다. 첫 번째는 **오늘 날씨에 맞는 알바**(맑음·흐림·오로라는 노점, 폭풍·안개는 배달), 두 번째는 다른 일 보기. **여름(6~8월)에는 1번(노점 돕기)이 빠지고 같은 날씨(맑음·흐림·오로라)에 2번(카페)이 첫 선택지로 나온다**(`Rules.stage_jobs()`가 거른다).

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 노점 돕기 · 예상 {pay.stall} | `energy>={act.job.energy} and (weather_id==clear or weather_id==cloudy or weather_id==aurora)` | `flag boss_remembered; flag_clear promised_dough; flag weather_hint_seen_today; bar energy -{act.job.energy}; bar hunger +{act.job.hunger}; money +{pay.stall}; flag chose_job_stall; count job_stall +1; count job_count +1; count job_count_today +1; var last_job="stall"` | job_result_stall |
| 2 | 카페 · 예상 {pay.cafe} | `energy>={act.job.energy} and (weather_id==clear or weather_id==cloudy or weather_id==aurora)` | `flag boss_remembered; flag_clear promised_dough; flag weather_hint_seen_today; bar energy -{act.job.energy}; bar hunger +{act.job.hunger}; money +{pay.cafe}; flag chose_job_cafe; count job_cafe +1; count job_count +1; count job_count_today +1; var last_job="cafe"` | job_result_cafe |
| 3 | 배달 · 예상 {pay.delivery} | `energy>={act.job.energy} and (weather_id==storm or weather_id==foggy)` | `flag boss_remembered; flag_clear promised_dough; flag weather_hint_seen_today; bar energy -{act.job.energy}; bar hunger +{act.job.hunger}; money +{pay.delivery}; flag chose_job_delivery; count job_delivery +1; count job_count +1; count job_count_today +1; var last_job="delivery"` | job_result_delivery |
| 4 | 다른 일 보기 | | `flag boss_remembered; flag_clear promised_dough; flag weather_hint_seen_today` | job_pick |

### 2-13. day2_notebook

주민 수첩 첫 줄. 둘째 날, 첫 알바를 마치고 도시 메뉴로 처음 돌아올 때 한 번 저절로 나온다(1단계에는 수첩 화면이 따로 없어 이 장면이 수첩 화면 노릇을 한다). **적중률 숫자 없이 "말 / 그 뒤 흐름"만 적는다.**
어제 시그널 타워를 안 봤으면(`yesterday_omg_quote`가 비어 있으면) 나오지 않는다.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| day2_notebook | S04 | bg_room_window | dialogue | 나 | `day>=2 and flag:morning_seen and !flag:notebook_seen and job_count_today>=1 and yesterday_omg_quote!=""` | 고정 | 1회 | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 해설 | - | 주민 수첩에 첫 줄이 생겼다. | | |
| 2 | | 시스템 | - | 박오마이갓 [이해관계 있음]: "{yesterday_omg_quote}" → 그 뒤({btc_after_label}): 비트코인 {btc_change_after} | `market_ok` | |
| 3 | | 시스템 | - | 박오마이갓 [이해관계 있음]: "{yesterday_omg_quote}" → 그 뒤: 지구 신호 확인 못 함 | `!market_ok` | |
| 4 | | 나 | - | 한 번으론 모른다. 말이 앞날을 정하진 않으니까. | | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 닫기 | | `flag notebook_seen` | hub |

### 2-15. rest_daily

둘째 날부터의 쉬기(도시 메뉴 [쉬기]와 `job_pick`의 [쪽방에서 쉬기]). 약속("반죽 같이 하자")은 다시 하지 않는다. 기운 회복은 시간으로 차는 것이라 장면은 효과 없이 `hub`로 돌아간다. 줄은 셋: 오늘 날씨 한 줄, 오늘 한 일 한 줄, 기운 시각.

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| rest_daily | S04 | bg_room_window | dialogue | 나 | `day>=2 and job_count>=1` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | | 나 | - | 창밖에 바람 소리가 요란하다. 이불이 따뜻하다. | `weather_id==storm` | |
| 2 | | 나 | - | 창밖이 환하다. 눈만 잠깐 붙이자. | `weather_id==clear` | |
| 3 | | 나 | - | 흐린 하늘 아래 이불 속이 제일이다. | `weather_id==cloudy` | |
| 4 | | 나 | - | 안개 낀 창밖이 뿌옇다. 소리도 멀다. | `weather_id==foggy` | |
| 5 | | 나 | - | 창밖에 오로라가 흐른다. 보다 잠들 것 같다. | `weather_id==aurora` | |
| 6 | | 사장님 | 기본 | (아래층에서) 푹 자. 반죽은 내일도 있어. | `last_job==stall` | |
| 7 | | 나 | - | 다리가 천근이다. 오늘은 여기까지. | `last_job==delivery` | |
| 8 | | 나 | - | 바코드 소리가 아직 귀에 남았다. | `last_job==conv` | |
| 9 | | 나 | - | 커피 향이 아직 코끝에 남았다. | `last_job==cafe` | |
| 10 | | 시스템 | - | 기운이 다 차는 시각: {energy_full_time} | | |

| # | 글 | 보일 조건 | 효과 | 다음 장면 |
|---|---|---|---|---|
| 1 | 잠들기 | | | hub |

---

## 3. 개발 담당이 알아야 할 것

### 3-1. 빈칸 목록 (값은 실행 때 끼움)

| 빈칸 | 뜻 | 어디서 | 모양 |
|---|---|---|---|
| `{player_name}` | 주인공 이름 | 개발 확정(1단계 이름 입력은 선택, 기본값 "이주민") | 글. `{player_name} 씨`로 씀(신호대본 `sig_weather_clear#d2`) |
| `{weather}` | 오늘 날씨 표시 이름 | `state.weather` | 폭풍, 맑음, 흐림, 안개, 오로라. 대사 속 "오로라 뜬 날"은 빈칸이 아니라 글로 쓴다(오로라는 콜로니에만 있는 날씨) |
| `weather_id` | 조건용 날씨 | `state.weather` | `storm`, `clear`, `cloudy`, `foggy`, `aurora` |
| `weather_overlay` | 날씨 겹 그림 | `weather_id`로 고름 | 그림 5종(또는 효과) |
| `{btc_change}` | 비트코인(원화) 변화 | 공개 상태 숫자 | "+1.2%", "−1.2%"(빼기 기호 − 쓸 수 있는 글꼴) |
| `{btc_period}` | 그 변화의 기간 | **개발이 자료에서 채움** | "24시간" 같은 글 |
| `{kospi_change}` | 코스피 변화 | 같음 | 같은 모양 |
| `{kospi_period}` | 코스피 변화의 기간 | **개발이 자료에서 채움** | "직전 마감", "5분" 같은 글. `{btc_period}`와 따로 |
| `btc_pct` | 비트코인 변화 숫자(조건용) | 같음 | 소수 |
| `market_ok` | 시장 숫자를 받았나 | | 참/거짓 |
| `{market_source}`, `{market_time}` | 시장 숫자의 출처 이름, 기준 시각 | 시세 자료 | 글(`tower_visit` 출처 줄) |
| `{btc_change_after}` | 말한 뒤 비트코인 변화 | 말한 시점과 다음 날 아침 값의 변화 | 같은 모양. 크게 안 움직였으면 "큰 변화 없음"(문턱은 수치 담당) |
| `{btc_after_label}` | 그 뒤 값의 기간 이름 | 기본값 "다음 날 아침(24시간)" | 글 |
| `{omg_quote}` | 오늘 박오마이갓이 한 말 | 장면이 `var`로 저장 | 글 |
| `{yesterday_omg_quote}` | 어제 박오마이갓이 한 말 | **날짜가 바뀔 때** `omg_quote`를 옮겨 저장하고 `omg_quote`는 비움 | 글. 비어 있으면 수첩 장면이 안 열림 |
| `{mood_text}` | 도시 분위기 한 문장 | `state.mood`를 거른 것 | 글. 거르기 실패면 `mood_ok`가 꺼짐 |
| `{news_1}` `{news_2}` `{news_1_src}` `{news_2_src}` | **구역 소식** 두 줄과 구역 이름 | `districts[].headline`을 거른 것(시세 줄 아님) | 글. 줄마다 `news_1_ok`, `news_2_ok`로 따로 거름 |
| `{balance}` | 잔고 | 내 장부 | "31만 원" 식. 항상 "원"으로 끝남 |
| `{owed}`, 조건 `owed` | 사장님 외상 장부의 합(원). 이자 없음. 정산 뒤 모자란 돈과 "외상으로 붕어빵"이 더해지고, 알바 수입이 먼저 갚는다 | 내 장부 | 돈 글("원"으로 끝남), 조건에선 숫자 |
| `{repaid}`, 조건 `repaid` | 방금 알바 수입에서 갚은 외상(원). 갚지 않았으면 0 | 알바 결과 | 돈 글 / 숫자 |
| `{settle.total}` | 정산에서 실제로 나간 월세·생활비 합(정착 반값 적용 뒤) | 13번 3번 | 돈 글. **월세와 생활비만. 밥값은 먹을 때 낸다**(2026-12-15 메인 결정) |
| `{energy_full_time}` | 기운이 다 차는 시각 | 기운 회복 규칙 | "내일 오전 7시" 식 |
| `{notice.full}` | 고지 문구 | 고정 글 | 위 2-9 참고 |
| `yesterday_job_id` | 어제 가장 많이 한 알바 | 날짜 바뀔 때 저장 | `stall`, `delivery`, `conv`, `cafe` |
| `yesterday_job_count` | 어제 알바 횟수 | 같음 | 숫자. 1 이상이어야 둘째 날 아침이 열림 |
| `yesterday_weather_id` | 어제 날씨 | 같음 | `weather_id`와 같은 값 |

- 날짜가 바뀌는 첫 접속(새 달)에 개발 담당이 저장할 것: `yesterday_job_id`(`job_stall`, `job_delivery`, `job_conv`, `job_cafe` 중 가장 많은 것, 같으면 마지막에 한 `last_job`), `yesterday_job_count`, `yesterday_weather_id`, `yesterday_omg_quote`(그날의 `omg_quote`).
- 같은 때 초기화: `job_count_today=0`, `weather_hint_seen_today`, `omg_quote`.

### 3-2. 수치 이름 (값은 `13_수치초안.md`와 수치 파일에서, 대본에는 숫자를 안 박았다)

| 수치 이름 | 뜻 | 기획서 위치 |
|---|---|---|
| `{pay.stall}`, `{pay.delivery}`, `{pay.conv}` | 오늘 날씨로 계산한 알바 한 번 수입 | 13번 4번 알바 표(기본 수입 × 날씨 × 계절). 흐림은 ×1.0 |
| `{act.job.energy}`, `{act.job.hunger}` | 알바 한 번의 기운 소모, 배고픔 증가 | 13번 2번 활동 표 |
| `{rent.room}` | 쪽방 월세 | 13번 1번 |
| `{settle.total}` | 첫 정산에서 나간 돈 | 13번 3번, 5번 |
| `{price.bread3}`, `{price.gukbap}` | 붕어빵 세 개, 국밥 값 | 13번 5번 메뉴 표 |
| `{food.bread3.hunger}`, `{food.gukbap.hunger}` | 먹으면 내려가는 배고픔 | 13번 5번 |
| `{like.talk}`, `{like.meal}` | 호감 오름(대화, 밥) | 13번 9번 |
| `{need.hunger_notice}` | 결과 뒤에 [밥 먹으러 가기]를 보여 주는 배고픔 기준 | **새 이름(13번에 없음). 수치 담당이 정함** |

### 3-3. 플래그와 횟수

| 이름 | 뜻 | 언제 켜지나 |
|---|---|---|
| `seen_welcome` | 첫 화면을 봤다 | [이주하기] |
| `arrive_thanks` / `arrive_sorry` | 도착 때 고른 말투(1단계에선 이 장면 뒤쪽 줄만 가름) | day1_arrive |
| `day1_roomed` | 도착과 쪽방 안내를 봤다 | day1_arrive 끝 |
| `chose_job_stall` / `chose_job_delivery` / `chose_job_conv` / `chose_job_cafe` | 그 알바를 한 번이라도 골랐다 | job_pick 카드 |
| `job_stall`, `job_delivery`, `job_conv`, `job_cafe` | 알바별 횟수(전체) | 카드 |
| `job_count` / `job_count_today` | 알바 횟수(전체 / 오늘) | 카드 |
| `last_job` | 마지막으로 한 알바 id | 카드 |
| `chose_meal_bread` / `chose_meal_gukbap` | 고른 밥(2단계 대본용 기록) | meal |
| `skipped_meal` | 밥을 거름(meal_done 뒤 꺼짐) | meal |
| `meal_on_credit` | 방금 밥을 외상으로 먹음(meal_done 뒤 꺼짐) | meal |
| `first_repaid` | 외상을 처음 갚고 사장님 한마디를 들었다 | job_result_* 줄 효과 |
| `seen_tower` | 시그널 타워를 봤다 | tower_visit |
| `learned_interest_tag` | "이해관계 있음" 설명을 들었다 | tower_visit#note |
| `omg_quote`(글) | 박오마이갓이 오늘 한 말 | tower_visit, 신호 장면 |
| `weather_hint_seen_today` | 오늘 날씨 한마디를 들었다 | 신호 장면, 카드 |
| `promised_dough` | 어젯밤 "반죽 같이 하자" 약속을 들었다(쉬기를 누른 사람만) | day1_rest |
| `morning_seen` | 첫 아침 장면을 봤다 | day2_morning |
| `boss_remembered` | 사장님이 어제 선택을 기억해 말했다(시험 확인용) | day2_remember |
| `notebook_seen` | 수첩 첫 줄을 봤다 | day2_notebook |

### 3-4. 개발·시험에 필요한 것

- **날씨 갈래**: `cloudy`와 `aurora`는 날씨 신호 대본이 없다. `job_pick`과 `day2_remember`의 한 줄이 대신한다(약속을 받은 사람과 안 받은 사람 줄이 따로 있다). 사흘 기록으로 값 종류가 다르게 나오면 `fog` 대본 조건을 바꾼다.
- **시장 숫자를 못 받는 날**(`market_ok` 거짓)은 `tower_visit`과 `day2_morning`에서 "오늘은 지구 신호가 늦어요." 줄로 대체한다. 수첩 첫 줄은 "지구 신호 확인 못 함"으로 나온다.
- **쉬기 단추**는 알바 한 번 뒤에만 켠다. 하루의 끝은 쉬기에 묶지 않았으므로, 쉬기를 안 누른 사람은 약속 줄(`promised_dough`)만 빠지고 나머지는 같다.
- **시험 확인**: 같은 날씨에서 어제 고른 알바만 바꿔 돌렸을 때 `day2_remember` 첫 줄이 달라지면 "기억하는 도시"가 통과다.
- 대사 한 줄이 두 줄을 넘는지는 실제 글꼴(Pretendard, 기준 720×1280, 28픽셀)로 한 번 더 본다. 글자 수 검사는 40자 이내로 끝냈다.
- 그림 담당 참고: 배경은 `bg_city_gate`(하늘에 돔과 지구), `bg_room_window`, `bg_signal_tower` 셋이고, 날씨 겹 `weather_overlay` 5종은 배경 위에 얹는다(오로라 겹은 콜로니 전용).

## 4. 금융 감수가 볼 장면

| 장면 | 볼 곳 |
|---|---|
| `tower_visit` | 지구 시장 줄 표기(비트코인 기간 `{btc_period}`, 코스피 기간 `{kospi_period}`), 출처 줄, 오마이갓 "오늘 밤 간다!"와 알파의 반대 말, `#note`(이해관계 뜻, 게임 속 주민 구분), 고지 문구, 주문 선택지가 없는지 |
| `sig_market_up`, `sig_market_down` | (`signal-script.md`) 오른 날·내린 날의 오마이갓 대사, 알파의 균형 말, 주문 화면으로 가는 길이 없는지 |
| `day2_notebook` | "말 / 그 뒤 흐름"만 있고 적중률·맞았다 틀렸다 표현이 없는지, "다음 날 아침(24시간)" 표기 |
| `day2_morning` | 지구 시장 한 줄, 구역 소식 거르기 |

## 5. 2단계로 넘긴 것 (이번 1단계에서 뺀 대본)

디렉터 결정으로 `day2_rent` 장면을 없애고 정산을 아침 장면 한 줄로 줄였다. 아래는 2단계 아침 장면·사장님 연재에서 되살릴 수 있게 글을 그대로 둔다.

| 갈래 | 줄(화자·표정·글) | 조건 |
|---|---|---|
| 월세 정산 대화 | 사장님(기본): "왔구먼, {player_name} 씨. 첫 월세 정산하자." / 사장님(기본): "월세 {settle.rent}. 처음 일곱 날은 반만 받아." | 둘째 날 아침 뒤 |
| 잔고 반응 | 사장님(기본): "{balance} 남았네. 빈손은 면했구먼." / 사장님(걱정): "빠듯하네. 오늘도 벌어야겠다." | `balance>={settle.low_line}` / 미만(새 수치 이름 `{settle.low_line}`) |
| 밥 기억 | 사장님(웃음): "어제 국밥 먹었지? 오늘 붕어빵은 내가 살게." / 사장님(웃음): "어제 붕어빵 먹더니 얼굴이 폈네." | `flag:chose_meal_gukbap` / `flag:chose_meal_bread` |
| 왜 반만 | 선택지 "왜 반만 받아요?" → 사장님(기본): "처음 온 사람은 누구나 그래. 자리 잡을 때까지만." | `!flag:asked_half_rent` |
| 선택지 | "고맙습니다." (호감 +{like.talk}, 플래그 `first_rent_paid`) | |
