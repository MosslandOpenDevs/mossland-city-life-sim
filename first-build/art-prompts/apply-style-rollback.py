"""채택한 후보를 게임용(game/assets/art)과 원본(아트/원본)에 넣는다. 옛 판은 아트/원본/옛화풍/ 에 보관.
사용: python apply-style-rollback.py 이름:후보 ...   예) boss_bungeoppang:c doctor:b"""
import sys, os, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
import importlib.util
spec = importlib.util.spec_from_file_location("g", os.path.join(os.path.dirname(os.path.abspath(__file__)), "generate-style-rollback.py"))
g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
R = g.R
for a in sys.argv[1:]:
    n, s = a.split(":")
    _, _, tr, size, rel = g.J[n]
    cat = rel.split("/")[0]
    src = g.OUT + f"{n}_{s}.png"
    im = Image.open(src)
    if tr: im = im.convert("RGBA")
    else: im = im.convert("RGB")
    # 목표 비율로 가운데 잘라 크기 맞춤
    tw, th = size; w, h = im.size
    if w / h > tw / th: nw = int(h * tw / th); im = im.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
    elif w / h < tw / th: nh = int(w * th / tw); im = im.crop((0, (h - nh) // 2, w, (h - nh) // 2 + nh))
    out = im.resize(size, Image.LANCZOS)
    game = R + "game/assets/art/" + rel
    old = R + f"아트/원본/옛화풍/{cat}/"; os.makedirs(old, exist_ok=True)
    if os.path.exists(game) and not os.path.exists(old + os.path.basename(game)): shutil.copy(game, old + os.path.basename(game))
    out.save(game, "WEBP", quality=90, method=6) if not tr else out.save(game, "WEBP", quality=90, method=6)
    # 원본
    sub = f"인물/{n}/" if cat == "people" else f"{cat}/"
    odir = R + "아트/원본/" + sub; os.makedirs(odir, exist_ok=True)
    op = odir + n + ".png"
    if os.path.exists(op) and not os.path.exists(old + n + ".png"): shutil.copy(op, old + n + ".png")
    im.save(op)
    print("적용", n, s, size)
