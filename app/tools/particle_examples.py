#!/usr/bin/env python3
"""「글자와 발음 › 문법 표지 10」 데이터 생성기 → assets/data/letters/particles_my.json (2026-11-08).

빈도표 맨 위 문법 표지 10개(ကို က မှာ နဲ့ ပါ တယ် မယ် လား လဲ တာ)마다
- 예문 2~3개: 기존 회화 편 파일(assets/data/dialogues/R*/**/*.json)의 턴 중 `lemmas` 기본형에 그 표지가 있고
  어절 5개 이하인 것만 고른다(새 문장을 만들지 않는다). 말줄임(…) 없는 것 → 짧은 것 → R 낮은 것 순, 같은 문장·같은 편 중복 제외.
- 낱말 안의 같은 글자 1~2개: 단어표 freq/lang_es_top.csv 에서 표지 글자(성조 부호 ့ း 무시)를 음절 단위로 품은
  내용어(명사·동사·형용사·부사·대명사·수사, 표지 자신 제외) 중 순위 높은 것.
읽기(rd)는 tools/rd_my.py. 회화나 단어표를 바꾸면 다시 실행: python3 tools/particle_examples.py
"""
import csv
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from rd_my import read, syllables  # noqa: E402

DATA = os.path.join(APP, "assets", "data")
OUT = os.path.join(DATA, "letters", "particles_my.json")

MNEMONIC = "ကို က မှာ နဲ့ · ပါ တယ် မယ် · လား လဲ တာ"

# (표지, 역할 한국어, 역할 영어, 한국어 대응)
PARTICLES = [
    ("ကို", "목적·방향", "object · direction", "~을/를 · ~에게 · ~(으)로"),
    ("က", "주어·출발", "subject · source", "~이/가 · ~에서(부터)"),
    ("မှာ", "장소·미래", "place · future", "~에(서) · ~ㄹ 거예요"),
    ("နဲ့", "~와·~로", "with · by means of", "~와/과 · ~(으)로"),
    ("ပါ", "공손", "politeness", "~요 · ~세요"),
    ("တယ်", "평서", "statement ending", "~다 · ~어요"),
    ("မယ်", "미래·의지", "future · intention", "~ㄹ 거예요 · ~ㄹ게요"),
    ("လား", "예/아니오 의문", "yes/no question", "~니? · ~나요?"),
    ("လဲ", "의문사 의문", "wh-question", "(뭐·어디) ~니? · ~나요?"),
    ("တာ", "명사화·강조", "nominalizer · emphasis", "~는 것 · ~거든요"),
]
PSET = {p for p, *_ in PARTICLES}
TONES = "့း"
CONTENT_POS = {"noun", "n", "verb", "adj", "adv", "pron", "num"}  # 내용어만(phrase·conj 의 문법 끝말 제외)


def bare(s):
    return "".join(c for c in s if c not in TONES)


def voiced(p):
    """표지는 낱말 뒤에 붙어 소리 나므로 앞 어절이 있을 때의 독음(ကို 고·တာ 다)을 쓴다."""
    return read("ဒါ " + p).split(" ", 1)[1]


def load_turns():
    turns = []
    for f in sorted(glob.glob(os.path.join(DATA, "dialogues", "R*", "**", "*.json"), recursive=True)):
        d = json.load(open(f, encoding="utf-8"))
        region = d.get("region") or os.path.relpath(f, DATA).split(os.sep)[1]
        for t in d.get("turns", []):
            my = (t.get("my") or "").strip()
            if not my or "{" in my or not t.get("ko"):
                continue
            turns.append({"my": my, "rd": t.get("rd") or read(my), "ko": t["ko"], "region": region,
                          "ep": d.get("id") or os.path.basename(f)[:-5],
                          "bases": {b for _, b, _ in (t.get("lemmas") or [])}})
    return turns


def pick_examples(p, turns, n=3):
    cands = [t for t in turns if p in t["bases"] and len(t["my"].split()) <= 5]
    cands.sort(key=lambda t: ("…" in t["my"], len(t["my"].split()), t["region"], len(t["my"]), t["ep"]))
    out, seen_my, seen_ep = [], set(), set()
    for t in cands:
        if t["my"] in seen_my or t["ep"] in seen_ep:
            continue
        seen_my.add(t["my"])
        seen_ep.add(t["ep"])
        out.append({"my": t["my"], "rd": t["rd"], "ko": t["ko"]})
        if len(out) == n:
            break
    return out


def load_words():
    rows = list(csv.DictReader(open(os.path.join(DATA, "freq", "lang_es_top.csv"), encoding="utf-8")))
    for r in rows:
        r["rank"] = int(r["rank"])
    return sorted(rows, key=lambda r: r["rank"])


def pick_in_words(p, words, n=2):
    ps = [bare(s) for s in syllables(p)]
    out = []
    for r in words:
        w = r["word"]
        if w in PSET or r["pos"] not in CONTENT_POS or " " in w:
            continue
        ws = [bare(s) for s in syllables(w)]
        if not any(ws[i:i + len(ps)] == ps for i in range(len(ws) - len(ps) + 1)):
            continue
        ko = (r["ko"] or "").split(",")[0].strip()
        out.append({"w": w, "rd": read(w), "ko": ko, "rank": r["rank"]})
        if len(out) == n:
            break
    return out


def main():
    turns = load_turns()
    words = load_words()
    items = []
    for p, role_ko, role_en, eq in PARTICLES:
        items.append({"p": p, "rd": voiced(p), "role_ko": role_ko, "role_en": role_en, "eq": eq,
                      "examples": pick_examples(p, turns), "in_words": pick_in_words(p, words)})
    doc = {"mnemonic": {"my": MNEMONIC, "rd": read(MNEMONIC)}, "particles": items}
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as fh:
        json.dump(doc, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    print(doc["mnemonic"]["my"], "/", doc["mnemonic"]["rd"])
    for it in items:
        print(f'{it["p"]}\t{it["rd"]}\t예문 {len(it["examples"])}\t낱말 ' + ", ".join(f'{w["w"]}({w["ko"]})' for w in it["in_words"]))
    bad = [it["p"] for it in items if len(it["examples"]) < 2]
    if bad:
        sys.exit("예문 2개 미만: " + " ".join(bad))


if __name__ == "__main__":
    main()
