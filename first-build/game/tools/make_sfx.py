# -*- coding: utf-8 -*-
"""효과음 4종을 직접 합성한다(인터넷에서 받지 않음). 사인·사각파에 빠른 감쇠만 쓴다.
  tap   누름: 짧은 사인 1개(0.05초)
  money 돈: 두 음 위로(코인 느낌, 0.25초)
  event 사건: 세 음 화음 펼침(0.5초)
  fail  실패: 낮은 사각파 두 번(0.2초)
쓰는 법: python -I make_sfx.py <game/assets/sfx 폴더>
"""
import math
import struct
import sys
import wave

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
RATE = 22050


def tone(freq, sec, kind="sine", decay=8.0, vol=0.5, start=0.0):
    out = []
    n = int(sec * RATE)
    for i in range(n):
        t = i / RATE
        ph = 2 * math.pi * freq * t
        v = math.sin(ph) if kind == "sine" else (1.0 if math.sin(ph) >= 0 else -1.0) * 0.5
        env = math.exp(-decay * t) * min(1.0, t * 400)   # 아주 짧은 올라옴(딸깍 소리 막기)
        out.append(v * env * vol)
    return start, out


def mix(parts, total):
    buf = [0.0] * int(total * RATE)
    for start, s in parts:
        o = int(start * RATE)
        for i, v in enumerate(s):
            if o + i < len(buf):
                buf[o + i] += v
    peak = max(1e-6, max(abs(v) for v in buf))
    k = min(1.0, 0.9 / peak)
    return [v * k for v in buf]


def save(name, samples):
    with wave.open("%s/%s.wav" % (OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in samples))


save("tap", mix([tone(880, 0.05, decay=60, vol=0.4)], 0.06))
save("money", mix([tone(988, 0.12, decay=18, vol=0.45), tone(1319, 0.2, decay=12, vol=0.45, start=0.07)], 0.27))
save("event", mix([tone(523, 0.45, decay=5, vol=0.3), tone(659, 0.4, decay=5, vol=0.3, start=0.06),
                   tone(784, 0.36, decay=5, vol=0.3, start=0.12)], 0.5))
save("fail", mix([tone(196, 0.08, "square", decay=20, vol=0.35), tone(165, 0.1, "square", decay=20, vol=0.35, start=0.1)], 0.21))
print("tap, money, event, fail ->", OUT)
