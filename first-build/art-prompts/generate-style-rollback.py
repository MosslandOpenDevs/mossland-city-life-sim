"""화풍 되돌리기 전체 재생성 (2026-12-16). 기준 화풍 그림 + 지금 그림을 --ref 2장으로 넣어 후보 a,b를 뽑는다.
사용: python generate-style-rollback.py [이름...]   (이미 있는 후보는 건너뜀)
결과: 테스트/아트/화풍되돌리기/후/<이름>_a.png, _b.png
"""
import subprocess, os, sys, concurrent.futures as cf
EXE = "sprite-gen"
R = "./"
OUT = R + "테스트/아트/화풍되돌리기/후/"
os.makedirs(OUT, exist_ok=True)
REP = R + "테스트/아트/화면예시/재료/알파리포터.png"
SIG = R + "테스트/아트/화면예시/재료/배경_시그널타워.png"
O = R + "아트/원본/"

PSTYLE = ("Style: modern Korean romance-webtoon character, smooth clean skin with NO wrinkles or pores, simplified face with single-line nose, "
 "soft lips, large clear eyes with a bold upper lash line, thin crisp uniform black outline, flat cel colors with only ONE soft shadow tone, "
 "no fabric weave texture, bright clear saturated colors, idealized proportions. Take only the drawing style from the first image, not its face. "
 "Vertical 2:3, plain flat pure magenta #FF00FF background, no magenta or pink in clothes. 2D webtoon, no 3D, no gloss. No text. ")
def person(desc):
    return ("Redraw the second reference person in the art style of the first reference image. Keep identity, age, outfit, props, pose, "
            "same size and position in frame. " + desc + " " + PSTYLE)

BSTYLE = ("Style like the first reference: soft anime background painting in clean Korean webtoon style, large clean color shapes, thin delicate line only on edges, "
 "gentle light bloom, distant buildings simplified into hazy shapes, few readable props, no rough brush texture, no hyper detail, warm clear light, "
 "no people, no text, no real landmark, no tower on the hill, original skyline. Vertical 2:3. ")
DAY = "Clear bright daytime blue sky with soft white clouds (no pink or purple sunset sky). "
def place(desc, day=True):
    return ("Redraw the second reference background in the art style of the first reference image. Keep the same composition, layout and main subjects. "
            + desc + " " + (DAY if day else "") + BSTYLE)

ESTYLE = ("Style: clean Korean webtoon with thin crisp uniform black outline, flat cel colors with only ONE soft shadow tone, smooth skin without wrinkles, "
 "simplified face, bright clear saturated colors, soft light bloom, no rough brush texture, 2D, no 3D, no gloss. Horizontal 3:2, no text, no numbers. ")
def event(desc, face_hidden=True):
    h = "The protagonist's face is not clearly shown (back view, turned away, hidden by angle, hair or shadow). " if face_hidden else ""
    return ("Redraw the second reference illustration in the art style of the first reference image. Keep the same composition, subjects, props, mood and lighting. "
            + desc + " " + h + ESTYLE)

J = {}  # 이름: (프롬프트, ref목록, 투명, 최종 크기, 저장 경로)
def P(n, desc, ref=REP):
    J[n] = (person(desc), [ref, O + f"인물/{n}/{n}.png"], True, (720, 1080), "people/%s.webp" % n)
def PL(n, desc, day=True):
    J[n] = (place(desc, day), [SIG, O + f"places/{n}.png"], False, (720, 1080), "places/%s.webp" % n)
def EV(n, desc, face_hidden=True, noperson=False):
    J[n] = (event(desc, face_hidden), [SIG if noperson else REP, O + f"events/{n}.png"], False, (1080, 720), "events/%s.webp" % n)

# 인물
P("boss_bungeoppang", "She is clearly a woman in her mid 50s, NOT a young woman: short permed dark brown hair with several gray and white strands, thin laugh lines at the outer eye corners and two thin smile lines beside the mouth, slightly fuller cheeks and jaw, mature calm eyes (not oversized), still clean webtoon style without pores or heavy wrinkles, gruff but warm look, knit pom-pom hat, mustard cardigan, brown apron and arm covers, tongs in left hand, paper bag of steaming bungeoppang in right hand.")
P("alpha_reporter", "She is the same woman as in the first reference (late 20s, chin-length black bob, navy blazer, sky-blue scarf, press ID lanyard, holding a microphone). Just polish the second image to match the first image's exact style and line.")
P("bank_clerk", "She is a woman in her 30s bank clerk, hair tied back low, navy vest and skirt uniform over white shirt, name tag, pen in one hand and a small notebook in the other, gentle professional smile.")
P("doctor", "He is a man in his 40s doctor, short dark hair, round glasses, white coat over blue shirt and tie, stethoscope around neck, calm trustworthy look.")
P("interviewer", "She is a woman in her 40s job interviewer, short dark brown hair, charcoal suit, ID lanyard, clipboard held to her chest, composed serious look.")
P("park_omygod", "He is a loud confident man in his 40s, slicked-back black hair, big open-mouth grin, orange-and-black track jacket, gold watch, holding a phone on a handheld gimbal stabilizer toward the viewer, over-excited streamer showman, strong build.")
# 장소 (밖은 맑은 낮)
PL("place_npc_alley", "A red-and-white striped-awning bungeoppang cart with a steaming fish-shaped pastry griddle, gas tank and clear vinyl windbreak, drawn BIG: the cart with griddle and steam fills at least one third of the frame on the left. Paved plaza, bus shelter, glass arcade gate and simplified hazy hill town under a space colony glass dome.")
PL("place_citygate", "City gate plaza with an arched glass station gate, paved plaza, trees; glass colony dome overhead with simplified hazy hills.")
PL("place_signal_tower", "The signal tower here is the main subject of this place: keep the lattice tower with glowing rings and dish on the rooftop plaza overlooking the city and river.")
PL("place_agora", "A big domed assembly hall (not a tower) on a plaza with a fountain and trees; the hill behind has NO tower on it, just simple green hills and hazy city.")
PL("place_bridge_gate", "A long cable bridge over a wide river, riverside grass lawn and cycling path; bright daytime light and clear blue sky.")
PL("place_bank", "Interior of a small neighborhood bank with counter, ticket machine, plants, warm light, window view of the colony dome.", day=False)
PL("place_convenience", "Interior of a convenience store with shelves, fridge, warm light, no readable text, window view of the colony dome at night.", day=False)
PL("place_gukbap", "Interior of a small gukbap soup restaurant, wooden tables, steaming pot on the front table, warm light, no readable text.", day=False)
PL("place_hospital", "Calm clinic hospital entrance and waiting area, clean white and soft green, light through windows, no readable text.", day=False)
PL("room_jjokbang", "Keep it a SHABBY cramped basement room exactly like the reference: stained floral wallpaper, pipes on ceiling, a bare hanging light bulb, a tiny high window at the top, a floor mattress with plaid blanket, small fan, clothes rack, plastic drawers, a small plant. Poor but tidy and warm, NOT a nice modern bedroom.", day=False)
PL("room_oneroom", "Small studio apartment with bed, kitchenette, desk, window with dome city night lights, tidy and warm.", day=False)
PL("room_apartment", "Bright modern living room with sofa, houseplants, big window with colony dome view and Earth.", day=False)
# 사건 (가로 3:2)
EV("ev_first_pay", "A bungeoppang griddle with golden fish pastries and a small envelope with bills on a steel counter, snowy dome town behind the window. No person.", noperson=True)
EV("ev_big_loss", "A person sitting on a bench at night holding a phone, head down, red falling light streaks and rain over the city.")
EV("ev_big_win", "A person on a rooftop at night, back view with arms raised, golden light beams and arrow-shaped rays over the city.")
EV("ev_collapse", "The bungeoppang stall boss, a woman in her mid 50s with a few fine age lines at eye and mouth corners, knit pom-pom hat, mustard cardigan, brown apron, reaching a hand toward the viewer in distress; keep her age.", face_hidden=False)
EV("ev_hospital_bed", "A person lying in a hospital bed with a drip stand, pale morning light, dome and Earth outside the window, quiet and lonely.")
EV("ev_ledger", "An open ledger notebook, pencil, receipt roll and a key on a wooden table in a small basement room with a high window. No person.", noperson=True)
EV("ev_moving", "A person carrying a cardboard box with a plant into a new apartment doorway, sunlight, hopeful morning, dome view through the window.")
EV("ev_rebirth", "KEEP THE SAME PERSON: a man with short dark hair in a long beige coat over a black shirt, standing with arms open, seen from the back with his face tilted up, face hidden. Do NOT change him into a woman, no gown, no long hair. Glowing golden light, floating pocket watches and petals of light swirling upward, dome town with cherry blossoms and Earth in the night sky.")
EV("ev_shop_closed", "A shopkeeper holding a cardboard box in a closing shop with the shutter half down, cold blue dusk light with one warm lamp, sad.")
EV("ev_stall_open", "A woman in a brown apron proudly opening her bungeoppang stall with steam, paper lanterns and first customers lining up.", face_hidden=False)
# 도입(밤)
J["intro_night"] = ("Redraw the second reference background in the art style of the first reference image. Keep the same composition: night view of a Korean hillside neighborhood inside a giant glass space-colony dome, warm street lamps, rooftop gardens, moss-green glow, Earth beyond the dome. "
  + BSTYLE.replace("Vertical 2:3", "Vertical 9:16"), [SIG, O + "intro/intro_night.png"], False, (608, 1080), "intro/intro_night.webp")

if __name__ == "__main__":
    only = [a for a in sys.argv[1:] if not a.startswith("-")]
    def go(job):
        k, s = job; p, refs, tr, _, _ = J[k]; out = OUT + f"{k}_{s}.png"
        if os.path.exists(out): return
        cmd = [EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", p, "--out", out]
        for r in refs: cmd += ["--ref", r]
        if tr: cmd += ["--transparent", "--alpha-mode", "chroma", "--chroma-key", "magenta"]
        r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        print(k, s, r.returncode, (r.stderr or "")[-150:].encode("ascii", "replace").decode(), flush=True)
    jobs = [(k, s) for k in J if (not only or k in only) for s in os.environ.get("SUF","ab")]
    with cf.ThreadPoolExecutor(4) as ex: list(ex.map(go, jobs))
