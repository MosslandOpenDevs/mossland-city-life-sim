"""한 줄에 두 이름(각 기존|a|b), 작게. 사용: python style-rollback-sheet-2.py 출력.png 이름..."""
import sys
from PIL import Image, ImageDraw
R = "./"
out, names = sys.argv[1], sys.argv[2:]
H = 440 if not names[0].startswith('ev_') else 300
def load(f):
    try:
        im = Image.open(f).convert('RGBA'); b = Image.new('RGBA', im.size, (205,205,205,255)); b.alpha_composite(im); im = b.convert('RGB')
    except Exception: im = Image.new('RGB', (300, 400), (90, 0, 0))
    return im.resize((int(im.width * H / im.height), H))
cells = []
for n in names:
    cat = 'events' if n.startswith('ev_') else ('intro' if n.startswith('intro') else 'places')
    for lab, f in (('기존', R+f"game/assets/art/{cat}/{n}.webp"), ('a', R+f"테스트/아트/화풍되돌리기/후/{n}_a.png"), ('b', R+f"테스트/아트/화풍되돌리기/후/{n}_b.png")):
        cells.append((n + ' ' + lab, load(f)))
per = 6 if not names[0].startswith('ev_') else 3
rows = [cells[i:i+per] for i in range(0, len(cells), per)]
Wm = max(sum(c.width + 3 for _, c in r) for r in rows)
S = Image.new('RGB', (Wm, (H + 14) * len(rows)), (255,255,255)); d = ImageDraw.Draw(S)
for j, r in enumerate(rows):
    x = 0
    for lab, c in r:
        S.paste(c, (x, j*(H+14)+14)); d.text((x+2, j*(H+14)+1), lab, fill=(0,0,0)); x += c.width + 3
S.save(out)
