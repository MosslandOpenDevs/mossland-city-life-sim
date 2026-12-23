# 크로마(바깥 마젠타, 화면 초록)를 투명으로 바꾸고 큰 판·절반 판·화면 구멍 좌표를 낸다.
import sys, json, numpy as np
from PIL import Image
from scipy import ndimage as ndi
src, outdir = sys.argv[1], sys.argv[2]
im = np.array(Image.open(src).convert("RGB")).astype(int)
H, W, _ = im.shape
def near(c, t): return (np.abs(im - np.array(c)).sum(axis=2) < t)
mag = near((255,0,255), 150)
grn = near((0,255,0), 150)
lab, _ = ndi.label(mag); b = np.unique(np.concatenate([lab[0], lab[-1], lab[:,0], lab[:,-1]])); outside = np.isin(lab, b[b > 0])
lab, _ = ndi.label(grn); sizes = ndi.sum(grn, lab, range(1, lab.max()+1)); screen = lab == (1 + int(np.argmax(sizes)))
key = outside | screen
# 가장자리(키와 맞닿은 불투명 1~2칸)는 선 색으로 칠해 보라·초록 번짐을 없앤다
edge = ndi.binary_dilation(key, iterations=2) & ~key
fringe = edge & (near((255,0,255), 330) | near((0,255,0), 330) | (im[:,:,1] > im[:,:,0]+40) | (im[:,:,0] > im[:,:,1]+60))
rgb = im.copy(); rgb[fringe] = (36, 34, 32); rgb[key] = (36, 34, 32)
alpha = np.where(key, 0, 255).astype(np.uint8)
# 안쪽 선 번짐: 키 바로 옆 한 칸을 반투명으로 부드럽게
soft = ndi.binary_dilation(key, iterations=1) & ~key
alpha[soft] = 190
out = np.dstack([rgb.astype(np.uint8), alpha])
ys, xs = np.where(alpha > 0)
x0,x1,y0,y1 = xs.min(), xs.max()+1, ys.min(), ys.max()+1
out = out[y0:y1, x0:x1]; scr = screen[y0:y1, x0:x1]
sy, sx = np.where(scr)
bx0,bx1,by0,by1 = sx.min(), sx.max()+1, sy.min(), sy.max()+1
# 반지름: 왼쪽 끝이 처음으로 bx0가 되는 줄
r = 0
for y in range(by0, by1):
    row = np.where(scr[y])[0]
    if row.size and row.min() <= bx0 + 1: r = y - by0; break
h0, w0 = out.shape[:2]
f = 2280 / h0
def make(scale, name):
    W2, H2 = round(w0*scale), round(h0*scale)
    a = Image.fromarray(out).resize((W2, H2), Image.LANCZOS)
    a.save(f"{outdir}/{name}")
    return [W2, H2]
big = make(f, "device.png"); half = make(f/2, "device_half.png")
meta = {"size": big, "screen": {"x": round(bx0*f), "y": round(by0*f), "w": round((bx1-bx0)*f), "h": round((by1-by0)*f), "radius": round(r*f)}}
meta["half"] = {"size": half, "screen": {k: round(v/2) for k,v in meta["screen"].items()}}
json.dump(meta, open(f"{outdir}/device.json","w"), ensure_ascii=False, indent=1)
print(meta)
