"""밥 목록 음식 아이콘 5개(백반·고깃집·칼국수·브런치·제육). 시트 2번 뽑아 하나 고름. 결과: 테스트/아트/음식아이콘/"""
import subprocess, os, sys
EXE = "sprite-gen"
R = "./"
OUT = R + "테스트/아트/음식아이콘/"; os.makedirs(OUT, exist_ok=True)
P = ("Clean Korean webtoon style: crisp line art and flat cel shading. A square icon sheet: exactly 3 columns by 2 rows, 5 separate game UI food icons (the 6th cell stays empty), "
 "each centered in its own equal cell with wide empty margin, on a plain flat pure magenta #FF00FF background. "
 "All icons share the same medium-thick dark brown-navy outline, one dish seen from the front slightly above, top-left light, single flat fill colors with at most one darker shade step. "
 "Bright cheerful colors that read well on a cream screen. No gradients, no gloss, no 3D render, no emoji style, no text, no letters, no numbers, no grid lines, no ground shadows, no steam. Never use magenta, pink or purple. Left to right, top to bottom: "
 "1 baekban: a brown wooden tray with a bowl of white rice, a soup bowl and three small side dish plates, spoon and chopsticks, "
 "2 gogi: a round grill pan with sizzling brown grilled pork belly strips and a small flame beneath, tongs beside, "
 "3 kalguksu: a wide bowl of knife-cut white noodles in clear broth with green zucchini slices and chopsticks resting on the rim, "
 "4 brunch: a round white plate with a golden toast slice, a fried egg with yellow yolk and a few green leaves, "
 "5 jeyuk: a plate of glossy red spicy stir-fried pork with onion slices and green scallion pieces.")
for k in ["a", "b"]:
    out = OUT + f"sheet_{k}.png"
    if os.path.exists(out): continue
    r = subprocess.run([EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", P, "--out", out], capture_output=True, text=True, encoding="utf-8", errors="replace")
    print(k, r.returncode, (r.stderr or "")[-200:].encode("ascii","replace").decode(), flush=True)
    if r.returncode == 75: print("CODEX UNAVAILABLE"); sys.exit(75)
