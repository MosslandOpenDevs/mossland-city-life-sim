"""city.moss.land 공개 상태를 한 시간마다 읽어 기록한다.

목적: 날씨(weather) 값이 어떤 종류로, 얼마나 자주 바뀌는지와
신문 기사(시장 변화)가 어떻게 나오는지 사흘 동안 본다.
쓰는 법: python record-city-state.py [횟수=72] [간격초=3600]
결과: 같은 폴더의 city-state-log.jsonl (한 줄에 한 번)
"""
import json
import sys
import time
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

URL = "https://city.moss.land/api/state"
OUT = Path(__file__).with_name("city-state-log.jsonl")


def read_state() -> dict:
    req = urllib.request.Request(URL, headers={"User-Agent": "state-logger/1.0"})
    with urllib.request.urlopen(req, timeout=20) as r:
        data = json.load(r)
    s = data.get("state", {})
    return {
        "읽은시각": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "generatedAt": data.get("generatedAt"),
        "timeOfDay": data.get("timeOfDay"),
        "hourBucket": s.get("hourBucket"),
        "weather": s.get("weather"),
        "mood": s.get("mood"),
        "hotIssue": s.get("hotIssue"),
        "metrics": s.get("metrics"),
        "newspaper": [n.get("title") for n in data.get("newspaper", [])],
        "signalCounts": data.get("signalCounts"),
    }


def main() -> None:
    times = int(sys.argv[1]) if len(sys.argv) > 1 else 72
    gap = int(sys.argv[2]) if len(sys.argv) > 2 else 3600
    for i in range(times):
        try:
            row = read_state()
        except Exception as e:  # 실패도 기록한다
            row = {"읽은시각": datetime.now(timezone.utc).isoformat(timespec="seconds"), "오류": str(e)}
        with OUT.open("a", encoding="utf-8") as f:
            f.write(json.dumps(row, ensure_ascii=False) + "\n")
        print(i + 1, row.get("hourBucket"), row.get("weather"), row.get("오류", ""), flush=True)
        if i + 1 < times:
            time.sleep(gap)


if __name__ == "__main__":
    main()
