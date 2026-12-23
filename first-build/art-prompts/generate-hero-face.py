import subprocess, sys, os
R="./"
BASE=("Clean Korean webtoon style: thin even line art, flat cel shading with one shadow tone, smooth face, large eyes. Same art style as the reference images. "
"Square avatar portrait, head and shoulders only, face centered, front view, fills the frame. "
"A young adult who just moved to a space colony with empty hands, cheerful and brave, confident bright smile. ")
V={"1":"Gender-neutral look, short tidy hair, wearing a light mint hoodie with the hood down.",
"2":"A man in his 20s, slightly messy dark hair, casual beige jacket over a white t-shirt.",
"3":"A woman in her 20s, brown hair tied back in a ponytail, casual light blue cardigan over a white top."}
P=BASE+V[sys.argv[1]]+" Plain flat pure magenta #FF00FF background. No text, no logo."
EXE="sprite-gen"
out=R+"테스트/아트/주인공얼굴/얼굴_%s_raw.png"%sys.argv[1]
cmd=[EXE,"gen","--provider","codex","--model","gpt-6-luna","--prompt",P,"--out",out,"--transparent","--alpha-mode","chroma","--chroma-key","magenta",
"--ref",R+"아트/원본/people/guide_moa.png","--ref",R+"아트/원본/인물/bank_clerk/bank_clerk.png"]
r=subprocess.run(cmd,capture_output=True,text=True,encoding="utf-8",errors="replace");print(r.returncode,r.stdout[-200:],r.stderr[-300:])
