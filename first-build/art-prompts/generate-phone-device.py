import subprocess, sys, os
R = "./테스트/아트/휴대폰/기기"
EXE = "sprite-gen"
BASE = ("Clean Korean webtoon style game asset: one original generic smartphone seen exactly from the front, perfectly upright and symmetric, centered, tall portrait body about 9:19.5, "
 "thin uniform dark outline, flat cel colors with only ONE flat darker shade tone on the body edge, no gloss, no reflections, no 3D render, no gradients. "
 "Thin even bezel, rounded corners, a tiny round camera hole at top center inside the screen area, a small power button and two small volume buttons slightly sticking out on the right and left side edges. "
 "The whole screen area is one flat pure green #00FF00 rectangle with rounded corners and nothing on it. The background outside the phone is flat pure magenta #FF00FF. "
 "No text, no logo, no brand, no hands, no shadow on the ground. Body color: ")
J = {"A_silver":"warm silver-gray (#B9B4AC) body.","B_graphite":"deep warm graphite (#3A3834) body."}
for k,c in J.items():
    out=f"{R}/{k}.png"
    if os.path.exists(out): continue
    r=subprocess.run([EXE,"gen","--provider","codex","--model","gpt-6-luna","--prompt",BASE+c,"--out",out],capture_output=True,text=True,encoding="utf-8",errors="replace")
    print(k,r.returncode,(r.stderr or "")[-300:],flush=True)
    if r.returncode==75: print("CODEX UNAVAILABLE"); sys.exit(75)
