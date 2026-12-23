import subprocess, sys, os
R = "./테스트/아트/아이콘시안"
EXE = "sprite-gen"
HEAD = ("A square icon sheet: exactly 4 columns by 2 rows, 8 separate game UI icons, each centered in its own equal cell with wide empty margin, "
 "on a plain flat pure magenta #FF00FF background. No text, no letters, no numbers, no grid lines, no ground shadow, no drop shadow. "
 "Never use magenta, pink or purple in the icons. Left to right, top to bottom: 1 smartphone, 2 folded paper map with a route line, 3 work tote bag, "
 "4 notebook with a pencil, 5 speech bubble with a question mark shape, 6 rice bowl with chopsticks, 7 crescent moon and a pillow, 8 gold coin. ")
S = {
 "2": "Style: Korean webtoon 2D. Medium-thick dark brown outline, flat cel fills with exactly one flat darker shade step, bright cheerful colors. No gradients, no gloss.",
 "3": "Style: soft 3D clay toy render, rounded chubby puffy shapes, matte soft plasticine material, soft diffuse top-left light, gentle soft shading, no outline, pastel cheerful colors.",
 "4": "Style: glossy 3D mobile game icon, shiny beveled glassy surfaces, strong specular highlights, rich saturated colors, subtle dark rim, polished candy look.",
 "5": "Style: flat vector, solid color shapes only, no outline, no gradients, no shading, simple geometric shapes, 3 to 4 bright colors per icon.",
 "6": "Style: line icon, single color thin uniform stroke (light cream #F2E8D5) with rounded caps, no fill, no shading, app tab bar style, consistent stroke width.",
 "7": "Style: cute 2D sticker, bold thick white die-cut outline around each icon, soft flat colors with a thin dark brown inner line, one subtle shade step, kawaii.",
}
for k,s in S.items():
    d=f"{R}/스타일_{k}"; os.makedirs(d,exist_ok=True); out=f"{d}/sheet.png"
    if os.path.exists(out): continue
    r=subprocess.run([EXE,"gen","--provider","codex","--model","gpt-6-luna","--prompt",s+" "+HEAD+s,"--out",out],capture_output=True,text=True,encoding="utf-8",errors="replace")
    print(k,r.returncode,(r.stderr or "")[-300:],flush=True)
    if r.returncode==75: print("CODEX UNAVAILABLE"); sys.exit(75)
