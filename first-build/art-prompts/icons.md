# 아이콘 (2D 웹툰풍, 2026-12-15)
생성: `art-prompts/generate-icons.py`(codex, gpt-6-luna, 4x4 격자 16개를 마젠타 바탕으로). 격자 A(바·띠·탈것), B(날씨·일·밥·덤)를 각 2번 뽑아 A2, B2를 채택. 원본 격자는 `아트/원본/icons/`.
공통 문구: 웹툰풍 또렷한 선 + 셀 채색, 그림자 한 단계, 그라데이션·광택·3D·글자 금지, 마젠타·분홍·보라 금지.
채택 이유: 1번 판(A1, B1)은 선이 더 굵고 칸마다 굵기가 달랐다. 2번 판은 갈색 외곽선 굵기와 채색이 한 벌로 맞았다. 오로라는 초록·청록 띠(보라는 키색 충돌로 금지).
자르기: 마젠타 키 제거 + 번짐 보정, 128x128 투명 PNG, 여백 6px.
이름: 일 job_stall/delivery/cafe, 밥 food_bungeoppang/gukbap/bunsik. 데이터(jobs.json, food.json)의 노점 돕기·배달·카페, 붕어빵·국밥·분식과 일치.
덤(요청 밖): job_conv(편의점 알바), food_dosirak, lock, car, weather_rain.

## 추가 아이콘 (2026-12-16): diary(수첩), ask(묻기), timer(시계), debt(빚·외상), signal_tower(시그널 타워)
조사 `design/research/art-research-alley-cafe-icons.md`. 3x2 시트 2장 중 a 채택(b는 광택 하이라이트가 있어 탈락). 스크립트 `generate-alley-cafe-icons.py`, 자르기 `crop-alley-cafe-icons.py`. 원본 `아트/원본/icons/격자C_수첩묻기시계빚타워.png`.

## 골목 카페 장소 그림 (2026-12-16)
place_alley_cafe.webp. 후보 a(바가 가운데를 가림)·b(바는 오른쪽, 가운데 바닥이 비어 주민 자리 확보) 중 b 채택. 원본 `아트/원본/places/place_alley_cafe.png`.
