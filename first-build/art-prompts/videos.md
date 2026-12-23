# 영상(클링 AI) 1차 — 2026-12-15

도구: 클링 AI. 소리 끔, 1080p. 첫 장은 `game/assets/art/*.webp`를 PNG로 바꿔 올림.
공통 지시문 골격(영어): "그림 그대로, 평면 2D 웹툰풍, 카메라 고정/아주 느린 밀기. 작은 움직임만. 새 물건·변형·크기 변화 금지."

| 이름 | 모델 | 길이 | 크레딧 | 결과 |
|---|---|---|---|---|
| title_loop (intro_night, 첫=끝) | kling-video-v3_0 | 8초 | 64 | 채택. 별·지구·가로등 안정, 이음매 문제 없음 |
| alley_loop (place_npc_alley, 첫=끝) | kling-video-v3_0 | 8초 | 64 | 채택. 리어카 김, 전구, 담쟁이 |
| basement_loop (room_jjokbang, 첫=끝) | kling-video-v3_0 | 8초 | 64 | 채택. 전구 흔들림, 창으로 발 지나감 |
| ev_first_pay | kling-video-v3_0_turbo | 5초 | 50 | 채택. 얼굴 안정, 배경이 천천히 밀림 |
| ev_collapse | turbo | 5초 | 50 | 채택. 인물 안정 |
| ev_shop_closed | turbo | 5초 | 50 | 채택. 인물 안정 |
| ev_rebirth | turbo | 5초 | 50 | 조건부 채택. 카메라 밀기와 몸 기울임이 큼, 크기 흔들림은 못 봄 |

합계 392 크레딧. 원본 mp4: `아트/원본/영상/`(git 제외). 게임용 ogv·webm: `game/assets/video/`. 검수 장면 모음: `테스트/아트/영상/*_sheet.png`.
