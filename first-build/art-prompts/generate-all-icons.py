import subprocess, sys, os
R = "./테스트/아트/아이콘시안/전체"
EXE = "sprite-gen"
ICONS = [
("ask","speech bubble with a question mark shape"),
("bag","backpack"),
("bell","bell"),
("car","front view of a small blue car"),
("debt","closed ledger book with a red band and a small coin on top"),
("diary","notebook with a pencil"),
("food_bungeoppang","fish-shaped bungeoppang pastry"),
("food_bunsik","plate of red tteokbokki rice cakes with a fish cake skewer"),
("food_dosirak","lunch box with rice, meat, egg and carrot compartments"),
("food_gukbap","hot soup bowl with steam"),
("hunger","empty rice bowl"),
("job_cafe","coffee cup on a saucer with steam"),
("job_conv","small convenience store front with a striped awning"),
("job_delivery","yellow delivery scooter with a box"),
("job_stall","street food cart with a red and white striped awning"),
("lock","padlock"),
("map","folded paper map with a route line and a pin"),
("meal","rice bowl with chopsticks and a spoon"),
("money","gold coin with a star"),
("phone","smartphone standing perfectly upright and straight, not tilted, blue screen"),
("rest","crescent moon above a pillow"),
("room_key","key with a tag"),
("settings","gear"),
("signal_tower","radio signal tower with a dish and signal waves"),
("stamina","lightning bolt"),
("stress","angry gray storm cloud with a frowning face and small lightning bolts"),
("subway","front view of a subway train on tracks"),
("taxi","front view of a yellow taxi with a roof sign"),
("timer","stopwatch"),
("walk","sneaker shoe"),
("weather_aurora","aurora ribbons over dark mountain with sparkles"),
("weather_clear","sun"),
("weather_cloudy","gray cloud"),
("weather_fog","cloud with horizontal fog lines under it"),
("weather_rain","rain cloud with blue raindrops"),
("weather_storm","dark storm cloud with a lightning bolt"),
("work","work tote bag"),
]
S = {
 "webtoon": "Style: Korean webtoon 2D. Medium-thick dark brown outline, flat cel fills with exactly one flat darker shade step, bright cheerful colors. No gradients, no gloss.",
 "clay": "Style: soft 3D clay toy render, rounded chubby puffy shapes, matte soft plasticine material, soft diffuse top-left light, gentle soft shading, more saturated deeper colors with strong contrast, crisp clearly defined edges, a thin darker rim of the same hue around each shape so the silhouette stays sharp on a dark background, no black outline.",
}
def head(chunk):
    n=len(chunk)
    lst=", ".join(f"{i+1} {d}" for i,(_,d) in enumerate(chunk))
    return (f"A square icon sheet: exactly 4 columns by 2 rows ({n} separate game UI icons), each centered in its own equal cell with wide empty margin, "
     "on a plain flat pure magenta #FF00FF background. No text, no letters, no numbers, no grid lines, no ground shadow, no drop shadow. "
     f"Never use magenta, pink or purple in the icons. Left to right, top to bottom: {lst}. ")
for k,s in S.items():
    for b in range(0,len(ICONS),8):
        chunk=ICONS[b:b+8]; d=f"{R}/{k}"; os.makedirs(d,exist_ok=True); out=f"{d}/sheet{b//8}.png"
        if os.path.exists(out): continue
        for t in range(2):
            r=subprocess.run([EXE,"gen","--provider","codex","--model","gpt-6-luna","--prompt",s+" "+head(chunk)+s,"--out",out],capture_output=True,text=True,encoding="utf-8",errors="replace")
            print(k,b//8,r.returncode,(r.stderr or "")[-200:],flush=True)
            if r.returncode==75: print("CODEX UNAVAILABLE"); sys.exit(75)
            if r.returncode==0: break
