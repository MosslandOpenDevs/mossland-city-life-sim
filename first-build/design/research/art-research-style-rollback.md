# 그림자료: 화풍 되돌리기 (2026-12-16, 시험판)

사용자: 처음 화면 예시 그림이 "더 만화 같아. 지금 거는 실사와 만화의 중간쯤. 그때가 더 좋다."
본 그림: 기준 = `테스트/아트/화면예시/재료/`(알파리포터, 박오마이갓, 주인공, 배경_시그널타워). 지금 = `game/assets/art/people/*.webp`, `places/`.
조사 방법은 두 벌을 직접 나란히 보고 비교한 것이다(추측 아님). 실제 대상 조사: 한국 로맨스·일상 웹툰의 인물 표현(얼굴을 단순화한 선화, 평면 채색)과 부드러운 애니메이션 배경풍 배경(빛 번짐, 맑은 파스텔). 우리 화면에서 인물은 폭 약 480~720px, 배경은 화면 전체(1080x1920)로 보인다.

## 차이표
| 항목 | 기준(처음) | 지금(실사 쪽) |
|---|---|---|
| 선 | 가늘고 또렷한 검정 외곽선, 균일. 옷 안쪽 선은 더 가늘게 | 굵고 거칠고 군데군데 끊기는 외곽선, 안쪽 선이 많음 |
| 명암 | 평면 채색 + 그림자 1단(옷), 머리카락만 부드러운 하이라이트 | 2~3단 그림자, 주름마다 음영, 질감 브러시 |
| 얼굴 | 매끈한 피부, 코는 선 하나와 그림자 한 조각, 입은 선+입술 한 덩어리, 주름·잡티 없음 | 눈가·입가 주름, 피부 결, 코와 턱에 입체 음영(사진에 가까움) |
| 눈 | 크고 맑은 눈, 진한 윗 속눈썹선, 흰자·홍채·하이라이트 단순 | 작고 사실적인 눈, 눈꺼풀 접힘과 눈밑 음영 |
| 몸 | 옷이 단순한 덩어리, 이상적인 비율(웹툰 8등신쪽) | 현실 체형, 옷 주름·니트 올 하나하나 |
| 색 | 맑고 채도 높음(남색, 주황, 하늘색), 색 수 적음 | 탁하고 갈색·올리브 기운, 색이 많이 섞임 |
| 배경 | 부드러운 애니메이션 배경풍: 부드러운 빛 번짐, 파스텔 하늘, 큰 면 + 먼 곳은 안개로 단순화 | 소품·벽돌·잎 하나하나 그린 고밀도, 대비 강함, 눈이 쉴 곳 없음 |
| 분위기 | 로맨스 웹툰 | 일러스트와 사진 사이 |

## 처음 화풍을 다시 낼 지시문 (인물)
`Modern Korean romance-webtoon character, smooth clean skin with no wrinkles or pores, simplified face (single-line nose, soft lips, large clear eyes with a bold upper lash line), thin crisp uniform black outline, flat cel colors with only ONE soft shadow tone, no fabric texture, no knit weave detail, bright clear saturated colors, idealized proportions, like a webtoon cover.`
나이 든 인물도 주름 대신 눈꼬리와 입꼬리, 머리 모양으로 나이를 보인다(웹툰은 얼굴 선이 매끈한 채로 중년을 그린다).

## 지시문 (배경)
`Soft anime background painting: large clean color shapes, thin delicate line only on edges, pastel sky with gentle light bloom, distant buildings simplified into hazy shapes, few readable props, no rough brush texture, no hyper detail, warm clear light.`

## 꼭 지킬 것 / 피할 것
- 꼭: 선 가늘게 하나로, 그림자 1단, 맑은 채도, 얼굴 매끈, 직업 소품은 유지(집게, 붕어빵 봉지).
- 피함: 사진 같은 질감, 주름, 니트 올, 번쩍이는 하이라이트 여러 겹, 거친 브러시.
- 기준 그림(알파리포터)을 `--ref`로 넣어도 얼굴이 닮게 끌려오면 안 된다: "화풍만 따르고 얼굴은 다른 사람"이라고 명시.
