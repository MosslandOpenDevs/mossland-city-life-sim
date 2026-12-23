import subprocess, sys, os
# 2026-12-16 넓은 세계 지도와 장소 배경 다시 그리기. 근거: 기획/조사/그림자료_넓은세계.md
R = "./테스트/아트/넓은세계"
EXE = "sprite-gen"
S = "Clean Korean webtoon style: crisp line art and flat cel shading, visual novel look. "
PLACE = "Vertical 2:3 portrait illustration. "
COL = ("A spacious modern Korean city inside an enormous space colony. Wide open sky fills the top third; "
       "only a faint thin dome frame line very high in the sky. Layered far distance. Airy and wide, nothing walls in the sides. "
       "Keep the bottom third as open ground. No people in the foreground, no text, no logos, no readable signs. ")
MAP = ("Tall vertical 9:16 portrait game world map illustration, seen from high above at a steep top-down angle, "
       "like a mobile game continent map, of a huge Korean city inside a colossal space colony. Bright clear daytime. "
       "2D Korean webtoon style, clean ink outlines, flat cel shading. No text, no letters, no labels, no UI. "
       "A wide blue river crosses the middle from right to left, with five bridges and a long island in it. "
       "The whole left edge is sea with a harbor, cargo ships, piers and a spaceport pad. "
       "Top edge: a big green mountain range. Upper center: a green hill with a tall slender signal tower. Bottom edge: smaller mountains. "
       "About 85 percent of the land is dense round-tree forest, tiny houses with colored roofs repeated hundreds of times, parks, "
       "winding roads and small streams. About twenty small landmarks spread far apart, each tiny: a big train station with plaza, "
       "a market street gate, a large stone plaza with palace roofs, a museum by the river, a power plant with water towers by the harbor, "
       "a big gate bridge, a school with a sports field, a stadium, a lake park with a theme park, a factory district, a sandy beach, "
       "a small island, high-rise clusters south of the river, a hanok village at the mountain foot, a university, a campsite valley. "
       "At the very top only a faint thin curve of a giant glass dome in the sky. The land continues past the edges.")
FOG = ("A single game overlay sprite seen from straight above: a soft irregular rounded blob of drifting white-green mist "
       "over a carpet of moss and tiny leaves, edges fading out softly, mysterious locked-area cover for a top-down map. "
       "2D Korean webtoon style, flat cel shading, pale mint, soft white and moss green. Transparent background, no text.")
jobs = {
 "world_map": (S + MAP, False),
 "place_npc_alley": (S + PLACE + "Wide sidewalk in front of a traditional market entrance, warm late afternoon golden light. "
    "Left third foreground: a bungeoppang fish-shaped pastry street cart with a red-orange striped awning, clear vinyl curtain, rising steam, "
    "golden fish pastries on the iron mold, a gas canister, a small handwritten price board. Center: broad paver sidewalk and a bus stop shelter. "
    "Behind: a four-lane road with a zebra crossing, across it a big market arch gate and low shops with street lamps. "
    "Far distance: a green hill with a tall slender signal tower under a wide open sky. " + COL, False),
 "place_signal_tower": (S + PLACE + "Hilltop plaza at the foot of a tall slender signal tower with antennas and a ring deck, rising on the right. "
    "From the railing you look down over a vast city: office towers, a wide river with several bridges, a new downtown across the river, "
    "mountains far away. Clear late afternoon sky with soft clouds. " + COL, False),
 "place_agora": (S + PLACE + "A huge open stone-paved public plaza, long and wide, with fountains, rows of trees and lawns, "
    "a traditional Korean palace gate roof at the far end, a modern round assembly hall at one side, a big green mountain behind. Bright daytime. " + COL, False),
 "place_bridge_gate": (S + PLACE + "Riverside park at the foot of a large modern bridge with tall gate-like pylons spanning a very wide river. "
    "Riverside apartment complexes on the far bank, a monorail along the river, sunset sky with warm orange light, "
    "grassy bank and a bike path in the foreground. " + COL, False),
 "place_citygate": (S + PLACE + "Big central train station square: a grand station building front with a large arched glass entrance, "
    "an elevated train on a viaduct, a wide plaza with trees and a bus stop at the side, mountains far behind, bright morning daylight. " + COL, False),
}
worker, n = int(sys.argv[1]), int(sys.argv[2])
only = sys.argv[3:]
tasks = [(k, s) for k in jobs for s in ("a", "b")] + [("fog_cover", "a")]
for i, (k, s) in enumerate(tasks):
    if i % n != worker: continue
    if only and k not in only: continue
    out = f"{R}/{k}_{s}.png"
    os.makedirs(R, exist_ok=True)
    if os.path.exists(out): continue
    if k == "fog_cover":
        p, tr = FOG, True
    else:
        p, tr = jobs[k]
    cmd = [EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", p, "--out", out]
    if tr: cmd += ["--transparent"]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    print(k, s, r.returncode, (r.stderr or "")[-300:], flush=True)

# 2차: 시그널 타워가 실제 서울 남산 탑을 닮아서 탑 모양만 바꿔 다시(c, d)
# 프롬프트 전문은 art-prompts/map.md 맨 아래 '시그널 타워 2차' 칸
