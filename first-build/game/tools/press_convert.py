# -*- coding: utf-8 -*-
"""누름 카드 글 원고(design/script/first-version/press-texts.md)를 game/data/text/press_ko.json 으로 옮긴다.

원고 표 세 모양을 읽는다(원고는 고치지 않는다):
  | 키 | 글 |                                   -> text(점으로 내려가는 사전, info.* / ui.*)
  | 키 | 화자 | 표정 | 글 | 조건 | 우선 | 표시 | -> barks.<화자 id>(요즘 한마디, 같은 키 여러 줄)
  | 키 | 화자 | 표정 | 글 | 조건 | 효과 |        -> hint(첫 돈 뒤 "눌러 봐" 안내)
조건·효과 칸의 `백틱`은 벗긴다. 글자는 그대로.

쓰는 법:  python -I press_convert.py <first-build 폴더>
"""
import io
import json
import sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
SRC = ROOT + "/design/script/first-version/press-texts.md"
OUT = ROOT + "/game/data/text/press_ko.json"

WHO = {"사장님": "boss", "알파": "alpha", "오마이갓": "omg", "은행 직원": "bank", "의사": "doctor", "면접관": "interviewer"}


def cells(row):
    return [c.strip() for c in row.strip().strip("|").split("|")]


def plain(t):
    return t.replace("`", "").strip()


def put(tree, key, value):
    parts = key.split(".")
    node = tree
    for p in parts[:-1]:
        node = node.setdefault(p, {})
    node[parts[-1]] = value


def main():
    text, barks, hint = {}, {}, []
    with io.open(SRC, encoding="utf-8") as f:
        rows = [ln for ln in f if ln.startswith("|")]
    for ln in rows:
        c = cells(ln)
        key = c[0]
        if not (key.startswith("info.") or key.startswith("ui.") or key.startswith("bark.") or key.startswith("hint.")):
            continue
        if key.startswith("bark.now.") and len(c) >= 7:
            who = key.split(".")[2]
            barks.setdefault(who, []).append({"face": c[2], "text": c[3], "if": plain(c[4]),
                                              "prio": int(c[5] or 1), "mark": c[6]})
        elif key == "hint.press" and len(c) >= 6:
            hint.append({"who": WHO.get(c[1], c[1]), "face": c[2], "text": c[3], "if": plain(c[4]), "do": plain(c[5])})
        elif len(c) >= 2:
            put(text, key, c[1])
    out = {"_note": "자동 생성(tools/press_convert.py). 원본 design/script/first-version/press-texts.md를 고치고 다시 돌린다.",
           "text": text, "barks": barks, "hint": hint}
    with io.open(OUT, "w", encoding="utf-8", newline="\n") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
        f.write("\n")
    n_text = sum(len(v) if isinstance(v, dict) else 1 for v in text.values())
    print("누름 글: 묶음 %d, 한마디 %d명 %d줄, 안내 %d줄 -> %s" % (n_text, len(barks), sum(len(v) for v in barks.values()), len(hint), OUT))


main()
