"""채택: 카페 b -> places/place_alley_cafe.webp, 아이콘 시트 a -> 128x128 투명 PNG 5개. 마젠타 키 제거 + 가장자리 번짐 보정, 여백 6px."""
import numpy as np, shutil
from PIL import Image
from scipy import ndimage as ndi
R="./"; T=R+"테스트/아트/골목카페아이콘/"
cafe=Image.open(T+"cafe_b.png").convert("RGB").resize((720,1080),Image.LANCZOS)
cafe.save(R+"game/assets/art/places/place_alley_cafe.webp",quality=88)
shutil.copy(T+"cafe_b.png",R+"아트/원본/places/place_alley_cafe.png")
shutil.copy(T+"icons_a.png",R+"아트/원본/icons/격자C_수첩묻기시계빚타워.png")
im=np.array(Image.open(T+"icons_a.png").convert("RGB")).astype(float)
r,g,b=im[...,0],im[...,1],im[...,2]
d=np.sqrt((r-255)**2+g**2+(b-255)**2)
a=np.clip((d-60)/80,0,1)  # 마젠타와 가까울수록 투명
# 번짐 보정: 반투명 픽셀의 마젠타 성분 제거
al=np.maximum(a,1e-3)[...,None]
key=np.array([255,0,255.])
fg=np.clip((im-(1-al)*key)/al,0,255)
rgba=np.dstack([fg,a*255]).astype(np.uint8)
H,W=a.shape; names=["diary","ask","timer","debt","signal_tower"]
for i,n in enumerate(names):
    c,rw=i%3,i//3
    cell=rgba[rw*H//2:(rw+1)*H//2, c*W//3:(c+1)*W//3]
    m=cell[...,3]>40
    lab,k=ndi.label(m); 
    if k>1:
        sz=ndi.sum(m,lab,range(1,k+1)); keep=np.isin(lab,[j+1 for j,s in enumerate(sz) if s>sz.max()*0.01]); cell=cell.copy(); cell[~keep,3]=0; m=keep
    ys,xs=np.where(m); crop=Image.fromarray(cell[ys.min():ys.max()+1,xs.min():xs.max()+1])
    s=116/max(crop.size); crop=crop.resize((max(1,round(crop.width*s)),max(1,round(crop.height*s))),Image.LANCZOS)
    out=Image.new("RGBA",(128,128),(0,0,0,0)); out.paste(crop,((128-crop.width)//2,(128-crop.height)//2),crop)
    out.save(R+f"game/assets/art/icons/{n}.png")
