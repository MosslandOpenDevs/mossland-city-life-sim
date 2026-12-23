import subprocess, sys, os
R = "./아트/원본/phone"
EXE = "sprite-gen"
APP = ("Clean Korean webtoon style: crisp line art and flat cel shading. A square sheet: exactly 2 columns by 2 rows, 4 separate phone app pictures, "
 "each centered in its own equal cell with wide empty margin, on a plain flat pure magenta #FF00FF background. "
 "Each picture is one bold simple object drawn in thick WHITE outline with flat white and pale cream fills and at most one light-gray shade step, "
 "plus a few small flat accent spots in warm yellow. The pictures sit on a colored app tile later, so draw only the object, no tile, no frame. "
 "Same line thickness, same front view, same top-left light in all four. No gradients, no gloss, no 3D render, no emoji style, no text, no letters, no numbers, no grid lines, no shadows. "
 "Never use magenta, pink or purple. Left to right, top to bottom: "
 "1 a notification bell with a small news paper sheet behind it, 2 a small restaurant shopfront with striped awning and a hanging sign board and a steaming bowl in front, "
 "3 a work briefcase with a name badge hanging on a lanyard, 4 two overlapping speech bubbles with three dots in the front one.")
WALL = ("Clean Korean webtoon style: crisp line art and flat cel shading. A tall vertical phone wallpaper, portrait 9:16. "
 "A Korean neighborhood city inside a huge glass space-colony dome at dusk, seen from a gentle rooftop-garden height. "
 "Top half: calm simple deep-navy sky seen through the dome with thin dome frame lines, a few small stars, and a big blue-and-green Earth small and far in the upper area. "
 "Middle: low skyline silhouettes of apartments and towers in dark blue, a wide river winding through the city with a bridge, a few warm yellow lit windows and street lamps. "
 "Bottom third: quiet, dark and simple, a rooftop garden edge with plants and soft lamp glow, low detail so app icons stay readable on top. "
 "Mostly dark navy and teal flat color areas in 4 to 5 bands, small warm lantern-yellow accents. No gradients, no gloss, no 3D, no text, no letters, no people.")
jobs = {"app_A":APP,"app_B":APP,"wall_A":WALL}
only = sys.argv[1:] 
for k,p in jobs.items():
    if only and k not in only: continue
    out=f"{R}/{k}.png"
    if os.path.exists(out): continue
    r=subprocess.run([EXE,"gen","--provider","codex","--model","gpt-6-luna","--prompt",p,"--out",out],capture_output=True,text=True,encoding="utf-8",errors="replace")
    print(k,r.returncode,(r.stderr or "")[-300:],flush=True)
    if r.returncode==75: print("CODEX UNAVAILABLE"); sys.exit(75)
