"""UI 검토 전후 붙이기(2026-12-21). shot_review.gd가 찍은 낱장 폴더 둘(전·후)을 화면별로 나란히 붙인다.
사용: python join_review.py <전 폴더> <후 폴더> <결과.png> [이름1,이름2,...] [줄당 화면 수] [축소 비율]
후 폴더를 '-'로 주면 전 폴더만 격자로 붙인다(훑어보기용).
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

before, after, out = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
names = sys.argv[4].split(",") if len(sys.argv) > 4 and sys.argv[4] else sorted(p.stem for p in before.glob("*.png"))
per_row = int(sys.argv[5]) if len(sys.argv) > 5 else 4
scale = float(sys.argv[6]) if len(sys.argv) > 6 else 0.5
GAP, LABEL = 16, 28

pairs = []
for n in names:
    imgs = [Image.open(before / f"{n}.png").convert("RGB")]
    if after != "-":
        imgs.append(Image.open(Path(after) / f"{n}.png").convert("RGB"))
    imgs = [i.resize((int(i.width * scale), int(i.height * scale)), Image.LANCZOS) for i in imgs]
    pairs.append((n, imgs))

cw = sum(i.width for i in pairs[0][1]) + GAP * (len(pairs[0][1]) - 1)
ch = pairs[0][1][0].height + LABEL
rows = (len(pairs) + per_row - 1) // per_row
sheet = Image.new("RGB", (GAP + per_row * (cw + GAP * 2), GAP + rows * (ch + GAP)), (40, 40, 40))
d = ImageDraw.Draw(sheet)
for k, (n, imgs) in enumerate(pairs):
    x0 = GAP + (k % per_row) * (cw + GAP * 2)
    y0 = GAP + (k // per_row) * (ch + GAP)
    x = x0
    for j, im in enumerate(imgs):
        d.text((x + 4, y0 + 6), f"{n} {'before' if j == 0 else 'after'}" if len(imgs) > 1 else n, fill=(230, 230, 230))
        sheet.paste(im, (x, y0 + LABEL))
        x += im.width + GAP
out.parent.mkdir(parents=True, exist_ok=True)
sheet.save(out)
print(out)
