import numpy as np
from PIL import Image
R="./"
O=R+"game/assets/art/phone/"
def key(im):
    a=np.asarray(im.convert("RGB")).astype(float)
    # magenta-ness: r,b high, g low
    m=np.minimum(a[...,0],a[...,2])-a[...,1]
    alpha=np.clip(1-(m-40)/110,0,1)   # 0 for m>=150, 1 for m<=40
    out=a.copy()
    # despill: pull r,b down toward g where partially transparent
    sp=(m>0)&(alpha>0)
    lim=a[...,1]+np.maximum(m*0,0)
    for c in (0,2):
        out[...,c]=np.where(sp,np.minimum(a[...,c],a[...,1]+30),a[...,c])
    return Image.fromarray(np.dstack([out,alpha*255]).astype("uint8"),"RGBA")
def cell(sheet,r,c):
    w,h=sheet.size
    return sheet.crop((c*w//2,r*h//2,(c+1)*w//2,(r+1)*h//2))
def fit(im,size=256,margin=22):
    bb=im.getchannel("A").point(lambda v:255 if v>20 else 0).getbbox()
    im=im.crop(bb)
    s=(size-2*margin)/max(im.size)
    im=im.resize((round(im.width*s),round(im.height*s)),Image.LANCZOS)
    c=Image.new("RGBA",(size,size),(0,0,0,0))
    c.paste(im,((size-im.width)//2,(size-im.height)//2),im)
    return c
A=key(Image.open(R+"아트/원본/phone/app_A.png"));B=key(Image.open(R+"아트/원본/phone/app_B.png"))
pick={"news":(A,0,0),"food":(B,0,1),"job":(B,1,0),"text":(A,1,1)}
tiles={"news":"#5D6BE0","food":"#FF9F43","job":"#2BA89B","text":"#8B6CE0"}
sheet=Image.new("RGB",(4*140,160),"#0D1220")
from PIL import ImageDraw
for i,(k,(s,r,c)) in enumerate(pick.items()):
    f=fit(cell(s,r,c)); f.save(O+f"app_{k}.png")
    t=Image.new("RGBA",(120,120),tiles[k]); d=ImageDraw.Draw(t)
    t=Image.new("RGBA",(120,120),(0,0,0,0)); d=ImageDraw.Draw(t); d.rounded_rectangle((0,0,119,119),26,fill=tiles[k])
    sm=f.resize((84,84),Image.LANCZOS); t.alpha_composite(sm,(18,18))
    sheet.paste(t,(i*140+10,20),t)
sheet.save(R+"테스트/아트/휴대폰/_tiles.png")
# wallpaper
w=Image.open(R+"아트/원본/phone/wall_A.png").convert("RGB")
big=w.resize((1040,1912),Image.LANCZOS); big.save(O+"wallpaper.webp",quality=80)
w.resize((520,956),Image.LANCZOS).save(O+"wallpaper_520.webp",quality=80)
