"""한글 글꼴 줄이기: KS X 1001 한글 2350자 + game/ 안 .gd·.json에 쓰인 글자만 남긴다.
문구를 바꾼 뒤 다시 돌린다. 실행: python rewrite/game/tools/make_font_subset.py
원본: first-build/game/assets/fonts/Pretendard-Medium.otf (SIL OFL, LICENSE_pretendard.txt)
"""
import glob, os, subprocess, sys, tempfile

DEV = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(DEV, "..", "..", "first-build", "game", "assets", "fonts", "Pretendard-Medium.otf")
OUT = os.path.join(DEV, "assets", "fonts", "pretendard_subset.otf")

chars = set()
for p in glob.glob(os.path.join(DEV, "**", "*.gd"), recursive=True) + glob.glob(os.path.join(DEV, "**", "*.json"), recursive=True):
    chars |= set(open(p, encoding="utf-8").read())
for b1 in range(0xB0, 0xC9):
    for b2 in range(0xA1, 0xFF):
        try:
            chars.add(bytes([b1, b2]).decode("euc-kr"))
        except UnicodeDecodeError:
            pass
chars |= {chr(c) for c in range(0x20, 0x7F)}
chars |= set("·…→←↑↓▲▼›‹•“”‘’×—–~%°")
chars = {c for c in chars if c >= " "}
with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".txt", delete=False) as f:
    f.write("".join(sorted(chars)))
    tmp = f.name
subprocess.run([sys.executable, "-m", "fontTools.subset", SRC, "--text-file=" + tmp, "--output-file=" + OUT, "--layout-features=*"], check=True)
os.remove(tmp)
print("글자 %d개, %d바이트 -> %s" % (len(chars), os.path.getsize(OUT), OUT))
