# 2026-12-16 타이틀 배경 후보 3장. 근거: design/research/art-research-title-screen.md
import subprocess, os, concurrent.futures as cf
EXE = "sprite-gen"
T = "./테스트/아트/타이틀/"
P = ("Vertical 9:16 game title-screen background, soft anime background painting: "
 "bright clear daytime seen from high above the clouds, a huge open blue sky with big white fluffy cumulus clouds. "
 "The top 40 percent is only plain sky and soft clouds, calm and simple, empty of detail. "
 "Below, a wide open modern city spreads far into the distance with a winding river, long bridges and a sea at the horizon, buildings simplified into hazy pastel shapes, original skyline with no tower and no landmark. "
 "A very thin transparent space-colony dome frame of delicate lines arcs across the sky. "
 "The bottom 10 percent is calm soft haze. Large clean color shapes, thin delicate outlines, flat cel shading, one soft shadow tone, bright clear saturated colors, warm light. "
 "No text, no letters, no people, no logo.")
V = {"a": " Composition: clouds drifting at the middle, city below.", "b": " Composition: the river bends toward the sea in the center, golden afternoon light.", "c": " Composition: a bridge crosses the river diagonally, morning light, lots of sky."}
def go(k):
    out = f"{T}bg_{k}.png"
    if os.path.exists(out): return
    r = subprocess.run([EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", P + V[k], "--out", out],
        capture_output=True, text=True, encoding="utf-8", errors="replace")
    print(k, r.returncode, (r.stderr or "")[-200:].encode("ascii","replace").decode(), flush=True)
with cf.ThreadPoolExecutor(3) as ex: list(ex.map(go, V))
