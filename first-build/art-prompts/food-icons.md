# 음식 아이콘 5개 (2026-12-17)

조사 `design/research/art-research-food-icons.md`. 생성·자르기 스크립트 `art-prompts/generate-food-icons.py`, `crop-food-icons.py`(codex gpt-6-luna, 3x2 시트 마젠타 바탕, 시트 a·b 두 번 뽑음).

채택: b. a와 화풍은 같고, b가 쟁반·그릇이 칸을 더 꽉 채워 36px에서 덜 작아 보임(백반 쟁반 높이, 고깃집 불판 뚜껑 모양으로 구분됨). 원본 `아트/원본/icons/격자D_음식5.png`. 결과 `테스트/아트/음식아이콘/food_{baekban,gogi,kalguksu,brunch,gisa}.png`(512 투명), 비교 `비교.png`(36px와 72px).

## 프롬프트
```
Clean Korean webtoon style: crisp line art and flat cel shading. A square icon sheet: exactly 3 columns by 2 rows, 5 separate game UI food icons (the 6th cell stays empty), each centered in its own equal cell with wide empty margin, on a plain flat pure magenta #FF00FF background. All icons share the same medium-thick dark brown-navy outline, one dish seen from the front slightly above, top-left light, single flat fill colors with at most one darker shade step. Bright cheerful colors that read well on a cream screen. No gradients, no gloss, no 3D render, no emoji style, no text, no letters, no numbers, no grid lines, no ground shadows, no steam. Never use magenta, pink or purple. Left to right, top to bottom: 1 baekban: a brown wooden tray with a bowl of white rice, a soup bowl and three small side dish plates, spoon and chopsticks, 2 gogi: a round grill pan with sizzling brown grilled pork belly strips and a small flame beneath, tongs beside, 3 kalguksu: a wide bowl of knife-cut white noodles in clear broth with green zucchini slices and chopsticks resting on the rim, 4 brunch: a round white plate with a golden toast slice, a fried egg with yellow yolk and a few green leaves, 5 jeyuk: a plate of glossy red spicy stir-fried pork with onion slices and green scallion pieces.
```
