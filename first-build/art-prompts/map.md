# 도시 지도 그림 (2026-12-15)

모델: codex gpt-6-luna, 2장 중 map_2 채택 (구역 7곳이 떨어져 읽히고, 붕어빵 리어카·안테나 탑·강 다리가 또렷함. map_1은 건물이 서로 붙어 이름표 자리가 좁음).

## 지도 프롬프트
```
A game world map illustration of a Korean neighborhood inside a space colony dome, seen from a high isometric three-quarter top-down view, like a mobile city-builder game map. Square-ish composition. 2D Korean webtoon style: clean ink outlines with flat cel shading, bright warm early-evening golden light, no night, no text, no letters, no UI. Seven distinct landmark buildings, each spread apart with open ground between them: (1) bottom-left-center: Korean hanok-roof narrow alley with a small fish-shaped bun (bungeoppang) street cart; (2) center: a grand stone arch gate with a train station, warm lamps; (3) top-center: a tall slender signal tower with antennas and dish; (4) left-upper: a round domed plaza hall with columns, a circular plaza; (5) right-lower: a bridge crossing a blue river; (6) right-upper: factory-like engine room with chimneys, pipes and gears; (7) bottom: a museum with pillared facade. Paved roads, a subway rail line, and a river connect the landmarks. Trees and street lamps, green rooftop gardens. The far edges fade to a soft glass-dome sky; the ground is a floating island-like city plate on a soft pale background.
```

## 이끼 덮개 프롬프트 (--transparent)
```
A single game overlay sprite: a lush mound of green moss with hanging vines and small leaves, covering a rounded square area like a green blanket seen from a high isometric angle, mysterious "locked area" cover. 2D Korean webtoon style, clean ink outlines, flat cel shading, soft yellow-green and deep green, a few tiny white flowers. Centered, isolated on a perfectly flat solid pure magenta (#FF00FF) background, no text, no shadow on the background.
```

좌표는 원본 1254x1254 픽셀로 재서 0~1 비율로 game/assets/art/map/zones.json에 넣음. 확인: 테스트/아트/지도/좌표확인.png

---

# 넓은 세계 지도와 장소 배경 다시 (2026-12-16)

근거: `기획/조사/그림자료_넓은세계.md`. 생성 스크립트와 전체 프롬프트: `art-prompts/generate-wide-world.py`. 모델 codex gpt-6-luna, 각 2장.

## 세계 지도 → world_map_b 채택
- 이유: 서울 뼈대에 더 맞음(강 남쪽에 호수 공원, 북쪽 산밑 한옥 마을, 궁 광장이 동쪽), 큰 건물 비율이 낮고 숲·작은 집 반복이 넓음. a는 놀이공원이 강 북쪽이라 뼈대와 어긋남.
- 원본 941x1672 → 2160x3840(란초스 + 약한 선명화). 원본 `아트/원본/map/world_map_raw.png`, 키운 판 `world_map_2160.png`.
- 좌표 `game/assets/art/map/world_zones.json`(7구역 + 임시 동네 20곳), 확인 `테스트/아트/지도/세계좌표확인.png`.

## 안개 덮개 → fog_cover.png (--transparent, 1장)
옛 이끼 덮개(moss_cover)는 45도 상자 모양이라 위에서 본 넓은 지도에 안 맞아 새로 뽑음.

## 배경 채택
- place_npc_alley: b. 시장 아치·버스정류장·횡단보도·4차선, 리어카 왼쪽 1/3, 김. a는 원경 탑이 실제 남산 탑과 똑같아 뺌.
- place_agora: a. 넓은 돌 광장·분수·궁문·둥근 회관. b는 실제 서울 초고층 빌딩이 그대로 보여 뺌.
- place_bridge_gate: a. 큰 사장교와 넓은 강, 노을, 앞을 가리는 것 없음.
- place_citygate: b. 아치 유리 역사, 고가 열차, 원경에 강과 다리까지 보여 지도와 이어짐.
- place_signal_tower: 1차 a·b 모두 탑이 실제 남산 탑(빨강·흰 줄 안테나)이라 탑을 "이끼색 판을 두른 격자 탑 + 빛 고리 3개 + 접시 안테나"로 바꿔 다시(c, d).
- 시그널 타워 2차 → c 채택(탑이 크고 강·다리 전망이 넓음). 프롬프트:
```
Clean Korean webtoon style: crisp line art and flat cel shading, visual novel look. Vertical 2:3 portrait illustration. Hilltop observation plaza with a railing. On the right rises an original sci-fi signal tower: a slim white lattice mast wrapped in moss-green panels, three floating halo rings with soft cyan light, a big dish antenna near the top; not a real-world landmark, no red-white stripes. Beyond the railing you look down over a vast city: office towers, a very wide river with several bridges, a new downtown across the river, mountains far away. Clear late afternoon sky with soft clouds filling the top third; only a faint thin dome frame line very high in the sky. Airy and wide. Keep the bottom third as open pavement. No people, no text, no logos.
```
- 옛 그림: `아트/원본/옛판/`(npc_alley, citygate, signal_tower, city_map의 2026-12-15 판).

## 실제 명소 닮은 곳 고침 (2026-12-16 디렉터)
스크립트 `art-prompts/fix-wide-world.py`. 지도는 2160판에서 640x640 조각(탑·궁·놀이공원)을 잘라 `--ref` 편집 → 640으로 줄여 가장자리 45px 흐린 가면으로 다시 붙임.
- 지도 탑 → 이끼색 격자 탑+빛 고리(새 배경 탑 조각을 둘째 참고로).
- 지도 궁궐 단지 → 아고라 홀: 흰 돌 원형 기둥벽 + 얕은 유리 돔 + 한옥 기와 처마 한 겹, 앞에 분수 광장(배경과 같은 모양).
- 지도 놀이공원 성 → 이끼 덮인 버섯 지붕 정자(관람차·롤러코스터는 그대로).
- 아고라 배경: 궁문 → 같은 아고라 홀, 산 위 탑 → 새 시그널 타워. 1차는 탑이 너무 커서 "1/4 크기로" 한 번 더 편집(bg_agora2 채택).
- NPC 골목 배경: 원경 탑만 새 시그널 타워로.

## 지도 구름 (2026-12-16)
스크립트 `art-prompts/generate-clouds.py`, 조사 `design/research/art-research-map-clouds.md`. 3종 x 2장, 모두 a 채택(가장자리가 덜 딱딱함). 알파 2.5px 흐림, 긴 변 900/700/800. 원본 `아트/원본/map/구름/`.

---

# 동네 지도 2장: NPC 골목, 시티 게이트 (2026-12-16)

근거: `design/research/art-research-town-map.md` 9번(주문 목록), `기획/기획서/18_동네지도.md` 5-1·5-2. 생성 스크립트와 전체 프롬프트: `art-prompts/generate-town-map.py`. 모델 codex gpt-6-luna, 각 2장(1024x1536) → 채택본을 1080x1620(란초스)로 키워 webp q80.
공통 틀: 45도 조감, 세로 2:3, 밝은 한낮(해는 왼쪽 위), 건물 사이 넓은 인도·나무·빈 바닥, 업종은 모양·차양·소품으로(글자 없음, 간판은 빈 색 판).

- NPC 골목 → a 채택. 붕어빵 리어카 위 붕어빵 모형·김, 국밥 가마솥 김, 분식 떡볶이 판, 카페 초록 줄무늬 차양, 반찬가게 쟁반, 셔터 내린 빈 점포, 지하 반지하 창, 옥상 평상, 언덕 원룸·교회, 원경 새 시그널 타워까지 다 읽힘. 맨 아래는 큰길만이라 아래 띠에 할 일 장소가 없음. b는 더 트였지만 약국·반찬가게가 안 읽힘. 남은 흠: 약국이 초록 십자 간판(조사 문서는 약병 그림 권함, 글자는 아님).
- 시티 게이트 → b 채택. 편의점(냉장고·소프트아이스크림), 은행(ATM), 부동산(집 그림 매물판), 서점, 찜질방(굴뚝 김·온천 기호), 순대 골목(김 나는 솥), 지하상가 유리 입구, 로켓 지붕 셔틀 매표소가 다 읽히고, 상가 줄이 a보다 위에 있어 아래 띠가 비어 있음. a는 편의점이 너무 크고 아래 끝에 붙음.
- 좌표: `game/assets/art/map/town_spots.json`(입구 쪽 중심, 0~1). 확인 그림 `테스트/아트/지도/동네좌표확인_*.png`(노란 원 = 누름 반지름 90).
