"""채택 시트 b -> food_<id>.png 512 투명 + 비교.png. 마젠타 키 제거."""
import numpy as np, shutil
from PIL import Image
from scipy import ndimage as ndi
R="./"; T=R+"테스트/아트/음식아이콘/"
im=np.array(Image.open(T+"sheet_b.png").convert("RGB")).astype(float)
d=np.sqrt((im[...,0]-255)**2+im[...,1]**2+(im[...,2]-255)**2)
a=np.clip((d-60)/80,0,1); al=np.maximum(a,1e-3)[...,None]
fg=np.clip((im-(1-al)*np.array([255,0,255.]))/al,0,255)
rgba=np.dstack([fg,a*255]).astype(np.uint8)
H,W=a.shape; names=["baekban","gogi","kalguksu","brunch","gisa"]
for i,n in enumerate(names):
    c,rw=i%3,i//3
    cell=rgba[rw*H//2:(rw+1)*H//2, c*W//3:(c+1)*W//3]
    m=cell[...,3]>40; lab,k=ndi.label(m)
    if k>1:
        sz=ndi.sum(m,lab,range(1,k+1)); keep=np.isin(lab,[j+1 for j,s in enumerate(sz) if s>sz.max()*0.01]); cell=cell.copy(); cell[~keep,3]=0; m=keep
    ys,xs=np.where(m); crop=Image.fromarray(cell[ys.min():ys.max()+1,xs.min():xs.max()+1])
    s=480/max(crop.size); crop=crop.resize((max(1,round(crop.width*s)),max(1,round(crop.height*s))),Image.LANCZOS)
    out=Image.new("RGBA",(512,512),(0,0,0,0)); out.paste(crop,((512-crop.width)//2,(512-crop.height)//2),crop)
    out.save(T+f"food_{n}.png")
# 비교: 기존 4 + 새 5, 크림 바탕, 36px 줄과 2배(72px) 줄
ex=[("dosirak",R+"game/assets/art/icons/food_dosirak.png"),("bungeoppang",R+"game/assets/art/icons/food_bungeoppang.png"),("bunsik",R+"game/assets/art/icons/food_bunsik.png"),("gukbap",R+"game/assets/art/icons/food_gukbap.png")]+[(n,T+f"food_{n}.png") for n in names]
cv=Image.new("RGB",(9*90+20,36+72+60),(250,243,226))
for i,(n,p) in enumerate(ex):
    ic=Image.open(p).convert("RGBA")
    for sz,y in((36,16),(72,70)):
        t=ic.resize((sz,sz),Image.LANCZOS); cv.paste(t,(10+i*90+(90-sz)//2,y),t)
cv=cv.resize((cv.width*2,cv.height*2),Image.NEAREST) if False else cv
cv.save(T+"비교.png")
