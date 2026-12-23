import subprocess, sys, os
R = "./아트/원본/phone"
EXE = "sprite-gen"
WALL = ("Clean Korean webtoon style: crisp line art and flat cel shading. A tall vertical phone wallpaper, portrait 9:16, bright sunny daytime. "
 "A Korean neighborhood city inside a huge glass space-colony dome, seen from a gentle rooftop-garden height. Original design, not a real-world landmark, no towers on hills. "
 "Top 40 percent: calm pale sky blue seen through the dome with thin white dome frame lines and a few soft white clouds, mostly empty so clock text reads on it. "
 "Middle: wide city of low apartments and buildings in soft light colors, a wide blue river winding through with one bridge, green hills with trees. "
 "Bottom third: quiet and simple, a rooftop garden edge with plants and big flat green and stone areas, low detail so app icons stay readable. "
 "Bright cheerful colors, flat color areas, at most a soft sky tone change. No gloss, no 3D, no text, no letters, no people.")
out=f"{R}/wall_day_A.png"
r=subprocess.run([EXE,"gen","--provider","codex","--model","gpt-6-luna","--prompt",WALL,"--out",out],capture_output=True,text=True,encoding="utf-8",errors="replace")
print(r.returncode,(r.stderr or "")[-300:])
sys.exit(r.returncode)
