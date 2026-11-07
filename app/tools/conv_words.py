#!/usr/bin/env python3
"""회화 단어 목록 — 회화 레마 중 절벽 1,500단어 밖이면서 단어 DB 에 있는 것(rank 3001~, 2026-11-07).
절벽 단어 화면의 「회화 단어 포함」이 읽는다. 등장 인물 이름은 뺀다. DB 는 합치지 않는다 — 화면에서만 뒤에 붙인다.
먼저 `tools/word_readings.py` 를 돌려 둔다(읽기 칸).

  python3 tools/conv_words.py   → assets/data/freq/conv_words_my.json {words:[{word,reading,ko,n}]} (등장 횟수순)"""
import collections
import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent  # app/
DATA = ROOT / "assets/data"
OUT = DATA / "freq/conv_words_my.json"
CAP = 1500  # 절벽 단어 목록 끝. rank 3001~ 은 회화에 맞춰 더한 말
SKIP = {"စုစု", "မင်းသူ", "မေ", "ကိုကို", "ဇော်"}  # 등장 인물 이름


def main():
    rows = list(csv.DictReader((DATA / "freq/lang_es_top.csv").open(encoding="utf-8-sig")))
    extra = {r["word"]: r for r in rows if int(r["rank"]) > CAP}
    readings = json.loads((DATA / "freq/word_readings_my.json").read_text(encoding="utf-8"))
    # 회화 = 편 파일 전부(dialogues/R*/<주제>/*.json, 2026-11-07 새 구조). lemmas 는 tools/add_lemmas.py 가 채운 것
    episodes = [json.loads(f.read_text(encoding="utf-8")) for f in sorted((DATA / "dialogues").glob("R*/*/*.json"))]
    count = collections.Counter()
    lemma_reading = {}
    for ep in episodes:
        for t in ep.get("turns", []):
            for l in t.get("lemmas", []):
                base = l[1]
                if base in extra and base not in SKIP:
                    count[base] += 1
                    if len(l) > 2 and l[2]:
                        lemma_reading.setdefault(base, l[2])
    words = [
        {"word": w, "reading": readings.get(w) or lemma_reading.get(w, ""), "ko": extra[w]["ko"], "n": n}
        for w, n in sorted(count.items(), key=lambda e: (-e[1], int(extra[e[0]]["rank"])))
    ]
    meta = "회화 레마 중 절벽 1,500단어 밖이면서 단어 DB 에 있는 것 · tools/conv_words.py"
    OUT.write_text(json.dumps({"_meta": meta, "words": words}, ensure_ascii=False, indent=0) + "\n", encoding="utf-8")
    print(f"{len(extra)} 어 중 회화에 나옴 {len(words)} → {OUT.relative_to(ROOT)}")
    unused = [w for w in extra if w not in count]
    if unused:
        print("회화에 안 나옴:", " ".join(unused))


if __name__ == "__main__":
    main()
