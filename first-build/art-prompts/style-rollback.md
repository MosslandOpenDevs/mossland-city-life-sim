# 화풍 되돌리기 (2026-12-16 사용자 확정: "네, 이 화풍으로")

- 기준: 처음 화면 예시 그림(알파리포터, 시그널타워 배경). 차이표·지시문은 `design/research/art-research-style-rollback.md`.
- 방법: `--ref` 2장(기준 그림 + 지금 그림) + 짧은 지시문(주름 없음, 한 줄 코, 큰 눈, 가는 균일 선, 그림자 1단, 맑은 채도). 스크립트 `generate-style-rollback.py`(프롬프트 전부 들어 있음), 후보 시트 `style-rollback-sheet-2.py`, 적용 `apply-style-rollback.py`. 시험 후보는 `테스트/아트/화풍되돌리기/후/`.
- 옛 판: `아트/원본/옛화풍/`(people, places, events, intro).
- 채택: 인물 boss c(나이 보이게 두 번째 뽑음), alpha a, bank a(b는 몸이 작아져 탈락), doctor b, interviewer a, park a / 장소 npc_alley a(리어카 화면 1/3 이상), citygate a, signal_tower b, agora a(언덕 탑 없음), bridge_gate a(맑은 낮), bank a, convenience a, gukbap b, hospital a, room_jjokbang c(a·b는 멋진 방으로 바뀌어 탈락, 지하 쪽방 그대로), room_oneroom a, room_apartment a / 사건 first_pay a, big_loss a, big_win a(등 보임), collapse b, hospital_bed b(얼굴 가림), ledger a, moving b(얼굴 가림), rebirth c(a·b는 긴 머리 여자로 바뀌어 탈락), shop_closed a, stall_open a / intro a.
- 얼굴 흔들림: 인물은 사람당 한 장이라 해당 없음. 알파리포터는 기준과 같은 사람으로 확인.
