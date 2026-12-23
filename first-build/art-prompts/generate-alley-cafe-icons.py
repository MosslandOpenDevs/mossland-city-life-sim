"""골목 카페 장소 후보 2장 + 아이콘 시트(수첩/묻기/시계/빚/시그널타워). 결과: 테스트/아트/골목카페아이콘/"""
import subprocess, os, concurrent.futures as cf
EXE = "sprite-gen"
R = "./"
OUT = R + "테스트/아트/골목카페아이콘/"; os.makedirs(OUT, exist_ok=True)
SIG = R + "테스트/아트/화면예시/재료/배경_시그널타워.png"
GUK = R + "아트/원본/places/place_gukbap.png"
CAFE = ("Redraw as a new background in the art style of the first reference image (soft clean Korean webtoon background, large clean color shapes, thin delicate line only on edges, gentle light bloom, no rough brush texture, no hyper detail). "
 "Subject: the inside of a small neighborhood coffee cafe in daytime, vertical 2:3. A wooden bar counter along the bottom right with cups, a pour-over kettle and a small cake display; "
 "a big espresso machine and grinder on the back wall, wall shelf with cups and coffee bean jars, a chalkboard menu with only drawings and no letters; a window seat at the left with potted plants and clear blue daytime sky and a glimpse of a glass colony dome outside; warm wood and cream colors, a small awning sign outside the window with no text. "
 "Keep the center bottom of the frame empty floor space where a person would stand. No people, no text, no letters. Bright clear saturated colors. Layout hint from the second reference: a cozy warm interior.")
IC = ("Clean Korean webtoon style: crisp line art and flat cel shading. A square icon sheet: exactly 3 columns by 2 rows, 5 separate game UI icons (the 6th cell stays empty), "
 "each centered in its own equal cell with wide empty margin, on a plain flat pure magenta #FF00FF background. "
 "All icons share the same medium-thick dark brown-navy outline, flat front view, top-left light, single flat fill colors with at most one darker shade step. "
 "Bright cheerful colors that read well on a dark charcoal screen. No gradients, no gloss, no 3D render, no emoji style, no text, no letters, no numbers, no grid lines, no ground shadows. Never use magenta, pink or purple. Left to right, top to bottom: "
 "1 a small teal leather diary notebook with an elastic band and a pencil tucked beside it, 2 a rounded yellow speech bubble with a bold question mark shape drawn as a shape not text, "
 "3 a round analog wall clock with white face and two hands and a small red top bell button, 4 a debt ledger: a cream account book with a red cover band and one small gold coin on top, "
 "5 a signal tower: a slim steel lattice tower with a round antenna dish on top and two blue signal arcs beside it.")
jobs = {"cafe_a": (CAFE, [SIG, GUK], False), "cafe_b": (CAFE, [SIG, GUK], False), "icons_a": (IC, [], False), "icons_b": (IC, [], False)}
def go(k):
    p, refs, _ = jobs[k]; out = OUT + k + ".png"
    if os.path.exists(out): return
    cmd = [EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", p, "--out", out]
    for r in refs: cmd += ["--ref", r]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    print(k, r.returncode, (r.stderr or "")[-200:].encode("ascii","replace").decode(), flush=True)
if __name__ == "__main__":
    with cf.ThreadPoolExecutor(2) as ex: list(ex.map(go, jobs))
