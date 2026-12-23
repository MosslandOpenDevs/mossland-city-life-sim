import subprocess, sys, os, json
R = "./테스트/아트/첫판"
EXE = "sprite-gen"
S = "Clean Korean webtoon style: crisp line art and flat cel shading, visual novel look. "
COL = "Space colony town, Korean neighborhood inside a glass dome, soft moss-green tint in the greenery, warm lamp light. No people, no text, no logos. "
PLACE = "Vertical 2:3 portrait illustration. "
places = {
 "room_jjokbang": "Tiny cozy rooftop room above a snack shop, narrow bed, small desk, a window showing the colony dome and Earth in the night sky. "+COL,
 "room_oneroom": "Small studio apartment, single bed, kitchenette, window with dome city night lights, tidy and warm. "+COL,
 "room_apartment": "Bright modern Korean apartment living room, sofa, big window with colony dome view and Earth, houseplants. "+COL,
 "place_citygate": "City gate plaza of a space colony, arched gate, glass dome overhead with Earth visible, street lamps, evening. "+COL,
 "place_npc_alley": "Narrow Korean alley with a small fish-shaped pastry (bungeoppang) street stall with steam, lanterns, dome sky above, dusk. "+COL,
 "place_signal_tower": "Tall signal tower with glowing antenna rising in a colony town, dome and Earth behind, blue dusk. "+COL,
 "place_convenience": "Interior of a Korean convenience store, shelves, fridge, warm light, nobody inside, night outside the window. No readable text. "+COL,
 "place_gukbap": "Interior of a small Korean gukbap soup restaurant, wooden tables, steaming pots, warm light, nobody inside. No readable text. "+COL,
 "place_hospital": "Calm Korean clinic hospital entrance and waiting area, clean white and soft green, evening light through windows, nobody inside. No readable text. "+COL,
 "place_bank": "Small neighborhood bank interior, counter, ticket machine, plants, warm light, nobody inside. No readable text. "+COL,
}
PEOPLE = "Vertical 2:3. Front view, knees up, arms at sides, centered, one person, plain flat pure magenta #FF00FF background, neutral calm expression. No text. Do not use magenta, pink or green in clothes or hair. "
people = {
 "boss_bungeoppang": "A woman in her mid 50s, short permed dark brown hair with a few white strands, brown apron, mustard cable-knit cardigan with sleeves rolled up, dark trousers, gruff but warm look.",
 "alpha_reporter": "A woman in her late 20s, neat chin-length black bob, navy blazer over white blouse, sky-blue scarf, honest bright look, holding a small tablet.",
 "park_omygod": "A loud confident man in his 40s, slicked-back black hair, big grin, orange-and-black track jacket, gold-colored watch, over-excited showman look, fictional character.",
 "bank_clerk": "A woman in her 30s bank clerk, hair tied back, navy vest uniform over white shirt, gentle professional smile.",
 "doctor": "A man in his 40s doctor, white coat, round glasses, short hair, stethoscope, calm trustworthy look.",
 "interviewer": "A woman in her 40s job interviewer, short hair, charcoal suit, composed serious look, holding a clipboard.",
}
EV = "Horizontal 3:2 cinematic illustration, dramatic light and strong emotion, no text, no numbers, no logos. Space colony Korean town with glass dome. "
events = {
 "ev_first_pay": "A young person alone, hands holding a few small banknotes just received, warm golden light, small smile, back view and side face, night street.",
 "ev_first_salary": "A young office worker looking at a phone showing a deposit notification (screen blank glow), city night lights, relieved joyful warm gold light.",
 "ev_stall_open": "A small bungeoppang street stall opening for the first time, steam rising, paper lanterns lit, a woman in brown apron smiling proudly, first customers in line.",
 "ev_shop_closed": "A small shop closing down, shutter half lowered, owner standing in the empty shop at dusk with a cardboard box, cold blue light and one warm lamp, sad.",
 "ev_collapse": "A tired person collapsing on a night office floor, scattered papers, harsh cold light from one lamp, dizzy swirling shadows, dramatic.",
 "ev_hospital_bed": "A person lying in a hospital bed, drip stand, pale morning light through window, dome and Earth outside, quiet and lonely.",
 "ev_rebirth": "A person standing in glowing golden light as clocks and petals of light swirl upward, new life beginning, dark background, ethereal.",
 "ev_big_win": "A person on a rooftop at night with arms raised, rising golden light beams and glowing upward arrow-shaped light rays over the city, euphoric.",
 "ev_big_loss": "A person sitting on a bench at night staring at a dark phone, red falling light streaks and rain over the city, heavy despair.",
 "ev_moving": "A person carrying a cardboard box into a new apartment doorway, sunlight and floating dust, plants, hopeful warm morning, view of dome through window.",
}
INTRO = "Vertical 9:16 illustration. Night view of a Korean neighborhood inside a giant glass space-colony dome, warm street lamps, rooftop gardens, moss-green glow, Earth big and bright beyond the dome, stars. No people, no text, no logos. "

jobs = []
for k,v in places.items(): jobs.append(("places",k,S+PLACE+v,False))
for k,v in people.items(): jobs.append(("people",k,S+PEOPLE+v,True))
for k,v in events.items(): jobs.append(("events",k,S+EV+v,False))
jobs.append(("intro","intro_night",S+INTRO,False))

worker, n = int(sys.argv[1]), int(sys.argv[2])
only = sys.argv[3:] 
for i,(cat,k,p,tr) in enumerate(jobs):
    if i % n != worker: continue
    if only and k not in only: continue
    out = f"{R}/{cat}/{k}.png"
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if os.path.exists(out): continue
    cmd=[EXE,"gen","--provider","codex","--model","gpt-6-luna","--prompt",p,"--out",out]
    if tr: cmd += ["--transparent","--alpha-mode","chroma","--chroma-key","magenta"]
    r = subprocess.run(cmd, capture_output=True, text=True)
    print(k, r.returncode, (r.stderr or "")[-300:], flush=True)
    if r.returncode==75:
        print("CODEX UNAVAILABLE"); sys.exit(75)
