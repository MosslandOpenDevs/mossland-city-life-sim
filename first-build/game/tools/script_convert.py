# -*- coding: utf-8 -*-
"""원고(design/script/first-version/scenes.md)의 표를 game/data/script/first_scenes.json 으로 옮긴다.

문장·조건은 원고 칸을 글자 그대로 옮긴다. 효과는 한 가지만 바꾼다(game/data/README.md "원고와 다른 점"):
  알바·밥을 흉내 내는 효과 묶음(bar stamina, money +{pay.X}, count job_X ... / money -{price.X}, bar hunger ...)을
  `act job.X` / `act food.X` 하나로 바꾼다. 그래야 날씨 수입, 스트레스, 외상 갚기, 쓰러짐 같은 규칙이 장소 화면의
  행동 단추와 똑같이 붙는다. 플래그·호감 같은 나머지 효과는 그대로 둔다.
"# 1나" 제목 아래 장면은 part "1b"로 적는다(게임은 지금 판이 1b가 되기 전에는 그 장면을 틀지 않는다).

쓰는 법:  python -I script_convert.py <first-build 폴더>
"""
import io
import json
import re
import sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
SRC = ROOT + "/design/script/first-version/scenes.md"
OUT = ROOT + "/game/data/script/first_scenes.json"

WHO = {"사장님": "boss", "알파": "alpha", "오마이갓": "omg", "나": "me", "해설": "narration", "시스템": "system",
       "은행원": "bank", "의사": "doctor", "면접관": "interviewer", "모아": "guide_moa"}
SCREEN = {"인트로": "intro", "장소": "place", "카드": "card", "폰": "phone", "토스트": "toast", "시트": "sheet"}
CURRENT = ("현재 장소", "")

def cells(row):
    return [c.strip() for c in row.strip().strip("|").split("|")]


def code(t):
    """`...` 안의 글. 없으면 그대로."""
    m = re.findall(r"`([^`]*)`", t)
    return "; ".join(m) if m else t.strip()


def to_act(do):
    """알바·밥 흉내 효과 묶음을 act 하나로."""
    cmds = [c.strip() for c in do.split(";") if c.strip()]
    job = next((re.match(r"money \+\{pay\.(\w+)\}$", c).group(1) for c in cmds if re.match(r"money \+\{pay\.(\w+)\}$", c)), None)
    food = next((re.match(r"money -\{price\.(\w+)\}$", c).group(1) for c in cmds if re.match(r"money -\{price\.(\w+)\}$", c)), None)
    out = []
    for c in cmds:
        if job and (c == "money +{pay.%s}" % job):
            out.append("act job." + job)
        elif job and (c.startswith("bar stamina -{act.job") or c.startswith("bar hunger +{act.job")
                      or c in ("count job_%s +1" % job, "count job_count +1", "count job_count_today +1")
                      or c.startswith("var last_job=")):
            continue
        elif food and c == "money -{price.%s}" % food:
            out.append("act food." + food)
        elif food and (c == "bar hunger -{food.%s.hunger}" % food or c == "count meal_count +1" or c.startswith("var last_meal=")):
            continue
        else:
            out.append(c)
    return "; ".join(out)


def parse(path):
    text = io.open(path, encoding="utf-8").read()
    cut = re.search(r"\n# 1나", text)
    split_at = cut.start() if cut else len(text)
    scenes = {}
    order = []
    for m in re.finditer(r"\n### (\d+-\d+)\. ([a-z0-9_]+)[^\n]*\n", text):
        start = m.end()
        nxt = re.compile(r"\n#{1,3} ").search(text, start)
        body = text[start:nxt.start() if nxt else len(text)]
        num, sid = m.group(1), m.group(2)
        sc = {"_src": "first-version/scenes.md " + num, "part": "1a" if m.start() < split_at else "1b"}
        tables = []
        cur = None
        for ln in body.split("\n"):
            if ln.startswith("|"):
                if cur is None:
                    cur = []
                    tables.append(cur)
                cur.append(ln)
            else:
                cur = None
        for tb in tables:
            head = cells(tb[0])
            rows = [cells(r) for r in tb[2:]]
            if head[0] == "이름":
                r = dict(zip(head, rows[0]))
                sc["screen"] = SCREEN.get(r["화면"], r["화면"])
                place = r["장소(배경)"]
                if "weather_overlay" in place:
                    sc["weather_overlay"] = True
                if "bare" in place:   # 위 상태 띠·도구 줄·아래 바를 숨긴 장면(이름·나이 쓰기 전 첫 장면)
                    sc["bare"] = True
                place = place.split("+")[0].strip()
                sc["place"] = "" if place in CURRENT else place
                sc["display"] = r["display"]
                sc["speakers"] = [WHO[w.strip()] for w in r["화자"].split(",") if WHO.get(w.strip()) not in ("me", "narration", "system", None)]
                cond = r["조건"]
                if "`" in cond:
                    sc["when"] = code(cond)
                elif cond:
                    sc["_when_note"] = cond
                w = r.get("가중치", "")
                if w.isdigit():
                    sc["weight"] = int(w)
                sc["interval"] = {"1회": "once", "-": "-"}.get(r["간격"], r["간격"])
                if r["하루상한"] not in ("-", ""):
                    sc["daily_limit"] = int(r["하루상한"])
            elif head[1] == "구간":
                lines = []
                for r in rows:
                    d = dict(zip(head, r))
                    ln = {"_n": int(d["#"])}
                    if d["구간"]:
                        ln["section"] = d["구간"]
                    if d["화자"] == "[삽입]":
                        ln["insert"] = d["글"]
                    else:
                        ln["who"] = WHO[d["화자"]]
                        if d["표정"] not in ("-", ""):
                            ln["face"] = d["표정"]
                        ln["text"] = d["글"]
                    if d["조건"]:
                        ln["if"] = code(d["조건"])
                    mark = d["표시"]
                    if "do:" in mark:
                        at = mark.index("do:")
                        ln["do"] = to_act(mark[at + 3:].strip())
                        mark = mark[:at].strip().rstrip(";").strip()
                    if mark:
                        ln["mark"] = mark
                    lines.append(ln)
                sc["lines"] = lines
            elif head[1] == "글":
                chs = []
                for r in rows:
                    d = dict(zip(head, r))
                    ch = {"text": d["글"]}
                    cond = d["보일 조건"]
                    mm = re.match(r"구간 `(\w+)`( 뒤)?$", cond)
                    if mm:
                        if mm.group(1) != "main":
                            ch["after"] = mm.group(1)
                    elif cond:
                        ch["if"] = code(cond)
                    if d["효과"]:
                        ch["do"] = to_act(code(d["효과"]))
                    ch["next"] = d["다음 장면"]
                    chs.append(ch)
                sc["choices"] = chs
        me = re.search(r"장면 끝 효과[^:]*: (`[^`]*`)", body)
        if me:
            sc["end"] = to_act(code(me.group(1)))
        if sid in scenes:
            raise SystemExit("장면 이름이 겹친다: " + sid)
        scenes[sid] = sc
        order.append(sid)
    return scenes, order


def main():
    scenes, order = parse(SRC)
    note = ("design/script/first-version/scenes.md 를 game/tools/script_convert.py로 옮긴 것. 손으로 고치지 않는다: 원고를 고치고 다시 옮긴다. "
            "문장·조건은 원고 그대로, 효과는 알바·밥 묶음만 act로 바꿨다(game/data/README.md 원고와 다른 점).")
    out = {"_note": note, "scenes": {k: scenes[k] for k in order}}
    io.open(OUT, "w", encoding="utf-8", newline="\n").write(json.dumps(out, ensure_ascii=False, indent=1) + "\n")
    a = [k for k in order if scenes[k]["part"] == "1a"]
    print("first_scenes.json", len(order), "장면 (1가 %d, 1나 %d)" % (len(a), len(order) - len(a)))
    print("1가:", ", ".join(a))


main()
