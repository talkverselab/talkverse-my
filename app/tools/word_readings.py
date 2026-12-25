#!/usr/bin/env python3
"""단어 라틴 읽기표 — 그림 단어 목록(`reading` 칸)을 `assets/data/freq/word_readings_my.json` {단어: 읽기} 로 쓴다(2026-11-07).
Drift `words` 표에 읽기 칸이 없어 스키마를 바꾸지 않고 번들 표로 둔다. `WordService.readings()` 가 읽어 절벽 단어 타일·단어 시트에 쓴다.
앱 단어 목록(`freq/lang_es_top.csv`)에 있는 단어만 넣는다.

  python3 tools/word_readings.py                # 저장소의 목록을 받아서
  python3 tools/word_readings.py --words <my.csv>  # 로컬 파일로(오프라인)"""
import csv
import io
import json
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent  # app/
WORDS_CSV = ROOT / "assets/data/freq/lang_es_top.csv"
OUT = ROOT / "assets/data/freq/word_readings_my.json"
READING_URL = "https://raw.githubusercontent.com/talkverselab/talkversehanja/main/talkverse_art/words/my.csv"


def source() -> str:
    if "--words" in sys.argv:
        return Path(sys.argv[sys.argv.index("--words") + 1]).read_text(encoding="utf-8-sig")
    with urllib.request.urlopen(READING_URL, timeout=30) as r:
        return r.read().decode("utf-8-sig")


def main():
    known = [r["word"] for r in csv.DictReader(WORDS_CSV.open(encoding="utf-8-sig"))]
    src = {r["word"]: (r.get("reading") or "").strip() for r in csv.DictReader(io.StringIO(source()))}
    src.update(json.loads((ROOT / "tools/reading_fix_my.json").read_text(encoding="utf-8")))  # 이 앱에서 고친 읽기(12-26) — 목록 것보다 먼저
    out = {w: src[w] for w in known if src.get(w)}
    OUT.write_text(json.dumps(out, ensure_ascii=False, indent=0) + "\n", encoding="utf-8")
    print(f"{len(out)} / {len(known)} 어 읽기 → {OUT.relative_to(ROOT)}")
    missing = [w for w in known if w not in out]
    if missing:
        print("읽기 없음:", " ".join(missing))


if __name__ == "__main__":
    main()
