# 휴대폰 "모스폰" 그림 (2026-12-16)
생성 `art-prompts/generate-phone.py`(codex, gpt-6-luna), 자르기 `crop-phone.py`. 원본 `아트/원본/phone/`(app_A, app_B 격자 2x2, wall_A 941x1672). 조사 `design/research/art-research-phone.md`.
배경화면: 돔 속 한국 동네 저녁, 돔 너머 지구, 강과 다리, 위·아래는 어둡고 단순. 한 번에 채택. 1040x1912로 키움(q80)과 520x956 판.
앱 그림: 흰 외곽 + 크림 면 + 노랑 포인트, 바탕 없음(바탕은 코드 단색 상자: 소식 #5D6BE0, 맛집 #FF9F43, 일자리 #2BA89B, 문자 #8B6CE0). 격자 2번 중 소식=A1, 맛집=B2, 일자리=B3(노랑 인물 명찰이 작아도 읽힘), 문자=A4.
알려 둘 점: 저녁 띠에 옅은 색 변화가 조금 있음(플랫 규칙에 약간 어긋남, 하늘 큰 면은 단색).

## 낮 배경화면 (2026-12-16)
생성 `art-prompts/generate-phone-day.py`(codex, gpt-6-luna), 원본 `아트/원본/phone/wall_day_A.png`(941x1672), 게임용 `wallpaper_day.webp`(1040x1912)·`wallpaper_day_520.webp`. 한 번에 채택: 위 40% 빈 하늘(글 읽힘), 강·다리·초록 언덕·돔 틀, 아래 정원 큰 면. 탑 없음(실제 명소 복제 회피). 사용자 말 "휴대폰 화면이 어두움"에 답.
