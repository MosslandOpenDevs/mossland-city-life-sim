import numpy as np, shutil, os
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi
R="./"; T=R+"테스트/아트/아이콘시안/"
names=["phone","map","bag","diary","ask","meal","rest","money"]
ko=["휴대폰","지도","가방","수첩","묻기","밥","쉬기","동전"]
sty={1:"지금 판",2:"2D 웹툰",3:"3D 말랑",4:"3D 광택",5:"플랫 단색",6:"선 아이콘",7:"스티커"}
os.makedirs(T+"스타일_1",exist_ok=True)
for n in names: shutil.copy(R+f"game/assets/art/icons/{n}.png",T+f"스타일_1/{n}.png")
key=np.array([255,0,255.])
for s in range(2,8):
    p=T+f"스타일_{s}/sheet.png"
    if not os.path.exists(p): continue
    im=np.array(Image.open(p).convert("RGB")).astype(float)
    d=np.sqrt(((im-key)**2).sum(-1)); a=np.clip((d-60)/80,0,1)
    al=np.maximum(a,1e-3)[...,None]; fg=np.clip((im-(1-al)*key)/al,0,255)
    rgba=np.dstack([fg,a*255]).astype(np.uint8); H,W=a.shape
    for i,n in enumerate(names):
        c,rw=i%4,i//4
        cell=rgba[rw*H//2:(rw+1)*H//2,c*W//4:(c+1)*W//4].copy()
        m=cell[...,3]>40; lab,k=ndi.label(ndi.binary_dilation(m,iterations=6))
        if k>1:
            sz=ndi.sum(m,lab,range(1,k+1)); keep=np.isin(lab,[j+1 for j,z in enumerate(sz) if z>=sz.max()*0.02]); cell[~keep,3]=0; m=m&keep
        ys,xs=np.where(m); crop=Image.fromarray(cell[ys.min():ys.max()+1,xs.min():xs.max()+1])
        sc=116/max(crop.size); crop=crop.resize((max(1,round(crop.width*sc)),max(1,round(crop.height*sc))),Image.LANCZOS)
        o=Image.new("RGBA",(128,128),(0,0,0,0)); o.paste(crop,((128-crop.width)//2,(128-crop.height)//2),crop)
        o.save(T+f"스타일_{s}/{n}.png")
F=lambda z,b=False:ImageFont.truetype("C:/Windows/Fonts/malgun%s.ttf"%("bd" if b else ""),z)
B=104;gx=24;LW=190;rh=B+64
W=LW+8*(B+gx)+gx;Hh=70+7*rh
im=Image.new("RGB",(W,Hh),(58,56,52));dr=ImageDraw.Draw(im)
dr.text((24,18),"아이콘 화풍 비교 (숯색 단추 위 실제 느낌)",font=F(26,True),fill=(240,232,213))
for s in range(1,8):
    y=70+(s-1)*rh
    dr.text((24,y+B//2-26),f"{s}. {sty[s]}",font=F(22,True),fill=(240,232,213))
    for i,n in enumerate(names):
        x=LW+gx+i*(B+gx)
        dr.rounded_rectangle([x,y,x+B,y+B],radius=B//3,fill=(0x2B,0x2A,0x28))
        ic=Image.open(T+f"스타일_{s}/{n}.png").convert("RGBA").resize((72,72),Image.LANCZOS)
        im.paste(ic,(x+16,y+16),ic)
        tw=dr.textlength(ko[i],font=F(16)); dr.text((x+(B-tw)/2,y+B+8),ko[i],font=F(16),fill=(220,212,195))
im.save(T+"../아이콘시안/아이콘_스타일_비교.png"); print("ok")
