# 타이틀 그림 (2026-12-16)
근거: `design/research/art-research-title-screen.md`. 모델 codex gpt-6-luna. 생성 스크립트 `art-prompts/generate-title.py`(배경), 로고는 `sprite-gen logo`.

## 배경 `game/assets/art/intro/title_bg.webp` (720x1280, 원본 941x1672 = `아트/원본/intro/title_bg_원본.png`)
후보 a(하늘 비움, 도시 작음) / b(강이 바다로 굽이, 오후 빛) / c(대각선 다리). **b 채택**: 도시·강·바다 트임이 가장 크고 돔 틀 선이 제일 또렷, 아래 10%는 구름 안개로 차분. 위 40%는 하늘 + 가장자리 구름뿐이라 로고가 읽힘.
공통 지시문: 부드러운 애니메이션 배경풍 단순 웹툰 배경, 구름 위 높은 곳 맑은 낮, 위 40% 하늘만, 아래 넓은 도시·강·다리·바다(탑·랜드마크 없음), 얇은 돔 틀, 글자·사람 없음.

## 로고 `game/assets/art/intro/title_logo.png` (1200x266, 투명, 원본 `아트/원본/intro/title_logo_원본.png`)
글자 확인 통과("모스랜드시티"). 후보 a(평면 크림+갈색 테두리+그림자 한 단) / b(금속 3D 금색: 지시 위반) / c(붓글씨풍). **a 채택**: 지시한 평면 웹툰 글씨와 가장 맞고 획이 두꺼워 작게 줄여도 읽힘. c는 대안.
스타일 지시문: flat 2D Korean webtoon lettering, thick rounded cream (#F6EBD3) letters, dark brown (#4A2E1F) outline, single flat solid brown drop shadow, no gloss/gradient/3D.

## 배경 2차 (화려하게) 2026-12-16
지시문·후보 a/b/c는 `art-prompts/generate-title-background-2.py`. **b 채택**(`title_bg.webp` 720x1280, 원본 `아트/원본/intro/title_bg_원본.png` 941x1672, 1차 옛판 `title_bg_1차_옛판.webp`).
이유: 위 30%가 가장 깨끗한 하늘이라 로고가 읽히고, 한옥 기와·공중 정원·폭포·다리·강·바다·돔 틀·지구·새 떼가 모두 들어 감. a는 도시가 어둡고 로고 자리에 햇살 줄기가 걸림, c는 구름이 위쪽에 많아 로고와 겹침.

## 로고 다시 뽑기 2026-12-17 (두꺼운 글씨 + 깔끔하게)
`sprite-gen logo --provider codex --model gpt-6-luna --text 모스랜드시티 --subtitle "MOSSLAND CITY" --language Korean --style ...`. 결과 `테스트/아트/타이틀/로고후보_a~d3.png`, 비교 `로고후보_비교.png`(새 배경 위 27%, 폭 80%). 글자 확인 모두 통과.
공통 지시: flat 2D, 아주 굵은 한글, 질감·균열·번짐·광택·그라데이션·리본·이끼 금지, 테두리 1겹 + 단색 입체 1겹까지, 영문줄은 가늘고 자간 넓은 단색.
- a 노랑 #FFC400 + 숯 #2B2B2B 테두리·입체 / b 노랑 + 진초록 #1F4A2A(1차는 이끼 판이 나와 버리고 한 번 더 뽑음) / c 크림 #F6EBD3 + 초록 테두리 + 노랑 입체
- d1 윗줄 영문, 아래 두 줄 한글 흰/노랑 + 얇은 남색 테두리(2차 뽑기에서 한 줄 둥근 글씨로 나와 레이아웃 실패) / d2 흰/이끼초록 #3E8E41 + 얇은 남색 테두리(양호) / d3 흰/노랑, 테두리·그림자 없음(밝은 배경에서 노랑이 구름에 묻힘)
