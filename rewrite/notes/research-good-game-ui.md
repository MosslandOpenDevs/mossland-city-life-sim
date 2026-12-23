# 조사: 좋은 게임 화면(UI)과 게임 흐름을 살리는 화면

- 만든 날: 2026-12-18
- 읽는 사람: 디렉터(사용자), 개발
- 범위: 좋은 게임 화면의 원칙, 흐름을 살리는 장치, 휴대폰 세로 화면, 장르 사례, 첫 사용자 안내, 콘텐츠가 늘 때의 구조, 흔한 실수, 사람의 눈과 손 기준(숫자), 우리 화면 점검표
- 표시: [확인 못 함]은 원문을 직접 읽지 못했거나 근거를 찾지 못한 내용이다. 출처 번호는 맨 아래 목록의 번호다.

### 용어 풀이 (처음 한 번만)

| 용어 | 뜻 |
|---|---|
| UI(유저 인터페이스) | 화면에 보이는 모든 조작 장치. 단추, 숫자, 막대, 메뉴, 창. 사용자가 물은 "돈 올라가고 수치 늘어나고, 버튼 크기·위치"가 모두 UI다. |
| UX(사용자 경험) | 그 화면을 쓰면서 느끼는 편함, 막힘, 재미 전체. |
| HUD(헤드업 디스플레이) | 게임 중 늘 떠 있는 상태 표시. 우리 게임의 맨 위 상태 줄. |
| 다이제틱(diegetic) | 게임 속 세계에 실제로 있는 물건으로 보여 주는 UI. 예: 캐릭터가 손에 든 휴대폰 화면. |
| 비다이제틱(non-diegetic) | 게임 세계 밖, 화면 위에 덧붙인 UI. 예: 체력 막대. |
| 주스(juice) | 누를 때 튀고, 숫자가 굴러가고, 소리가 나는 작은 반응들. 손맛. |
| 플로우(flow, 몰입) | 너무 쉽지도 어렵지도 않아 시간 가는 줄 모르는 상태. |
| 인지 부하 | 화면을 이해하느라 머리가 쓰는 힘. 적을수록 게임 자체에 집중한다. |
| 점진적 공개 | 처음엔 꼭 필요한 것만 보여 주고, 필요해질 때 하나씩 더 여는 방식. |
| PBBG | 브라우저에서 하는 글자 중심 경영·육성 게임. Torn, Kingdom of Loathing 등. |
| pt / dp / CSS px | 화면 밀도와 상관없는 길이 단위. 애플은 pt, 안드로이드는 dp, 웹은 CSS px. 휴대폰에서는 셋을 거의 같은 크기로 봐도 된다. |

---

## 1. 한 쪽 요약: 핵심 원칙 10개

1. **쓰기 쉬움과 하고 싶음, 둘 다 챙긴다.** 셀리아 오뎅은 게임 UX를 "쓰기 쉬움(사용성)"과 "계속하고 싶음(동기·감정·몰입)" 두 기둥으로 본다. 쓰기 쉽기만 해서는 재미가 생기지 않지만, 쓰기 어려우면 재미에 닿지도 못한다. [1][2]
2. **가장 중요한 것 하나가 가장 먼저 보이게 한다(정보 위계).** 사람은 화면 위쪽과 왼쪽부터 훑는다. 크기·굵기·색으로 1순위, 2순위를 나눈다. [10][27]
3. **한 화면의 덩어리는 4개 안팎.** 사람이 한 번에 머리에 담는 덩어리는 약 4개다. 정보는 묶어서 보여 준다. [28][29]
4. **다음에 할 일이 저절로 보이게 한다.** 목표 한 줄, 진행 막대, 추천 단추. 고민할 거리는 "무엇을 고를까"여야지 "어디를 눌러야 하나"가 되면 안 된다. [11][13]
5. **모든 행동에 즉시 반응한다(피드백).** 누르면 눌린 티, 돈이 바뀌면 바뀐 티가 나야 한다. 반응이 없으면 사람은 다시 누르거나 불안해한다. [5][6]
6. **연출은 크기를 사건 무게에 맞춘다.** 작은 일엔 작게, 큰 일(정산, 이사)엔 크게. 모든 것을 크게 터뜨리면 피곤하고 의미가 사라진다. [7]
7. **확인창은 드물게, 대신 구체적으로.** 되돌릴 수 없거나 큰돈이 드는 일에만 쓴다. 매번 뜨면 아무도 읽지 않는다. 창에는 결과를 적고, 단추에는 "예" 대신 하는 일을 적는다. [14][15]
8. **엄지가 닿는 곳에 자주 누르는 것을 둔다.** 자주 누르는 단추는 화면 가운데~아래, 읽기만 하는 정보는 위. 터치 크기는 최소 44pt(애플)·48dp(구글). [17][18][19][20]
9. **기능은 한꺼번에 열지 않는다(점진적 공개).** 처음엔 몇 개만, 하면서 하나씩 연다. 잠긴 기능은 "언제 열리는지"를 적어 보여 주면 목표가 된다. [21][22][24]
10. **콘텐츠가 늘어도 메인 화면은 늘리지 않는다.** 새 기능은 휴대폰 속 앱이나 하위 화면으로 넣는다. 알림 점(빨간 점)은 "지금 할 일"에만 쓴다. [25][26][31]

---

## 2. 주제별 본문

### 2-1. 좋은 게임 UI의 원칙

**두 기둥: 사용성과 몰입성**
- 오뎅(포트나이트 UX 책임자였고 『게이머의 뇌』를 썼다)은 게임 UX를 사용성(쓰기 쉬움)과 몰입성(계속하고 싶음)으로 나눈다. 몰입성은 다시 동기, 감정, 게임 흐름으로 나눈다. [1][2]
- 오뎅은 일반 앱과 게임의 차이를 이렇게 말한다. 앱은 일을 빨리 끝내게 돕고, 게임은 즐거움 자체가 목적이다. 그래서 게임은 일부러 "어려움"을 두지만, 그 어려움은 **게임 규칙**에 있어야지 **화면 조작**에 있으면 안 된다. [2]
- 사람의 지각, 주의, 기억에는 한계가 있다. 화면은 그 한계를 넘지 않게 짠다. [1][3]

**정보 위계와 한눈에 읽기**
- 사람은 화면을 처음부터 끝까지 읽지 않고 훑는다. 닐슨 노먼 그룹(NN/g)의 시선 추적 연구에서 휴대폰에서도 "F자" 훑기(위를 가로로 읽고, 조금 내려 짧게 또 읽고, 왼쪽을 따라 내려감)가 나온다. 단, 눈을 끄는 강한 단서가 없을 때 나오는 기본 패턴이다. [27]
- 결론: 가장 중요한 정보는 위쪽, 각 줄의 앞쪽에 둔다. 크기·굵기·색 대비로 순위를 분명히 한다.

**인지 부하 줄이기**
- NN/g는 인지 부하를 없앨 수는 없고, 쓸데없는 부하(이해를 돕지 않는 장식, 겹치는 링크, 의미 없는 글꼴 변화)를 줄이라고 한다. 방법 셋: 어지러움 줄이기, 이미 아는 모양 쓰기, 기억할 일을 화면이 대신하기. [3]
- 사람이 한 번에 붙들 수 있는 덩어리는 약 4개(코완 2001). 16자리 카드 번호를 4자리씩 끊어 쓰듯 묶어 보여 주면 쉬워진다. [28][29]

**다이제틱 UI와 비다이제틱 UI**
- 파게르홀트와 로렌존(2009)의 분류: 게임 이야기 안에 있느냐, 게임 공간 안에 있느냐로 네 가지(비다이제틱, 다이제틱, 공간형, 메타)로 나눈다. 체력 막대는 비다이제틱, 캐릭터가 보는 손목시계는 다이제틱이다. [8]
- 다이제틱 UI가 몰입에 좋다는 연구도 있으나, 비다이제틱 UI가 정보를 더 빨리 준다는 반론도 있어 결론은 아직 나지 않았다. [8]
- 우리 게임에 주는 뜻: "모스폰(게임 속 휴대폰)"은 다이제틱 UI의 좋은 자리다. 주식, 구인, 연애 메시지 같은 기능을 "주인공의 휴대폰 앱"으로 넣으면 세계관도 살고 메뉴도 정리된다. 상태 줄과 확인창은 비다이제틱으로 두는 편이 빠르고 정확하다.

**일관성**
- 같은 색은 같은 뜻, 같은 자리에는 같은 종류의 단추. 사람이 이미 아는 모양을 쓰면 배울 것이 줄어든다(톱니바퀴 = 설정). [3]
- 하단 메뉴는 늘 같은 자리, 같은 순서. 확인창의 "하기" 단추는 늘 같은 쪽.

**피드백(반응)과 상태 표시**
- 스윙크의 『게임 필』은 손맛을 "실시간 조작 + 공간 + 다듬기(polish)"로 정의한다. 다듬기가 물체의 무게감, 결과를 알려 준다. 스윙크 기준으로 턴제 게임은 "실시간 조작"이 없으니, 우리 같은 게임에서 손맛은 거의 **다듬기(반응 연출)**에서 나온다. [6]
- 요나손과 푸르호의 강연 "Juice it or lose it(주스를 넣든지 아니면 잃든지)"(2012)은 같은 게임에 튐, 흔들림, 소리, 숫자 연출을 더해 느낌이 확 달라지는 것을 보였다. [5]
- 반대 의견도 있다. 폴머 켈리는 연출을 과하게 쌓으면 몰입이 깨지고, 게임의 맥락을 생각하지 않게 된다고 했다. [7]
- 상태는 숨기지 않는다. 스타듀 밸리는 시계와 기력 막대만 늘 보여 주고, 체력 막대는 광산에 들어가거나 위험할 때만 나타난다. "필요할 때만 나오는 상태 표시"의 좋은 예다. [30]

**실패와 되돌리기**
- NN/g: 일상적인 행동에는 확인창을 쓰지 말고, 결과가 크고 되돌릴 수 없는 일에만 쓴다. 너무 자주 뜨면 사람이 읽지 않고 누른다. [14]
- 확인창은 "정말요?"가 아니라 무엇이 일어나는지 구체적으로 적는다. 단추도 "예/아니오" 대신 "삭제하기/그대로 두기"처럼 결과를 적는다. [14]
- 되돌리기(취소)가 가능하면 확인창보다 낫다. 스매싱 매거진은 확인창 대신 "되돌리기" 알림을 권한다. [15]
- [확인 못 함] 닐슨의 원래 글 "확인창은 남용하지 않을 때만 실수를 막는다"는 2차 인용만 봤다.

### 2-2. 게임 흐름(몰입)을 살리는 UI

**몰입의 조건**
- 제노바 첸의 "게임 속 플로우"(2007): 도전과 실력이 맞을 때 몰입한다. 너무 어려우면 불안, 너무 쉬우면 지루하다. 첸은 "선택을 핵심 활동 안에 넣어서 흐름이 끊기지 않게 하라"고 했다. [4]
- 화면에 주는 뜻: 메뉴 찾기, 창 닫기, 같은 확인 반복은 흐름을 끊는 "잡일"이다. 선택은 게임 판단(무엇을 할까)에만 쓰게 한다.

**다음 할 일이 저절로 보이게**
- 목표 한 줄: 숫자로 남은 거리를 보여 주면 행동 이유가 생긴다("반지하까지 340만 원 부족").
- 진행 막대: 목표가 숫자면 막대를 곁들이면 한눈에 읽힌다.
- 추천 행동: 첫 판에서 할 일이 많을 때, 지금 상태에 맞는 행동 하나를 강조한다. 단, 추천만 누르면 게임이 끝나 버리지 않게 "왜 추천하는지"를 짧게 적는다.
- 토른(Torn) 리뷰에서 나온 지적: 튜토리얼이 "기능이 어디 있는지"는 알려 주지만 "무엇부터 하면 좋은지"는 알려 주지 않아 새 사용자가 헤맨다. [11]

**누르는 횟수와 메뉴 깊이**
- 동물의 숲은 물건을 하나씩만 만들 수 있고, 같은 대사를 매번 넘겨야 메뉴에 닿는 점이 꾸준히 비판받았다. 같은 일을 반복하는 사람에게는 "한꺼번에 하기"와 "대사 건너뛰기"가 필요하다. [12]
- 원칙: 자주 하는 행동(밥, 알바, 잠)은 메인 화면에서 1~2번 누름으로 끝나야 한다. 메뉴 깊이는 3단계를 넘지 않게 한다. [확인 못 함: 3단계는 업계 관행이며 특정 연구 수치를 찾지 못했다]

**확인창: 쓸 때와 쓰지 말 때**

| 쓴다 | 쓰지 않는다(바로 하고, 결과를 알림으로 보여 줌) |
|---|---|
| 되돌릴 수 없는 일(집 계약, 퇴사, 주식 전부 팔기) | 매일 하는 작은 행동(밥, 잠깐 쉬기) |
| 큰돈이 나가는 일, 다음 날까지 시간이 크게 흐르는 일 | 결과가 작고 다시 할 수 있는 일 |
| 처음 한 번 해 보는 행동(결과를 배우게) | 두 번째부터 같은 행동(“다시 묻지 않기” 선택지) |

- 우리 게임의 확인창은 "시간·비용·상태 변화"를 보여 주므로 정보 가치가 높다. 다만 모든 행동마다 뜨면 금방 무시된다. 방법: (1) 단추 자체에 시간·비용을 작게 적어 두고 작은 행동은 바로 실행, (2) 큰 행동만 확인창. [14][15]
- 레인즈(Reigns)는 카드를 살짝 기울이면 선택지 글이 나오고, 놓기 전까지는 결정되지 않는다. "미리 보고, 손을 떼야 확정"이라 확인창 없이도 실수를 막는다. [9]
- 레인즈를 흉내 낸 작은 게임들의 댓글을 보면, 바뀔 수치를 점으로만 보여 주면 "오르는지 내리는지" 몰라 답답하다는 의견과, 너무 다 보여 주면 쉬워진다는 개발자 의견이 함께 있다. [확인 못 함: 원작 레인즈의 표시 방식은 직접 확인하지 못했다] [9b]

**보상 연출의 정도**
- 너무 적으면 밋밋하다. "주스" 강연이 보여 준 것처럼 같은 규칙도 반응이 있어야 손맛이 생긴다. [5]
- 너무 많으면 피곤하고 흐름이 끊긴다. [7]
- 실무 기준(정리):
  - 작은 일(밥, 알바 1회): 숫자 변화를 0.3~0.5초 안에 짧게(떠오르는 +/− 글자, 숫자 굴림). 화면을 막지 않는다.
  - 중간 일(첫 월급, 목표 달성): 1초 안팎, 소리 하나, 화면 일부 강조.
  - 큰 일(30일 정산, 이사): 전용 화면, 하지만 "넘기기"를 꼭 둔다.
  - 연출 중에도 다음 입력을 받는다(연출이 끝날 때까지 기다리게 하지 않는다).
  - [확인 못 함: 초 단위는 업계 관행으로 정리한 값이며 특정 연구 수치가 아니다]

### 2-3. 휴대폰 세로 화면 UI

- **잡는 법:** 후버(2013)는 1,333명을 관찰했다. 49%가 한 손, 36%가 한 손에 들고 다른 손으로 누름, 15%가 두 손이었다. 큰 폰은 두 손 사용이 늘지만, 설계는 가장 불편한 "한 손 엄지"에 맞춘다. [17]
- **엄지 영역:** 한 손일 때 편한 곳은 화면 아래 가운데 쪽, 대략 화면의 1/3이다. 위쪽 구석은 가장 닿기 어렵다. 다만 후버는 뒤에 "모두가 같은 방식으로 쥐지 않는다", "사람들은 가운데를 선호한다"로 고쳐 말했다. 엄지 영역을 절대 규칙이 아니라 경향으로 본다. [17][18]
- **터치 크기:** 애플 44×44pt, 구글 머티리얼 48×48dp(약 9mm)와 단추 사이 8dp. [19][20]
- **하단 메뉴(탭 막대):** 머티리얼은 하단 메뉴를 3~5개로 하고, 5개를 넘기면 단추가 너무 붙는다고 한다. 하단 메뉴는 가장 중요한 최상위 목적지만 넣는다. [25]
- **정보 밀도와 글자 크기:** 3장 "사람의 눈과 손 기준"에 숫자로 정리했다.

### 2-4. 장르 사례에서 배울 점

| 게임 | 잘한 점 | 못한 점·주의할 점 |
|---|---|---|
| BitLife(비트라이프) | 가운데 큰 "나이 먹기" 단추 하나로 진행. 할 일을 다 하면 그 단추를 누르는 단순한 고리. 글만으로도 쉽게 시작. [32][33] | 광고가 흐름을 자주 끊는다는 불만이 많다. 관계 막대에 글 설명이 없다는 지적. 메뉴를 접을 수 있게 해 달라는 의견. [32][33] |
| 스타듀 밸리 | 시계·돈·기력만 늘 보이고, 체력은 필요할 때만 나온다. 화면을 가리지 않는다. [30] | 음식 먹기 같은 일부 행동이 누르기 번거롭다는 지적. [30] |
| 동물의 숲(모여봐요) | 느긋한 분위기를 화면도 지킨다. | 하나씩 만들기, 매번 같은 대사, 보관함에서 바로 못 만드는 점이 반복 피로로 꼽힌다. 일부는 이 불편이 "천천히 하는 맛"을 만든다고 옹호한다. [12] |
| 카이로소프트 게임들 | 수십 년 같은 틀이라 한 번 배우면 다른 작품도 바로 한다. | 작품마다 기능을 더 얹어 화면이 잘게 어지러워졌고, 메뉴 오가기가 느리다는 리뷰가 반복된다. [34] |
| A Dark Room(어두운 방) | 처음엔 "불 피우기" 단추 하나. 하면서 단추와 화면이 하나씩 늘어난다. 새 단추 자체가 진행의 보상이 된다. 점진적 공개의 교과서. [21] | 느린 전개와 단조로운 화면이 지루하다는 평도 있다. [21] |
| Torn(토른) 등 PBBG | 브라우저 글자 게임으로 20년 넘게 운영. 휴대폰 화면에 꾸준히 손을 봤다. [11] | 튜토리얼이 "무엇이 있는지"만 알려 주고 "무엇부터"는 안 알려 줘 새 사용자가 우선순위를 못 잡는다. [11] |
| Kingdom of Loathing | 하루 행동 횟수(모험 40회)라는 단순한 자원 하나로 모든 행동을 묶었다. 글의 말투를 전부 같게 지켜 글 자체가 UI 역할을 한다. [35] | [확인 못 함: 화면 배치에 대한 구체적 분석 자료를 찾지 못했다] |
| Reigns(레인즈) | 좌우로 밀기 하나로 모든 결정을 한다. 화면 하나에 카드 하나. 네 가지 수치가 위에 늘 보인다. [9] | 결과 예고가 애매해 운에 맡기는 느낌이 든다는 의견(비슷한 팬 게임 댓글 기준). [9b] |
| 심즈 모바일 | 이벤트 구성은 호평. | 거의 모든 일에 대기 시간과 기력이 걸려 흐름이 끊긴다는 비판, 물건 놓기 UI가 불편하다는 지적. [36] |
| Hay Day(헤이 데이) | 밭을 문지르듯 끌어서 한 번에 수확. 같은 손짓을 여러 곳에 재사용. 강제 튜토리얼이 없다. 광고·팝업을 마구 붙이지 않겠다는 방향("크리스마스트리처럼 만들지 않기"). [26] | 사용자끼리 물건을 바꾸는 화면이 없어 바깥 게시판이 생겼다는 비판. [37] |

**참고 모음 사이트**
- Game UI Database(게임 UI 데이터베이스, gameuidatabase.com): 1,300개 넘는 게임의 화면 5만 5천 장 이상. 화면 종류(메뉴, 인벤토리, 정산 등)로 거를 수 있다. [38]
- Interface In Game(interfaceingame.com): 300개 넘는 게임의 화면과 영상. 휴대폰 게임은 적다. [39]

### 2-5. 처음 온 사람이 설명 없이 하게 만드는 법(온보딩)

- **하면서 배우게 한다.** 오뎅의 GDC 2016 강연 "게이머의 뇌 2부: 온보딩"은 뇌가 배우는 방식을 바탕으로 "직접 해 보는 튜토리얼"을 강조한다. 글을 읽는 것은 수동적 배움이라 효과가 낮다. [22][23]
- **점진적 공개:** NN/g는 덜 쓰는 기능을 뒤로 미뤄 주요 기능에 집중하게 하면 배우기 쉬움, 효율, 실수율 세 가지가 좋아진다고 한다. [24]
- **A Dark Room 방식:** 할 수 있는 것이 생길 때 단추가 생긴다. 새 단추가 곧 "새로 할 수 있게 됨"이라는 신호다. [21]
- **헤이 데이 방식:** 강제 튜토리얼 없이 시작. [26]
- **잠긴 기능, 보여 줄까 숨길까**
  - 숨기면 존재를 모른다. 회색으로 보여 주면 "앞으로 할 수 있는 것"을 배우고 목표가 된다. 단, 회색이면 반드시 "왜 안 되는지, 언제 되는지"를 적는다. [40]
  - 보였다 숨겼다 하면서 화면 배치가 밀리면 안 된다. [40]
  - 잠금을 "벌"처럼 보이게 하면 역효과다. 자물쇠·흐림 대신 "곧 열림: 첫 월급 후" 같은 초대 말투가 낫다. [41]
  - 정리: **규칙상 곧 열리는 것**(주식, 차)은 이름과 조건을 보여 주고, **스포일러가 되는 것**(숨은 결말, 특별 사건)은 숨긴다. [40]

### 2-6. 콘텐츠가 많아질 때 UI가 무너지지 않게

- **허브와 앱 구조:** 메인 화면은 "지금 이 장소에서 할 일"만. 직업, 창업, 주식, 연애, 업적은 모스폰 속 앱처럼 한 곳에 모은다. 하단 메뉴는 3~5개를 넘기지 않는다. [25]
- **"크리스마스트리"를 막는다.** 헤이 데이 팀은 광고·배너·팝업을 마구 달지 않겠다고 했다. 기능마다 메인 화면에 단추를 하나씩 붙이면 결국 트리가 된다. [26]
- **알림 점(빨간 점) 관리**
  - 빨간 점이 어디에나 있으면 사람이 무시한다("빨간 점 실명"). [31]
  - "해야 할 일"(답장, 마감)과 "참고용"(새 소식)을 다른 모양으로 나눈다. 점은 사용자가 그 일을 실제로 처리했을 때 사라져야 한다. [31]
  - 게임 사용자들도 "모든 새 표시 한 번에 지우기"를 원한다. [31]
- **카이로소프트의 교훈:** 같은 틀에 기능을 계속 얹으면 화면이 잘게 어지러워지고 메뉴 이동이 느려진다. [34]
- **규칙 정해 두기(제안):**
  - 새 기능을 넣을 때 "메인에 단추를 더하는가?"를 먼저 묻는다. 기본 답은 "아니오, 앱으로".
  - 한 화면의 큰 덩어리는 4~5개를 넘기지 않는다. [28]
  - 목록이 7~8개를 넘으면 묶음(분류 탭)이나 검색을 넣는다. [확인 못 함: 7~8개는 관행 값]

### 2-7. 흔한 실수 목록

1. 모든 행동마다 확인창. 사람이 읽지 않고 누르게 된다. [14]
2. 확인창이 "정말 하시겠습니까?"만 묻고 결과를 안 적는다. [14]
3. 누른 뒤 아무 반응이 없다(눌림 표시, 숫자 변화 없음). [5]
4. 작은 일에도 큰 연출을 넣고, 넘길 수 없게 한다. [7][12]
5. 색만으로 좋고 나쁨을 구분(빨강=감소, 초록=증가). 색약인 사람은 못 읽는다. [45][46]
6. 회색(잠긴) 단추에 이유를 안 적는다. [40]
7. 빨간 점을 여기저기 붙인다. [31]
8. 같은 일을 하나씩만 할 수 있게 하고, 같은 대사를 매번 넘기게 한다. [12]
9. 튜토리얼이 기능 위치만 알려 주고 "무엇부터"를 안 알려 준다. [11]
10. 기능마다 메인에 단추를 하나씩 더한다. [26][34]
11. 터치 크기가 44pt보다 작고, 단추끼리 붙어 있다. [19][20]
12. 화면 위쪽 구석에 자주 누르는 단추를 둔다. [17][18]
13. 밝은 바탕에 옅은 회색 글씨(대비 부족). [42]
14. 큰 숫자를 쉼표·단위 없이 그대로 쓴다(3400000). 
15. 대기 시간과 광고로 흐름을 계속 끊는다. [32][36]

---

## 3. 사람의 눈과 손 기준 (숫자 중심)

### 3-0. 우리 화면의 단위 바꾸기

- 우리 설계 화면은 세로 720×1280이고, 휴대폰에서는 폭 약 375 CSS px로 줄어 보인다.
- **줄어드는 비율 = 375 ÷ 720 ≈ 0.52.** 거꾸로 말하면 **휴대폰에서 1px(≈1pt)을 원하면 설계값은 약 1.92배**다.
- 아래 표의 "설계값"은 이 비율로 바꾼 값이다. 폭이 더 넓은 폰(412px 등)에서는 조금 더 크게 보인다.
- 지금 코드 값(game/ui/parts/ui_kit.gd)을 바꿔 보면: 본문 28 → 약 14.6px, 보조 26 → 약 13.5px, 제목 34 → 약 17.7px, 큰 숫자 44 → 약 22.9px, 단추 높이 72 → 약 37.5px, 칸 사이 12 → 약 6.3px.

### 3-1. 글자

| 항목 | 권장(휴대폰 화면 기준) | 우리 설계값(720 폭) | 지금 값 | 판단 | 근거 |
|---|---|---|---|---|---|
| 본문 | 16~17px(애플 기본 본문 17pt) | 31~33 | 28(≈14.6px) | 작다. 30~32로 키우기 권장 | [43] |
| 보조 글자(설명, 단위) | 최소 11pt(애플 최소). 실무는 12~13px 이상 | 24~26 | 26(≈13.5px) | 최저선. 더 줄이지 않는다 | [43] |
| 제목 | 20~22px | 38~42 | 34(≈17.7px) | 본문과 차이가 작다. 40 안팎 권장 | [43] 을 바탕으로 한 정리 |
| 핵심 숫자(현금, 정산 금액) | 24~28px, 굵게 | 46~54 | 44(≈22.9px) | 약간 작다. 48 안팎 | 정리값 |
| 줄 간격 | 글자 크기의 1.4~1.5배 | 같음(배수) | 확인 필요 | 여러 줄 대사·설명에 1.5배 | [44][47] |
| 문단 사이 | 글자 크기의 2배 이상 | — | — | 대사 문단 사이 | [44] |
| 자간 | 기본(0) 또는 살짝 넓게. 한글은 좁히지 않는다 | — | — | 프리텐다드 기본값 유지 | [47] |
| 한 줄 길이 | 영문 최대 약 80자. 휴대폰 본문 16px이면 한글 약 20자 안팎이 한 줄에 들어간다 | — | — | 문장을 짧게, 두 줄 넘으면 끊기 | [47] |

**한글 가독성**
- 한글 휴대폰 글꼴 연구는 글자 사이를 좁히지 말고 오히려 넓히는 편이 낫다고 결론 냈다. [47]
- 굵기: 본문은 보통(Regular~Medium), 숫자와 제목은 굵게(SemiBold~Bold). 얇은 글꼴(Light 이하)은 대비 계산이 맞아도 실제로 흐리게 보인다. [42]
- [확인 못 함] 한글 본문 크기의 국내 공식 권장 px 값은 찾지 못했다. 위 값은 애플 기준을 그대로 쓴 것이다.

**숫자 표기(큰 숫자 읽기 쉽게)**
- 큰 수는 덩어리로 끊어야 한 번에 읽힌다. [28]
- 권장: "3,400,000원"보다 **"340만 원"**. 만 원 단위가 넘으면 "만"을 쓰고, 억이 넘으면 "1억 2,300만 원".
- 바뀌는 숫자는 고정 폭 숫자(모든 숫자 폭이 같은 글꼴 설정)를 써야 숫자가 굴러갈 때 글자가 좌우로 흔들리지 않는다. [확인 못 함: 프리텐다드의 고정 폭 숫자 기능 지원 여부는 개발이 확인 필요]
- 늘고 줄어듦은 색과 함께 **+/− 기호**로 표시한다(색약 대비). [45][46]

### 3-2. 눈의 편안함

**명암 대비(WCAG 기준)** [42]

| 대상 | 최소(AA) | 더 좋음(AAA) |
|---|---|---|
| 본문 글자 | 4.5 : 1 | 7 : 1 |
| 큰 글자(약 24px 이상, 또는 굵게 약 18.5px 이상) | 3 : 1 | 4.5 : 1 |
| 단추 테두리, 막대, 아이콘처럼 글자가 아닌 UI | 3 : 1 | — |

**지금 색으로 계산한 값(직접 계산)**

| 짝 | 대비 | 판단 |
|---|---|---|
| 본문 글자 TEXT `1f2420` / 크림 바탕 BG `f4f1ea` | 약 15 : 1 | 아주 좋음 |
| 보조 글자 SUB `545b55` / 크림 바탕 | 약 6.2 : 1 | 통과 |
| 강조 ACCENT `2e6b4f` / 흰 카드 | 약 6.3 : 1 | 통과 |
| 경고 WARN `9c3f17` / 크림 바탕 | 약 5.9 : 1 | 통과 |
| **단추 테두리 LINE `d9d3c6` / 크림 바탕** | **약 1.3 : 1** | **부족.** 흰 단추가 크림 바탕에서 경계가 잘 안 보인다. 테두리를 진하게(예: 3:1 이상이 되는 회갈색) 하거나 단추 바탕을 더 대비 있게 |
| 흰 카드 `ffffff` / 크림 바탕 | 약 1.1 : 1 | 카드 구분이 약하다. 테두리나 그림자 없이 색만으로는 덩어리가 안 나뉜다 |

**크림 바탕, 흰 바탕, 어두운 모드**
- NN/g가 모은 연구: 시력이 정상인 사람은 대체로 밝은 바탕(검은 글씨)에서 더 잘 읽는다. 백내장 등 일부는 어두운 모드가 낫다. 참가자들은 차이를 스스로 느끼지 못했다. [48]
- 그래서 **기본은 밝은 바탕**, 어두운 모드는 나중에 선택지로. [48]
- 순백보다 살짝 누런 크림 바탕은 눈부심을 줄인다는 실무 의견이 많지만, 연구로 확인된 차이는 찾지 못했다. [확인 못 함] 지금 크림 바탕(`f4f1ea`)과 진한 글자 조합은 대비가 충분하니 유지해도 된다.

**색맹(색각 이상) 고려**
- 색만으로 뜻을 전하지 않는다(WCAG 1.4.1). 빨간 글씨만으로 "오류", 초록만으로 "증가"를 표시하면 안 된다. 글자, 기호, 아이콘을 함께 쓴다. [45]
- 엑스박스 접근성 지침과 게임 접근성 지침도 같은 말을 한다. 중요한 정보를 색 하나에만 의존하지 말 것. [46]
- 간단한 검사: 화면을 흑백으로 바꿔 봐도 구분이 되면 통과. [45]
- 우리 게임 적용: 체력·포만감·행복도 막대에 이름과 숫자가 붙어 있어야 한다. 변화 표시는 "+12", "−3,000원"처럼 기호를 넣는다.

**움직임 줄이기와 깜빡임**
- 휴대폰과 브라우저에는 "동작 줄이기" 설정이 있고, 웹은 `prefers-reduced-motion`으로 읽을 수 있다. 켜져 있으면 장식 움직임을 끄거나 짧게 한다. 큰 움직임은 어지럼, 메스꺼움을 일으킬 수 있다. [49]
- 1초에 3번 넘게 번쩍이는 연출은 쓰지 않는다(WCAG 2.3.1). [49]
- 5초 넘게 계속 움직이는 것은 멈출 수 있어야 한다(WCAG 2.2.2). [49]
- 우리 게임 적용: game/data/ui_motion.json의 연출 시간을 "동작 줄이기"일 때 0 또는 아주 짧게 바꾸는 스위치를 둔다. [확인 못 함: 고도 웹 내보내기에서 이 설정을 읽는 방법은 개발이 확인 필요. 자바스크립트 다리(JavaScriptBridge)로 `matchMedia`를 읽는 방식이 가능할 것으로 보인다]

### 3-3. 시선 흐름

- **먼저 보는 곳:** 위쪽, 그리고 각 줄의 왼쪽. 글이 많으면 F자로 훑는다. 강한 단서(크기, 색, 여백)가 있으면 그쪽으로 먼저 간다. [27]
- **휴대폰:** 화면 폭이 좁아 한 줄 안에서 많이 움직이지 않는다. 위 → 아래로 내려가며 굵은 것, 큰 것에서 멈춘다. [27]
- **중요한 정보 자리:** "지금 상태"와 "목표"는 위. "지금 할 행동"은 시선이 내려오다 멈추는 가운데~아래. 그래서 위는 읽기, 아래는 누르기로 나누면 눈과 손이 겹치지 않는다. [17][27]
- **한 화면 덩어리 수:** 4개 안팎(넉넉히 3~5). 덩어리 안의 항목도 묶어서 보이게 한다. [28][29]
- 우리 메인 화면은 상태 줄 / 목표 줄 / 장소·상황 / 행동칸 / 하단 메뉴로 **5덩어리**다. 상한에 붙어 있다. 더는 늘리지 않는다. 상태 줄과 목표 줄을 한 덩어리로 보이게 붙이면(같은 띠 안) 실제 체감은 4덩어리가 된다.

### 3-4. 손

**엄지 영역(한 손으로 쥘 때)** [17][18]

| 자리 | 엄지 닿기 | 쓰기 |
|---|---|---|
| 아래 가운데~가운데 | 쉬움 | 자주 누르는 단추(행동, 추천) |
| 맨 아래 띠 | 닿기는 쉬우나 가장자리라 정확도가 떨어지고, 시스템 제스처(홈 막대)와 겹친다 | 하단 메뉴. 단추를 넉넉히 크게 |
| 위쪽 | 어려움 | 읽기 전용 정보. 자주 누르지 않는 단추 |
| 위쪽 구석(특히 엄지 반대쪽) | 가장 어려움 | 설정, 닫기처럼 드문 것만 |

- 후버의 정확도 자료: 화면 가운데에서는 약 7mm면 맞히지만, 구석에서는 약 12mm가 필요하다. 위·아래 가장자리가 양옆보다 더 나쁘다. 스매싱 매거진 요약은 위쪽 11mm(약 42px), 아래쪽 12mm(약 46px)를 권한다. [18][50]

**터치 크기와 간격**

| 항목 | 권장 | 우리 설계값(720 폭) | 지금 값 | 판단 | 근거 |
|---|---|---|---|---|---|
| 단추 최소 크기 | 44×44pt(애플), 48×48dp(구글) | 84~92 | 높이 72(≈37.5px) | **작다.** 최소 88로 | [19][20] |
| 가장자리(위·아래 띠) 단추 | 약 42~46px | 80~88 | 하단 띠 104(≈54px) | 띠는 충분. 띠 안 단추도 이 높이 유지 | [50] |
| 단추 사이 간격 | 8dp 이상 | 16 이상 | 12(≈6.3px) | 조금 부족. 16으로 | [20] |
| 보이는 크기 < 누르는 크기 | 작은 아이콘도 누르는 영역은 48dp로 | — | — | 상태 줄 숫자 단추 등 | [20] |

**자주 누르는 단추와 위험한 단추**
- 자주 누르는 단추: 엄지가 편한 아래 가운데. 크고, 같은 자리.
- 위험한 단추(집 계약 확정, 퇴사, 전부 팔기, 삭제):
  - 자주 누르는 단추와 같은 자리에 두지 않는다. 습관처럼 연달아 누르다 실수한다. [14]
  - 단추 이름에 결과를 적는다("계약하기 −500만 원"). [14]
  - 아주 드물고 큰 일은 한 번 더 손이 가는 동작(길게 누르기 등)을 둔다. 자주 쓰면 그것도 습관이 되니 아주 드물 때만. [14]
  - 확인창 안에서 "하기"와 "그만두기"는 충분히 떼어 놓고, 위치를 모든 창에서 같게 한다.

**위·아래 안전 여백(노치, 제스처 막대)**
- 휴대폰 위에는 노치·카메라 구멍과 상태 표시줄, 아래에는 홈 막대(제스처 막대)가 있다. 애플은 이 영역(안전 영역)을 피해 내용을 두라고 한다. 고정 숫자 대신 기기에서 실제 값을 읽으라고 권한다. [51]
- 흔히 쓰는 값: iPhone 아래쪽 약 34pt. [확인 못 함: 애플 문서에서 숫자를 직접 확인하지 못했다] 웹은 CSS `env(safe-area-inset-bottom)`으로 읽는다.
- 우리 게임은 브라우저 안에서 열리면 브라우저가 위·아래를 대개 가려 준다. 하지만 전체 화면이나 홈 화면 추가(앱처럼 실행)로 열면 맨 아래 메뉴가 홈 막대와 겹칠 수 있다. 하단 메뉴 아래에 안전 여백(약 34pt ≈ 설계 65)을 두는 처리가 필요하다. [51]

### 3-5. 우리 메인 화면 점검(눈과 손 기준)

| 구역(위→아래) | 시선 기준 | 엄지 기준 | 판단과 고칠 점 |
|---|---|---|---|
| 상태 줄(이름, 날짜·시각, 현금 / 체력·포만감·행복도) | 가장 먼저 보이는 곳. 맞는 자리 | 위쪽이라 닿기 어려움 | 자리는 맞다. 다만 이름·현금이 단추(누르면 상세)라면 누르는 영역을 크게(설계 80 이상). 현금은 가장 크게, "만 원" 단위로. 세 수치는 막대 + 숫자 + 이름. |
| 목표 한 줄 | 상태 다음으로 보임. 좋다 | 누를 일 없음 | 상태 줄과 한 덩어리로 붙인다. 진행 막대를 곁들이면 한눈에 읽힌다. 남은 금액이 줄면 짧게 반응. |
| 가운데(장소, 상황, 추천 단추) | 시선이 내려오다 멈추는 곳 | 가운데는 정확도가 가장 높다 | 추천 단추가 화면에서 가장 눈에 띄는 단추여야 한다(색 채움). 추천 이유 한 줄. 상황 글은 두 줄 이내. |
| 장소별 행동칸 | 가운데~아래 | 엄지 편한 영역. 맞는 자리 | 단추 높이 72 → 88 이상. 단추에 시간·비용을 작게 적어 확인창 없이도 결과를 예상하게. 칸이 많으면 2열로 하되 한 단추 폭이 너무 좁지 않게(글자 6~7자가 한 줄에 들어가게). |
| 하단 고정 메뉴(이동·모스폰·집) | 늘 같은 자리. 좋다 | 닿기 쉬우나 아래 끝은 정확도 낮음, 홈 막대와 겹칠 수 있음 | 3개는 머티리얼 권장(3~5) 안이다. 띠 높이 104는 충분. 아래 안전 여백 추가. 앞으로 직업·주식·연애 등은 하단 메뉴를 늘리지 말고 모스폰 안 앱으로. |
| 확인창 | 결과(시간·비용·상태 변화)를 보여 줌. 좋다 | 확정 단추가 아래쪽이면 좋다 | 큰 일에만 띄운다. "하기" 단추 이름에 결과("알바하기 · 4시간 · +4만 원"). "그만두기"와 떼어 두기. |

---

## 4. 우리 게임 메인 화면·확인창·목록에 바로 적용할 점검표

예/아니오로 확인한다. "아니오"가 나오면 고칠 대상이다.

**메인 화면**
1. 처음 보는 사람이 3초 안에 "지금 돈이 얼마고, 목표까지 얼마 남았는지" 말할 수 있는가?
2. 화면에서 가장 눈에 띄는 단추가 지금 하기 좋은 행동(추천)인가?
3. 추천 단추 옆에 추천 이유가 한 줄로 있는가?
4. 자주 하는 행동(밥, 알바, 잠)이 메인 화면에서 1~2번 누름으로 끝나는가?
5. 화면의 큰 덩어리가 5개를 넘지 않는가?
6. 체력·포만감·행복도가 색뿐 아니라 이름과 숫자로도 읽히는가?
7. 행동을 하면 바뀐 숫자가 0.5초 안에 반응(+/− 글자, 숫자 굴림)하는가?
8. 연출이 나오는 동안에도 다음 단추를 누를 수 있는가?
9. 새 기능이 생겼을 때 메인에 단추를 더하지 않고 모스폰이나 하위 화면에 넣었는가?
10. 알림 점이 "지금 해야 할 일"에만 붙고, 처리하면 사라지는가?

**확인창**
11. 확인창이 되돌릴 수 없거나 큰 일에만 뜨는가(작은 일은 바로 실행)?
12. 확인창에 시간·비용·상태 변화가 숫자로 적혀 있는가?
13. 확정 단추 이름이 "예/확인"이 아니라 하는 일("계약하기")인가?
14. "하기"와 "그만두기" 단추가 충분히 떨어져 있고, 모든 창에서 같은 자리에 있는가?
15. 같은 행동을 두 번째부터는 확인 없이 할 수 있는 길이 있는가?

**목록(구인, 집, 앞으로의 주식·차 목록)**
16. 각 줄의 맨 앞에 가장 중요한 정보(이름과 핵심 숫자)가 있는가?
17. 할 수 없는 항목이 회색일 때 "왜 안 되는지, 언제 되는지"가 적혀 있는가?
18. 목록이 8개를 넘으면 분류 탭이나 정렬이 있는가?
19. 큰 금액이 "340만 원"처럼 만 단위로 적혀 있는가?

**사람의 눈과 손 기준**
20. 본문 글자가 휴대폰에서 16px 이상(설계 31 이상)인가?
21. 가장 작은 글자도 휴대폰에서 13px 이상(설계 25 이상)인가?
22. 여러 줄 글의 줄 간격이 글자 크기의 1.4~1.5배인가?
23. 모든 단추가 휴대폰에서 44px 이상(설계 88 이상)인가?
24. 단추 사이 간격이 휴대폰에서 8px 이상(설계 16 이상)인가?
25. 본문 글자 대비가 4.5:1 이상, 단추 테두리·막대가 3:1 이상인가?
26. 화면을 흑백으로 바꿔도 좋고 나쁨, 오르고 내림을 구분할 수 있는가?
27. 자주 누르는 단추가 화면 가운데~아래에 있고, 위쪽 구석에는 드문 단추만 있는가?
28. 하단 메뉴 아래에 홈 막대용 안전 여백이 있는가?
29. 기기의 "동작 줄이기"가 켜져 있으면 연출이 줄어드는가?
30. 1초에 3번 넘게 번쩍이는 연출이 없는가?

---

## 5. 출처 목록

1. Celia Hodent 인터뷰, "the importance of cognitive science and a UX framework", PocketGamer.biz — https://www.pocketgamer.biz/interview/76630/celia-hodent-on-the-importance-of-cognitive-science-and-a-ux-framework-to-improve-your-game/
2. "Design for Joy: Why Games Break Traditional UX Rules", Interaction Design Foundation — https://ixdf.org/literature/article/design-for-joy-why-games-break-traditional-ux-rules
3. "Minimize Cognitive Load to Maximize Usability", Nielsen Norman Group — https://www.nngroup.com/articles/minimize-cognitive-load/
4. Jenova Chen, "Flow in Games (and Everything Else)", Communications of the ACM, 2007 — https://khoury.northeastern.edu/~lieber/courses/csu670/f08/materials/p31-chen-flow-in-games.pdf
5. Martin Jonasson·Petri Purho, "Juice It or Lose It", GDC Vault — https://gdcvault.com/play/1016789/Juice-It-or-Lose
6. Steve Swink, 『Game Feel』 1장, CRC Press, 2008(강의 자료 공개본) — https://puccjogos.github.io/balanceamento-2017-1s/materiais/GameFeel_Chap1.pdf / 위키백과 "Game feel" — https://en.wikipedia.org/wiki/Game_feel
7. "Indies: Resist the urge to 'juice it or lose it'", Game Developer — https://gamedeveloper.com/design/video-indies-resist-the-urge-to-juice-it-or-lose-it-
8. "User Interface Design in Video Games"(Fagerholt·Lorentzon 2009 분류 소개), Game Developer — https://gamedeveloper.com/design/user-interface-design-in-video-games / Iacovides 외 HUD 연구 — https://discovery-pp.ucl.ac.uk/1470398/1/chip0179-iacovidesA.pdf
9. "How Reigns convinced two million people to swipe right", GamesRadar — https://gamesradar.com/how-reigns-convinced-two-million-people-to-swipe-right-to-rule-their-kingdom-and-captured-the-game-of-thrones-license / Emily Short, "Reigns" — https://emshort.blog/2016/08/20/reigns/
   - 9b. 레인즈풍 팬 게임 댓글(수치 표시 의견), itch.io — https://itch.io/post/12720236
10. "F-Shaped Pattern of Reading on the Web", Nielsen Norman Group — https://www.nngroup.com/articles/f-shaped-pattern-reading-web-content/
11. Torn 리뷰, MMOHuts — https://mmohuts.com/review/torn / MMOs.com — https://mmos.com/review/torn / PocketGamer 21주년 인터뷰 — https://www.pocketgamer.com/torn/twenty-one-years-interview
12. "Animal Crossing: New Horizons crafting system", Screen Rant — https://screenrant.com/animal-crossing-new-horizons-crafting-system-bad-boring/ / GameSpot 편의 기능 목록 — https://www.gamespot.com/articles/animal-crossing-new-horizons-9-qualityoflife-featu/1100-6477844/ / "Should players buy their own UI?", Game Developer — https://gamedeveloper.com/design/should-players-buy-their-own-ui-
13. "The Gamer's Brain, Part 2: UX of Onboarding and Player Engagement", GDC 2016 — https://gdcvault.com/play/1022951/
14. "Confirmation Dialogs Can Prevent User Errors (If Not Overused)", Nielsen Norman Group — https://www.nngroup.com/articles/confirmation-dialog/
15. "How To Manage Dangerous Actions In User Interfaces", Smashing Magazine, 2024 — https://www.smashingmagazine.com/2024/09/how-manage-dangerous-actions-user-interfaces
16. (결번)
17. Steven Hoober, "How Do Users Really Hold Mobile Devices?", UXmatters, 2013 — https://www.uxmatters.com/mt/archives/2013/02/how-do-users-really-hold-mobile-devices.php / "The Thumb Zone", Smashing Magazine — https://smashingmagazine.com/2016/09/the-thumb-zone-designing-for-mobile-users / Addy Osmani, "Modern Touch-Friendly Design" — https://addyosmani.com/blog/touch-friendly-design/
18. Steven Hoober, "Design for Fingers, Touch, and People, Part 3", UXmatters, 2017 — https://www.uxmatters.com/mt/archives/2017/07/design-for-fingers-touch-and-people-part-3.php / "Design for Fingers and Thumbs Instead of Touch", 2013 — https://uxmatters.com/mt/archives/2013/11/design-for-fingers-and-thumbs-instead-of-touch.php
19. Apple, "UI Design Dos and Don'ts"(44×44pt) — https://developer.apple.com/design/tips/
20. Google, "Touch target size"(48dp, 8dp 간격) — https://support.google.com/accessibility/android/answer/7101858 / Material "Spacing methods" — https://material.io/design/layout/spacing-methods.html
21. "Interface Lessons from A Dark Room", InformIT — https://informit.com/articles/article.aspx?p=2228802 / "Progress Is Power in A Dark Room", PopMatters — https://popmatters.com/182153-progress-is-power-in-a-dark-room-2495656410.html / 148Apps 리뷰 — https://www.148apps.com/reviews/dark-room-review/
22. 같은 강연 소개, Class Central — https://classcentral.com/classroom/youtube-the-gamer-s-brain-part-2-ux-of-onboarding-and-player-engagement-158058/642ff5042be47
23. "Text-Based Game Tutorials Don't Work", GDevelop — https://gdevelop.io/blog/improve-game-tutorials
24. "Progressive Disclosure", Nielsen Norman Group — https://www.nngroup.com/articles/progressive-disclosure/
25. Material Design, "Bottom navigation" — https://m1.material.io/components/bottom-navigation.html / Android "Navigation bar" — https://developer.android.com/develop/ui/compose/components/navigation-bar
26. "Behind the Success of Hay Day", Deconstructor of Fun, 2013 — https://www.deconstructoroffun.com/blog//2013/01/behind-success-of-hay-day.html / Udonis "Hay Day monetization" — https://www.blog.udonis.co/mobile-marketing/mobile-games/hay-day-monetization
27. "Text Scanning Patterns: Eyetracking Evidence", Nielsen Norman Group — https://nngroup.com/articles/text-scanning-patterns-eyetracking/ (그리고 [10])
28. Nelson Cowan, "The magical number 4 in short-term memory", Behavioral and Brain Sciences, 2001 — https://memory.psych.missouri.edu/assets/doc/articles/2001/cowan-bbs-2001.pdf
29. Jakob Nielsen, "Cognitive Load Is a Budget, Not an Enemy: Design for the Brain's 4 Chunks" — https://jakobnielsenphd.substack.com/p/cognitive-load
30. 스타듀 밸리 UI 분석: 위트레흐트대 미디어 자료 — https://greenmediography-test.wp.hum.uu.nl/media_objects/stardew-valley / UX 블로그 2016 — https://trialsanderrorsux.blogspot.com/2016/03 / 학생 분석 — https://mariip.edublogs.org/?p=289
31. "Beware Red Dot Blindness", Braze — https://www.braze.com/resources/articles/beware-red-dot-badging / "Badge notifications", UX Collective — https://uxdesign.cc/badge-notifications-why-everyone-wants-to-get-rid-of-them-decedb28b46d / Dolfy "notification badge problem" — https://www.dolfy.ai/blog/notification-badge-problem-red-dot-mobile-apps / EA 포럼 "One button to clear them all" — https://forums.ea.com/idea/battlefield-6-bug-reports-en/one-button-to-clear-them-all-/13126740
32. BitLife 평가 모음, Game Brain — https://gamebrain.co/game/bitlife-life-simulator / Common Sense Media — https://www.commonsensemedia.org/app-reviews/bitlife-life-simulator
33. BitLife 사용자 토론(나이 먹기 단추, 메뉴), AppleVis — https://applevis.com/comment/92179
34. 카이로소프트 리뷰: TouchArcade "Dream Town Island" — https://toucharcade.com/2023/06/27/dream-town-island-mobile-kairosoft-game-review-iphone-ipad-android/ / PocketGamer "Legends of Heropolis" — https://www.pocketgamer.com/legends-of-heropolis/review / Gamezebo "World Cruise Story" — https://www.gamezebo.com/reviews/world-cruise-story-review/
35. "2003: Kingdom of Loathing", 50 Years of Text Games — https://if50.substack.com/p/2003-kingdom-of-loathing / 위키백과 — https://en.wikipedia.org/wiki/Kingdom_of_Loathing
36. 심즈 모바일 리뷰: Shacknews — https://shacknews.com/article/103662/the-sims-mobile-review-waiting-on-this-world-to-change / Twinfinite — https://twinfinite.net/reviews/sims-mobile-review-worth-your-time/ / Deconstructor of Fun — https://www.deconstructoroffun.com/blog/2018/7/2/simz
37. "Player to player economies… how Hay Day did it badly", PocketGamer.biz — https://www.pocketgamer.biz/player-to-player-economies-why-mobile-needs-to-do-it-and-how-hay-day-did-it-badly
38. "Game UI Database relaunches… over 55,000 screenshots", Game Developer — https://gamedeveloper.com/design/game-ui-database-relaunches-with-new-features-video-support-and-over-55-000-screenshots
39. "Interface In Game", Gigazine — https://gigazine.net/gsc_news/en/20210511-interface-in-game / Super Jump 리뷰 — https://medium.com/super-jump/a-great-resource-for-game-ui-design-2aebb1f36da3
40. "Hidden vs. Disabled In UX", Smashing Magazine, 2024 — https://smashingmagazine.com/2024/05/hidden-vs-disabled-ux/ / Choice of Games 포럼 — https://forum.choiceofgames.com/t/preference-hidden-choices/26151
41. "Turning Locks into Gifts", Growth Designers — https://growth-designers.beehiiv.com/p/newsletter-august-shane-fontane-turning-locks-into-gifts-a-better-way-to-upgrade
42. W3C, "Understanding SC 1.4.3 Contrast (Minimum)" — https://www.w3.org/WAI/WCAG21/Understanding/contrast-minimum / MDN "Color contrast" — https://developer.mozilla.org/en-US/docs/Web/Accessibility/Understanding_WCAG/Perceivable/Color_contrast
43. Apple Human Interface Guidelines, "Typography"(iOS 기본 17pt, 최소 11pt) — https://developer.apple.com/design/human-interface-guidelines/typography
44. W3C, "Understanding SC 1.4.12 Text Spacing" — https://www.w3.org/WAI/WCAG21/Understanding/text-spacing
45. W3C, "Understanding SC 1.4.1 Use of Color" — https://w3.org/WAI/WCAG22/Understanding/use-of-color.html / Texas Tech "Color" — https://www.ttu.edu/accessibility/digital-accessibility/accessibility-topics/color.php
46. Game Accessibility Guidelines, "Ensure no essential information is conveyed by a fixed colour alone" — https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-fixed-colour-alone/ / Xbox Accessibility Guideline 103 — https://devdocs.xbox.com/gaming/accessibility/xbox-accessibility-guidelines/103
47. Chrome 개발자 "타이포그래피" 안내(한국어) — https://developer.chrome.com/docs/modern-web-guidance/guides/visual-design/typography?hl=ko / 한글 모바일 글꼴 연구(KoreaScience) — https://koreascience.kr/article/JAKO202325051029868.pdf
48. "Dark Mode vs. Light Mode: Which Is Better?", Nielsen Norman Group — https://www.nngroup.com/articles/dark-mode/
49. web.dev, "Animation and motion" — https://web.dev/learn/accessibility/motion / W3C "Three Flashes or Below Threshold" — https://www.w3.org/WAI/WCAG21/Understanding/three-flashes-or-below-threshold
50. "Accessible Target Sizes Cheatsheet", Smashing Magazine, 2023 — https://smashingmagazine.com/2023/04/accessible-tap-target-sizes-rage-taps-clicks/
51. Apple Human Interface Guidelines, "Layout"(안전 영역) — https://developer.apple.com/design/human-interface-guidelines/layout / Apple "safeAreaLayoutGuide" — https://developer.apple.com/documentation/uikit/uiview/safearealayoutguide

- 출처 개수: 번호 50개(16번 결번), 실제 웹 문서 약 80개.
- 직접 읽은 원문: NN/g 확인창 글, IxDF 오뎅 글, Game Developer 켈리 글. 나머지는 검색 결과 요약으로 내용을 확인했다. 원문 확인이 중요한 수치(애플 17pt·11pt, WCAG 4.5:1·3:1, 머티리얼 48dp·8dp, 후버 7mm·12mm)는 둘 이상의 출처가 같은 값을 말했다.
