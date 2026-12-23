# 휴대폰 기기 그림 (2026-12-16)
사용자: "배경화면은 없는 걸로, 휴대폰 자체를 이미지로." 조사: `design/research/art-research-phone.md`.
- 지시문·후보 2색(A 따뜻한 은회색, B 진한 그래파이트): `art-prompts/generate-phone-device.py` (codex, gpt-6-luna). 화면은 초록, 바깥은 마젠타로 칠하게 한 뒤 `process-phone-device.py`로 둘 다 투명 처리·가장자리 번짐 제거·크기 맞춤·화면 구멍 좌표 측정.
- 채택: A 은회색. 어두운 UI(#2B2A28) 위에서 테두리가 또렷이 읽힌다(그래파이트는 바탕에 묻힘). 얇은 균일 선, 평면 1단 채색, 광택 없음.
- 알아둘 점: 카메라 구멍은 화면 안의 검은 점으로 불투명하게 남음(게임이 위 상태 줄 가운데를 비워 둘 것).
- 결과: `game/assets/art/phone/device.png`(1130x2280), `device_half.png`(565x1140), `device.json`.
