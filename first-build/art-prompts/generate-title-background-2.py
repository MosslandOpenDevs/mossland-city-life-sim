# 2026-12-16 타이틀 배경 2차(화려하게) 후보 3장, 순서대로 1장씩. 근거: design/research/art-research-title-screen.md 2차
import subprocess, os
EXE = "sprite-gen"
T = "./테스트/아트/타이틀/"
P = ("Vertical 9:16 game title-screen background, soft anime background painting. "
 "Bright clear sunny day, vivid saturated blue sky, huge towering white cumulus clouds with glowing sunlit rims and soft god-ray light beams. "
 "A giant transparent space-colony dome frame of thin glowing lines arcs across the sky, and a small distant blue Earth is faintly visible beyond the dome at the horizon. "
 "The top 30 percent is calm simple sky and soft cloud, empty of detail. "
 "Below, a vast open fantasy Korean city seen from high above, spreading far into the distance: neighborhoods of Korean hanok tile roofs with orange-brown roofs, green hills, moss-covered buildings, hanging rooftop gardens, a waterfall pouring from a floating garden terrace, a river winding to the sea with several bridges. "
 "Original skyline, no tower on the hill, no real landmark, not a copy of any real place. "
 "The bottom 8 percent is calm soft haze and cloud. No text, no letters, no people, no logo.")
V = {"a": " One small airship drifts in the sky. Golden morning light.",
     "b": " A flock of birds flies across the sky. Warm afternoon light, strong light bloom.",
     "c": " One small sailing airship and a few birds. Fresh bright noon light, hanok village in the foreground center."}
for k in V:
    out = f"{T}bg2_{k}.png"
    if os.path.exists(out): continue
    r = subprocess.run([EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", P + V[k], "--out", out],
        capture_output=True, text=True, encoding="utf-8", errors="replace")
    print(k, r.returncode, (r.stderr or "")[-200:].encode("ascii","replace").decode(), flush=True)
