import subprocess, sys, os
# 2026-12-16 동네 지도 2장(NPC 골목, 시티 게이트). 근거: design/research/art-research-town-map.md 9번, 기획/기획서/18_동네지도.md 5-1·5-2
R = "./테스트/아트/동네지도"
EXE = "sprite-gen"
S = "Clean Korean webtoon style: crisp line art and flat cel shading, visual novel look. "
BASE = ("Vertical 2:3 portrait game town map illustration, seen from a 45-degree isometric bird's-eye view so shop fronts are visible, "
        "like a cozy mobile life-sim town map. One neighborhood of a Korean city inside a giant space colony. Bright clear midday, sun from upper left. "
        "Buildings are spread apart with wide sidewalks, roads, trees and small open plazas between them, plenty of empty pavement in front of each building. "
        "Every shop shows what it sells by its shape, awning and props, not by words. Few tiny people. "
        "No text, no letters, no numbers, no logos, no readable signs; signboards are blank colored panels. ")
NPC = ("Neighborhood: traditional market street and hillside one-room houses. "
       "Bottom: a wide four-lane road with a zebra crossing and a bus stop shelter; on the broad sidewalk a bungeoppang fish-pastry cart with a red striped awning and steam, "
       "a row of delivery scooters parked by a small booth, a neighborhood notice board on posts. "
       "Middle: a big market arch gate opening onto a covered market lane; around it a gukbap soup restaurant with a huge steaming iron cauldron by the door, "
       "a snack shop with a red tteokbokki pan, a small cafe with a green-white awning and outdoor tables, a side dish shop with trays, an empty shop with a lowered shutter, "
       "a free street corner spot. One old two-story shop building has a half-basement window at ground level. "
       "Top: houses climbing a green hill: small multi-family one-room villas, a little pharmacy with medicine bottles in the window, a rooftop with a wooden platform bench and garden pots, a small church. "
       "Far top edge: hills and a slender moss-green lattice signal tower with halo rings under open sky.")
GATE = ("Neighborhood: central railway station district. "
        "Top: a grand station building with a big arched glass front and an elevated train on a viaduct. "
        "Middle: a very wide station plaza with trees, a big blank info display screen on a pillar, a line of delivery motorbikes waiting at one side, "
        "a bus stop and taxi line, a stairway entrance down to an underground shopping arcade, a small kiosk for street stalls. "
        "Bottom left: a row of shops on the main street: a 24-hour convenience store with bright glass front and drinks fridges, a bank with glass doors and ATMs, "
        "a real estate office with house listing panels in the window, a bookstore with stacked books. "
        "Bottom right: an older back alley: a jjimjil bathhouse building with a tall chimney and steam, a narrow food alley with steaming sundae soup pots. "
        "Upper right corner: a small futuristic shuttle ticket building with a rocket-shaped roof. "
        "Far top: city, river and mountains under open sky with a faint thin dome frame line.")
jobs = {"town_npc_alley": S + BASE + NPC, "town_city_gate": S + BASE + GATE}
k, s = sys.argv[1], sys.argv[2]
out = f"{R}/{k}_{s}.png"
if not os.path.exists(out):
    cmd = [EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", jobs[k], "--out", out]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    print(k, s, r.returncode, (r.stderr or "")[-400:], flush=True)
