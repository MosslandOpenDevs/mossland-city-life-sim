# 2026-12-16 세계 지도 위 흐르는 구름 3장. 근거: design/research/art-research-map-clouds.md
import subprocess, os, concurrent.futures as cf
EXE = "sprite-gen"
T = "./테스트/아트/넓은세계/구름/"
os.makedirs(T, exist_ok=True)
S = ("A single game overlay sprite seen from straight above: {} of soft white cumulus cloud, as seen from an airplane looking down. "
     "2D Korean webtoon style, thin soft outline, flat cel shading with two pale blue-gray shade steps, edges fading softly. "
     "Isolated on a transparent background. No sky, no ground, no shadow, no text.")
shapes = {"cloud_1": "one long stretched horizontal band", "cloud_2": "one big round puffy mass",
          "cloud_3": "a small loose cluster of three little puffs"}
def go(k):
    for s in "ab":
        out = f"{T}{k}_{s}.png"
        if os.path.exists(out): continue
        r = subprocess.run([EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", S.format(shapes[k]),
                            "--out", out, "--transparent"], capture_output=True, text=True, encoding="utf-8", errors="replace")
        print(k, s, r.returncode, (r.stderr or "")[-150:].encode("ascii", "replace").decode(), flush=True)
with cf.ThreadPoolExecutor(3) as ex: list(ex.map(go, shapes))
