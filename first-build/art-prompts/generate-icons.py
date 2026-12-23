import subprocess, sys, os
R = "./테스트/아트/아이콘"
EXE = "sprite-gen"
HEAD = ("Clean Korean webtoon style: crisp line art and flat cel shading. A square icon sheet: exactly 4 columns by 4 rows, 16 separate game UI icons, "
 "each centered in its own equal cell with wide empty margin, on a plain flat pure magenta #FF00FF background. "
 "All icons share the same medium-thick dark brown-navy outline, same flat front view, same top-left light, single flat fill colors with at most one darker shade step. "
 "Bright cheerful colors that read well on a dark navy screen. No gradients, no gloss, no 3D render, no emoji style, no text, no letters, no numbers, no grid lines, no shadows on the ground. "
 "Never use magenta, pink or purple in the icons. Left to right, top to bottom: ")
A = ("1 folded paper map with a route line, 2 work tote bag with handle, 3 rice bowl with chopsticks and spoon, 4 crescent moon and a pillow for resting, "
 "5 backpack in teal and orange, 6 smartphone with a plain colored screen, 7 yellow lightning bolt for stamina, 8 empty bowl for hunger, "
 "9 frowning storm cloud face for stress, 10 gold round coin with a plain star in the middle, 11 settings gear cog, 12 notification bell, "
 "13 one sneaker shoe for walking, 14 subway train front view, 15 yellow taxi car, 16 brass room key with a tag.")
B = ("1 sunny weather sun, 2 plain gray overcast cloud, 3 foggy cloud with horizontal mist lines, 4 storm cloud with lightning bolt, "
 "5 aurora: green and teal ribbons of light over a small dark blue hill with a few stars, 6 street stall helper: a small red-and-white striped market stall awning cart, "
 "7 delivery scooter with a delivery box on the back, 8 cafe coffee cup with steam on a saucer, 9 fish-shaped bungeoppang pastry, 10 bowl of hot gukbap soup with steam, "
 "11 bunsik snack plate with red tteokbokki rice cakes and a skewer, 12 convenience store shop front with small awning, 13 convenience store lunch box dosirak, "
 "14 closed padlock, 15 small blue personal car, 16 rain cloud with drops.")
jobs = {"A1":HEAD+A,"A2":HEAD+A,"B1":HEAD+B,"B2":HEAD+B}
for k,p in jobs.items():
    out=f"{R}/{k}.png"
    if os.path.exists(out): continue
    r=subprocess.run([EXE,"gen","--provider","codex","--model","gpt-6-luna","--prompt",p,"--out",out],capture_output=True,text=True,encoding="utf-8",errors="replace")
    print(k,r.returncode,(r.stderr or "")[-300:],flush=True)
    if r.returncode==75: print("CODEX UNAVAILABLE"); sys.exit(75)
