# 1단계 대본: 신호 조건 대본 5개

> 작성: 시나리오 작가, 2026-12-15. 검토 결정 반영판. 근거: `기획/기획서/02_아침장면과_도시신호.md` 4번 표의 "1단계" 다섯 줄(날씨 3, 시장 2).
> 형식과 효과 문법은 `scenes.md` 0번과 같다. 시장 2개(`sig_market_up`, `sig_market_down`)가 금융 감수 대상.
> 신호 조건 대본은 **장면 안에 끼워 넣는 짧은 장면**이다. 어느 장면이 부르는지는 아래 1번 표.

## 1. 한눈에

| # | 장면 이름 | 조건 | 화자 | 부르는 곳 | 구간 |
|---|---|---|---|---|---|
| 1 | `sig_weather_storm` | `weather_id==storm` | 사장님 | `job_pick`, `day2_remember` | `d1`(첫날), `d2`(둘째 날 이후) |
| 2 | `sig_weather_clear` | `weather_id==clear` | 사장님 | 같음 | `d1`, `d2` |
| 3 | `sig_weather_fog` | `weather_id==foggy` | 사장님 | 같음 | `d1`, `d2` |
| 4 | `sig_market_up` | `market_ok and btc_pct>=3.0` | 오마이갓, 알파 | `tower_visit` | `main` |
| 5 | `sig_market_down` | `market_ok and btc_pct<=-3.0` | 오마이갓, 알파 | `tower_visit` | `main` |

- 흐림·오로라 날은 날씨 대본이 없다. 부르는 장면(`job_pick`, `day2_remember`)의 한 줄이 대신한다. 흐린 날을 안개로 말하지 않고, 오로라는 "오로라 뜬 날"로 따로 말한다.
- 시장 문턱(+3%, −3%)에 안 닿는 날의 평상시 대사는 `scenes.md`의 `tower_visit` 구간 `exchange`(7·8번 줄)다.
- 고르는 규칙: 조건에 맞는 장면 중 최근 본 것을 빼고 가중치로 하나. 1단계는 조건 맞는 장면이 하나뿐이라 그냥 나온다.
- **시장 대본에서는 어떤 주문 화면으로도 바로 가는 길이 없다.** 선택지 자체가 없다(장면 끝은 `tower_visit`으로 돌아감).
- 시장 대본에서 오마이갓의 모든 줄에 `interest`(이름 옆 "이해관계 있음")가 붙고, 같은 장면에 반대 화자(알파)가 반드시 있다.

## 2. 날씨 대본 3개

`d1`은 첫날 `job_pick` 맨 앞에, `d2`는 둘째 날부터 `day2_remember`와 `job_pick`에 들어간다. **`d2`는 한 줄**이고, 어젯밤 "반죽 같이 하자" 약속(`flag:promised_dough`)을 먼저 받은 뒤 날씨로 이유를 댄다. 약속을 안 한 사람(쉬기를 안 누르고 떠난 사람)용 줄이 따로 있다.
알바 카드의 예상 수입(맑은 날 노점이 큰 값, 폭풍이면 배달이 큰 값, 편의점은 늘 그대로)이 사장님 말과 어긋나지 않게 썼다. 숫자는 쓰지 않았다.

### 2-1. sig_weather_storm (폭풍: 배달 대목, 노점 손님 없음)

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| sig_weather_storm | S04/S05 | bg_city_gate + weather_overlay | dialogue | 사장님 | `weather_id==storm and !flag:weather_hint_seen_today` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | d1 | 사장님 | 걱정 | 바람이 거세다. 노점엔 손님이 없겠어. | | |
| 2 | d1 | 사장님 | 기본 | 대신 배달은 대목이야. 다들 안 나가니까. | | |
| 3 | d2 | 사장님 | 걱정 | 어젯밤 반죽 약속은 미루자. 바람이 거세. | `flag:promised_dough` | |
| 4 | d2 | 사장님 | 걱정 | 바람이 거세다. 노점은 접고 배달이 낫겠어. | `!flag:promised_dough` | |

장면 끝 효과: `flag weather_hint_seen_today`.

### 2-2. sig_weather_clear (맑음: 노점 손님, "반죽 같이 하자")

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| sig_weather_clear | S04/S05 | bg_city_gate + weather_overlay | dialogue | 사장님 | `weather_id==clear and !flag:weather_hint_seen_today` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | d1 | 사장님 | 웃음 | 맑네. 노점에 손님 올 날씨야. | | |
| 2 | d1 | 사장님 | 기본 | 배달은 주문이 뜸할 거고. 카드 봐. | | |
| 3 | d2 | 사장님 | 웃음 | 맑네, {player_name} 씨. 약속대로 반죽 같이 하자. | `flag:promised_dough` | |
| 4 | d2 | 사장님 | 웃음 | 맑네, {player_name} 씨. 노점에 손님 올 날씨야. | `!flag:promised_dough` | |

장면 끝 효과: `flag weather_hint_seen_today`.

### 2-3. sig_weather_fog (안개: 길이 막혀 배달은 조금 더 받고 손님은 줄어든다)

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| sig_weather_fog | S04/S05 | bg_city_gate + weather_overlay | dialogue | 사장님 | `weather_id==foggy and !flag:weather_hint_seen_today` | 고정 | - | 1 |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | d1 | 사장님 | 기본 | 안개가 짙네. 손님은 줄고 길은 막혀. | | |
| 2 | d1 | 사장님 | 기본 | 배달은 더 쳐 줄 거야. 편의점은 그대로고. | | |
| 3 | d2 | 사장님 | 기본 | 반죽 약속은 미안한데, 안개라 배달이 낫겠어. | `flag:promised_dough` | |
| 4 | d2 | 사장님 | 기본 | 안개가 짙네. 손님은 줄고 배달이 낫겠어. | `!flag:promised_dough` | |

장면 끝 효과: `flag weather_hint_seen_today`.

## 3. 시장 대본 2개

시그널 타워(`tower_visit`)에서 부른다. 비트코인 변화(원화, 기간 `{btc_period}`)가 문턱을 넘은 날만 나온다. 화면 위쪽의 시장 한 줄("지구 시장: 비트코인 {btc_change}({btc_period}) · 코스피 {kospi_change}({kospi_period})")은 `tower_visit`이 이미 보여 준 뒤다.
이 장면은 **보기만 한다.** 사고파는 선택지도, 주문 화면으로 가는 단추도 없다. 장면이 끝나면 `tower_visit`으로 돌아가 알파의 "사고파는 창구가 없어요" 줄과 고지 문구·출처 줄이 이어진다.

### 3-1. sig_market_up (비트코인 하루 +3% 이상)

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| sig_market_up | S06 | bg_signal_tower | dialogue | 오마이갓, 알파 | `market_ok and btc_pct>=3.0` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | main | 오마이갓 | 놀람 | 봤지? 내가 간다고 했잖아! | | interest |
| 2 | main | 오마이갓 | 웃음 | 이 기세 쭉 간다! 두고 봐~ | | interest |
| 3 | main | 알파 | 기본 | 오늘 오른 게 내일을 알려 주진 않아요. 흔들림도 커요. | | |
| 4 | main | 알파 | 웃음 | 오늘 본 것만 적어 둘게요. | | |

장면 끝 효과: `var omg_quote="이 기세 쭉 간다!"; flag seen_market_up`. 선택지 없음(`tower_visit`로 돌아감).

### 3-2. sig_market_down (비트코인 하루 −3% 이하)

| 이름 | 화면 | 장소(배경) | display | 화자 | 조건 | 가중치 | 간격 | 하루상한 |
|---|---|---|---|---|---|---|---|---|
| sig_market_down | S06 | bg_signal_tower | dialogue | 오마이갓, 알파 | `market_ok and btc_pct<=-3.0` | 고정 | - | - |

| # | 구간 | 화자 | 표정 | 글 | 조건 | 표시 |
|---|---|---|---|---|---|---|
| 1 | main | 오마이갓 | 기본 | 떨어졌다고? 난 하나도 안 떨려! 진짜야! | | interest |
| 2 | main | 알파 | 걱정 | 왜 떨어졌는지는 말이 많아요. 단정하긴 일러요. | | |
| 3 | main | 알파 | 기본 | 오늘 본 것만 적어 둘게요. 이유는 나중에 봐요. | | |
| 4 | main | 오마이갓 | 웃음 | 쳇, 차분하긴. 사실 들고 있어서 속 타! | | interest |
| 5 | main | 알파 | 웃음 | 솔직해서 좋아요. 그래서 표시가 붙는 거고요. | | |

장면 끝 효과: `var omg_quote="떨어졌다고? 난 하나도 안 떨려! 진짜야!"; flag seen_market_down`. 선택지 없음.

### 3-3. 쓴 말과 뺀 말 (금융 감수 참고)

- 기획서 표의 "지금 안 타면 평생 후회!"와 "싸게 줍는 날!"은 **쓰지 않았다.** 오마이갓은 자랑("내가 간다고 했잖아")과 허세("난 하나도 안 떨려")로 큰소리만 친다. 사는 행동을 시키는 말은 없다. 내린 날은 "이런 날이 더 설레"를 빼서 저가 매수 권유로 읽히지 않게 했다.
- 오마이갓이 스스로 "걸러 들어"라고 하는 줄은 뺐다. 걸러 듣기는 알파의 말과 `tower_visit#note`(이해관계 설명)에만 둔다.
- 알파의 말은 "오늘 값이 내일을 알려 주지 않는다", "이유는 단정하기 이르다"처럼 일반 원칙만 말하고 숫자 해석은 하지 않는다.
- 두 대본 모두 오마이갓의 말이 뒤에 어떻게 됐는지는 **다음 날 수첩**(`day2_notebook`)에서 숫자 한 줄로만 보여 준다(맞았다 틀렸다 없음).

## 4. 이 문서에서 쓴 빈칸

`scenes.md` 3-1번 표가 전체 목록이다. 이 문서가 쓰는 것만 다시 적는다.

| 빈칸 | 쓰인 곳 |
|---|---|
| `{player_name}` | `sig_weather_clear#d2` 3·4번 줄. `{player_name} 씨`로 쓴다 |
| `{btc_change}`, `{btc_period}`, `{kospi_change}`, `{kospi_period}` | 시장 한 줄(`tower_visit`이 보여 줌). 이 문서의 대사에는 직접 쓰지 않았다 |
| `{omg_quote}` | 이 문서가 `var`로 저장하고, 날짜가 바뀔 때 `yesterday_omg_quote`로 옮겨 `day2_notebook`이 읽음 |

플래그: `weather_hint_seen_today`, `seen_market_up`, `seen_market_down`, `promised_dough`(읽기), `omg_quote`(글).
