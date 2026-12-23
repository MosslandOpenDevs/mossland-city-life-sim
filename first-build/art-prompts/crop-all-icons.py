import numpy as np, os, re
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi
R="./"; T=R+"테스트/아트/아이콘시안/"
src=open(R+"art-prompts/generate-all-icons.py",encoding="utf-8").read()
names=re.findall(r'^\("(\w+)"',src,re.M)
key=np.array([255,0,255.])
for k in ["webtoon","clay"]:
    od=R+f"game/assets/art/icons_{k}/"; os.makedirs(od,exist_ok=True)
    for b in range(0,len(names),8):
        p=T+f"전체/{k}/sheet{b//8}.png"
        if not os.path.exists(p): print("missing",p); continue
        im=np.array(Image.open(p).convert("RGB")).astype(float)
        d=np.sqrt(((im-key)**2).sum(-1)); a=np.clip((d-60)/80,0,1)
        al=np.maximum(a,1e-3)[...,None]; fg=np.clip((im-(1-al)*key)/al,0,255)
        rgba=np.dstack([fg,a*255]).astype(np.uint8); H,W=a.shape
        for i,n in enumerate(names[b:b+8]):
            c,rw=i%4,i//4
            cell=rgba[rw*H//2:(rw+1)*H//2,c*W//4:(c+1)*W//4].copy()
            m=cell[...,3]>40; lab,kk=ndi.label(ndi.binary_dilation(m,iterations=6))
            if kk>1:
                sz=ndi.sum(m,lab,range(1,kk+1)); edge=set(np.unique(np.concatenate([lab[:,0],lab[:,-1],lab[0,:],lab[-1,:]])))-{0}; big=int(np.argmax(sz))+1; keep=np.isin(lab,[j+1 for j,z in enumerate(sz) if z>=sz.max()*0.02 and ((j+1) not in edge or (j+1)==big)]); cell[~keep,3]=0; m=m&keep
            ys,xs=np.where(m); crop=Image.fromarray(cell[ys.min():ys.max()+1,xs.min():xs.max()+1])
            sc=116/max(crop.size); crop=crop.resize((max(1,round(crop.width*sc)),max(1,round(crop.height*sc))),Image.LANCZOS)
            o=Image.new("RGBA",(128,128),(0,0,0,0)); o.paste(crop,((128-crop.width)//2,(128-crop.height)//2),crop)
            o.save(od+n+".png")
    # contact
    ok=[n for n in names if os.path.exists(od+n+".png")]
    cols=8; cw=120; rows=(len(ok)+cols-1)//cols
    sh=Image.new("RGB",(cols*cw+16,rows*(cw+22)+16),(0x2B,0x2A,0x28)); dr=ImageDraw.Draw(sh)
    f=ImageFont.truetype("C:/Windows/Fonts/malgun.ttf",12)
    for i,n in enumerate(ok):
        x=8+(i%cols)*cw; y=8+(i//cols)*(cw+22)
        ic=Image.open(od+n+".png").convert("RGBA").resize((104,104),Image.LANCZOS); sh.paste(ic,(x+8,y),ic)
        dr.text((x+8,y+106),n,font=f,fill=(220,212,195))
    sh.save(T+f"전체_{k}.png"); print(k,len(ok))
