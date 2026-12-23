# 2026-12-16 디렉터: 실제 명소를 닮은 곳을 우리 것으로(지도 조각 3곳 + 배경 2장). --ref 편집
import subprocess, os, sys, concurrent.futures as cf
EXE = "sprite-gen"
B = "./"
T = B + "테스트/아트/넓은세계/고침/"
KEEP = ("Edit the first image. Keep everything else exactly the same: same camera angle, framing, scale, art style, line work, colors, "
        "trees, roads, houses and lighting. Only change: ")
TOWER = ("an original sci-fi signal tower: a slim white lattice mast wrapped in moss-green panels, three floating cyan halo rings, "
         "a dish antenna near the top, like the tower in the second image. No red-white stripes.")
HALL = ("Agora Hall, an original round civic hall: a wide drum-shaped white stone colonnade topped by a shallow glass dome, "
        "ringed by one curved Korean dark-tiled roof eave, standing at the end of a wide stone plaza with fountains and tree rows.")
jobs = {
 "map_tower": ([T+"crop_tower.png", T+"ref_tower.png"], KEEP + "replace the tower on the hill with " + TOWER + " Same small size as the old tower."),
 "map_palace": ([T+"crop_palace.png"], KEEP + "replace the walled palace complex and its gate with " + HALL + " Seen from the same high angle, similar footprint."),
 "map_park": ([T+"crop_park.png"], KEEP + "replace the fairytale castle with an original mushroom-shaped pavilion with a moss-covered round roof and small lantern towers; keep the ferris wheel, roller coaster and lake."),
 "bg_agora": ([B+"테스트/아트/넓은세계/place_agora_a.png", T+"ref_tower.png"], KEEP + "replace the traditional palace gate at the end of the plaza with " + HALL +
              " Replace the tower on the mountain top with " + TOWER + " Remove the round hall on the right side (the new hall is the centerpiece). No text."),
 "bg_alley": ([B+"테스트/아트/넓은세계/place_npc_alley_b.png", T+"ref_tower.png"], KEEP + "replace the distant tower on the hill with " + TOWER + " Keep it small and far away. No text."),
}
def go(k):
    refs, p = jobs[k]
    out = T + k + ".png"
    if os.path.exists(out): return k, "skip"
    cmd = [EXE, "gen", "--provider", "codex", "--model", "gpt-6-luna", "--prompt", p, "--out", out]
    for r in refs: cmd += ["--ref", r]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return k, r.returncode, (r.stderr or "")[-200:].encode("ascii", "replace").decode()
with cf.ThreadPoolExecutor(5) as ex:
    for x in ex.map(go, sys.argv[1:] or list(jobs)): print(x, flush=True)

# 2차: bg_agora의 탑이 너무 커서 작게 (bg_agora2)
SMALL = KEEP + ("make the signal tower on the mountain top much smaller and farther away, about one quarter of its current height, "
                "so the mountain and the hall stay the main shapes. Keep the tower design.")
# bg_agora2 = gen --ref 고침/bg_agora.png --prompt SMALL (단독 실행)
