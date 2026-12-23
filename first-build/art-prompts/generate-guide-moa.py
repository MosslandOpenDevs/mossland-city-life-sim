import subprocess, sys
R="./"
P=("Clean Korean webtoon style: thin even line art, flat cel shading with one shadow tone, smooth face, large eyes, visual novel standing sprite. "
"Same art style, same framing and body proportions as the reference images (front view, thigh-up, centered, full figure fills the frame height). "
"A friendly woman in her late 20s, bright warm smile, short brown bob hair, immigration guide for a space colony. "
"Dark forest-green uniform vest and jacket over a cream blouse, small moss-leaf shaped badge on chest, white name tag, "
"holding a tablet clipboard in her left hand, right hand open in a welcoming gesture. Plain flat pure magenta #FF00FF background. No text, no logo.")
import os
EXE="sprite-gen"
out=R+"테스트/아트/인물/guide_moa_%s.png"%sys.argv[1]
cmd=[EXE,"gen","--provider","codex","--model","gpt-6-luna","--prompt",P,"--out",out,"--transparent","--alpha-mode","chroma","--chroma-key","magenta",
"--ref",R+"아트/원본/인물/bank_clerk/bank_clerk.png","--ref",R+"아트/원본/인물/interviewer/interviewer.png"]
r=subprocess.run(cmd,capture_output=True,text=True,encoding="utf-8",errors="replace");print(r.returncode,r.stdout[-300:],r.stderr[-400:])
