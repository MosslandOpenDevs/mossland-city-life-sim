# 정보판 아이콘 3종 + 주인공 표정 5종 (시안, 2026-12-17)

도구: `sprite-gen gen --provider codex --model gpt-6-luna --transparent` (호출당 1장). 시험 판은 `테스트/아트/정보판아이콘/`(저장소 밖). 채택 전.
화풍 기준: `game/assets/art/icons/job_stall.png`(아이콘 참고 이미지), `game/assets/art/people/player_face.png`(얼굴 참고 이미지).

## 아이콘 공통 문구
2D webtoon-style game icon, single object centered, clean uniform medium dark-brown outline, flat 1-step cel coloring, warm saturated flat colors, NO shadow, NO gradient, NO gloss, NO 3D, no text, square, fills about 80% of canvas, transparent background. Match the style of the reference icon.

- home: Small cute house icon: a semi-basement one-room home, tiny half-underground window at ground level with a warm lit glass, small door with steps, red-orange roof.
- job: Street-food stall work icon: a small green apron with a pair of metal tongs crossing over it, plus a small tray of grilled snacks.
- clock: Small round tabletop alarm clock, cream face, simple hands, two small bells on top, little feet.

## 표정 공통 문구 (player_face.png를 --ref로 편집)
Edit the reference image: keep the exact same character, same hair, same mint hoodie, same line style, same framing, same head size and position, same square canvas, transparent background, no shadow. Change ONLY the facial expression: (아래)
- ok: calm neutral expression, mouth closed in a flat gentle line.
- tired: droopy half-closed eyelids, furrowed brows, small sweat drop, mouth slightly down.
- hungry: eyes looking down wistfully, mouth slightly open with a tiny drool, one hand holding the stomach.
- stressed: furrowed brows, tense frowning mouth, eyes narrowed, small sweat drop; no cloud.
- good: 첫 시도("happy bright smile with open mouth")는 긴 머리 다른 인물이 나와 버림. 다시 "same short brown side-parted hair (NO long hair, NO ribbon, NO braid) ... gentle closed-mouth smile with softly curved happy eyes"로 원본에 거의 같게 복사하라고 해서 성공.

## 메모
- 원본이 웃는 얼굴이라 "좋음"은 열린 입 웃음 대신 눈웃음 + 다문 미소로 구분.
- 출력은 1254 정사각이라 512로 줄임. 아이콘은 여백을 맞춰 가운데 정렬.
