"""후보 비교 시트. 사용: python style-rollback-sheet.py 출력.png 이름... (각 이름: 기존 | a | b)"""
import sys
from PIL import Image, ImageDraw
sys.path.insert(0, './art-prompts')
R = "./"
out, names = sys.argv[1], sys.argv[2:]
def bg(im, c=(205, 205, 205)):
    im = im.convert('RGBA'); b = Image.new('RGBA', im.size, c + (255,)); b.alpha_composite(im); return b.convert('RGB')
cols = []
H = 560
for n in names:
    cat = 'people' if n in ('boss_bungeoppang','alpha_reporter','bank_clerk','doctor','interviewer','park_omygod') else ('events' if n.startswith('ev_') else ('intro' if n.startswith('intro') else 'places'))
    fs = [R + f"game/assets/art/{cat}/{n}.webp", R + f"테스트/아트/화풍되돌리기/후/{n}_a.png", R + f"테스트/아트/화풍되돌리기/후/{n}_b.png"]
    for f in fs:
        try: im = bg(Image.open(f))
        except Exception: im = Image.new('RGB', (300, H), (90, 0, 0))
        im = im.resize((int(im.width * H / im.height), H)); cols.append(im)
W = sum(c.width for c in cols) + 6 * len(cols)
per = 3
# 한 줄에 이름 하나(3장)
rows = []
for i in range(0, len(cols), 3):
    r = cols[i:i+3]; rows.append(r)
Wm = max(sum(c.width for c in r) + 4 * len(r) for r in rows)
S = Image.new('RGB', (Wm, (H + 16) * len(rows)), (255, 255, 255)); d = ImageDraw.Draw(S)
for j, r in enumerate(rows):
    x = 0
    for k, c in enumerate(r):
        S.paste(c, (x, j * (H + 16) + 16)); d.text((x + 2, j * (H + 16) + 2), f"{names[j]} {['기존','a','b'][k]}", fill=(0, 0, 0)); x += c.width + 4
S.save(out)
