import subprocess, sys, os
# 2026-12-16 동네 지도 2장을 탑뷰로 다시. 근거: design/research/art-research-top-view-map.md, 기획/기획서/18_동네지도.md 5-1·5-2
# 쓰는 법: python generate-top-view-map.py town_npc_alley a
R = "./테스트/아트/탑뷰지도"
EXE = "sprite-gen"
S = "Clean Korean webtoon style: crisp line art and flat cel shading, no 3D render, no photo. "
BASE = ("Vertical 2:3 portrait game location map, seen from very high above looking steeply down (about 65 degrees), "
        "big rooftops clearly visible and only a little of each front wall showing, like a high drone shot. "
        "No sky, no horizon: ground fills the whole frame edge to edge. "
        "Layout: a large open paved square in the center like a schoolyard, buildings arranged around the edges facing it, "
        "open ground in front of every building, trees and flower beds filling the outer edges. "
        "One neighborhood of a Korean town inside a space colony, original design, not a real-world landmark. Warm afternoon sunlight, soft tree shadows. "
        "Each place readable by its roof, awning and props. Few tiny people. "
        "No text, no letters, no numbers, no logos; signboards are blank colored panels. ")
NPC = ("Neighborhood: old market square. "
       "Top center: the entrance of a covered market, a long translucent arched arcade roof going back toward the top edge. "
       "Top left beside it: a gukbap soup restaurant with tiled roof and a big steaming iron cauldron at the door. "
       "Top right beside it: a snack shop with an orange awning and a red tteokbokki pan outside. "
       "Left edge middle: an old two-story building with a half-basement window well at ground level; below it a small side dish shop with banchan trays. "
       "Right edge middle: a small cafe with round white parasols and outdoor tables; below it an empty paved vendor corner with a chalk outline. "
       "Center of the square: one big tree with a round bench and a narrow stream with a small footbridge. "
       "Bottom left: a glass-roofed bus stop shelter at a road along the bottom edge. "
       "Bottom center: a red-and-white striped bungeoppang fish-pastry cart with steam. "
       "Bottom right: a row of delivery scooters with yellow boxes by a small booth, and a wooden notice board. "
       "Small buildings at the corners: top left corner a tiny pharmacy with a green cross, top right corner small hillside villa roofs with blue water tanks "
       "and a rooftop with a wooden pyeongsang platform and pots, bottom edge a tiny shop with its shutter down.")
GATE = ("Neighborhood: central station plaza. "
        "Top edge: a large station building with a long curved glass roof, wide entrance steps facing down onto the plaza. "
        "Center: a very wide open stone plaza with trees and flower beds, a tall blank info screen on a pillar in the middle. "
        "Left edge middle: a row of delivery motorbikes with boxes lined up on a marked parking strip. "
        "Bottom left: a convenience store with a blue awning and drink fridges at the door, next to a bank with glass doors and ATMs. "
        "Right edge lower: a jjimjil bathhouse with tiled roof, a tall brick chimney and steam. "
        "Small things at the edges: a glass canopy over stairs down to an underground arcade on the plaza's left, a small street-food stall spot with a striped awning, "
        "a real estate office with house listing panels and a bookstore with book tables along the bottom edge, "
        "a narrow food alley with red awnings and steaming soup pots at the bottom right corner, "
        "a small round domed shuttle ticket booth with a little rocket on top at the top right corner.")
jobs = {"town_npc_alley": S + BASE + NPC, "town_city_gate": S + BASE + GATE}
k, s = sys.argv[1], sys.argv[2]
out = f"{R}/{k}_{s}.png"
os.makedirs(R, exist_ok=True)
if not os.path.exists(out):
    cmd = [EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", jobs[k], "--out", out]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    print(k, s, r.returncode, (r.stderr or "")[-400:], flush=True)
