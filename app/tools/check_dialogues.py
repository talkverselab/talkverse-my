#!/usr/bin/env python3
"""회화 자동 검사 — 공통 원칙(https://talkverse.uk/talkverse/dialogue-rules/ §13 ①) + 미얀마어 특이점(docs/DIALOGUE_RULES_MY.md).

  python3 tools/check_dialogues.py [assets/data/dialogues/L1.json ...]     # 기본: dialogues/ 의 L*.json 전부
검사: 구간별 턴 수 · 턴 길이(어절·독음 음절) · 1단어 단답(R1) · 독음 유무·한글만 · 편마다 twist 정확히 1회(후반) ·
      flags 허용값 · 호칭 일관(1인칭 성별) · 구간 어휘 초과(앱 단어 목록 기준, 경고) · 편 메타(purpose·domain·region·scene).
오류가 하나라도 있으면 종료 코드 1.
"""
import csv
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets/data"

TURNS = {"R1": (6, 8), "R2": (8, 12), "R3": (12, 16), "R4": (12, 16)}
# 턴 길이 — 미얀마어 기준(어절 = 공백 단위, 독음 음절 = 한글 글자 수)
LENGTH = {"R1": (2, 8, 20), "R2": (2, 12, 30), "R3": (1, 999, 999), "R4": (1, 999, 999)}
FLAGS_OK = {"alcohol", "profanity_mild", "jealousy", "haggle", "romance", "argument"}
PURPOSE_OK = {"travel", "exam_jlpt", "exam_other", "study_abroad", "work_japan", "media", "reading", "love", "making_friends"}
DOMAIN_OK = {"life", "friends", "love", "work", "study", "culture", "travel"}
MY_PUNCT = "။၊…?!,.-"
HANGUL = re.compile(r"[가-힣]")
NON_RD = re.compile(r"[^가-힣\s…,.?!\-]")
FIRST_PERSON = {"A": "ကျွန်တော်", "B": "ကျွန်မ"}  # 민수(남) · 수수(여)


def words(s: str):
    return [w for w in re.split(r"\s+", s.translate(str.maketrans("", "", MY_PUNCT))) if w]


def vocab():
    """앱이 가르치는 단어 목록(빈도 + 주제 단어 + 회화 표현 포인트) — R1 어휘 상한의 임시 기준."""
    v = set()
    with (DATA / "freq/lang_es_top.csv").open(encoding="utf-8") as f:
        for r in csv.DictReader(f):
            v.add(r["word"])
    tw = json.loads((DATA / "vocab/travel_words.json").read_text(encoding="utf-8"))
    for th in tw["themes"]:
        for sec in th["sections"]:
            for w in sec["words"]:
                v.update(words(w["tx"]))
    return v


def check_file(path: Path, known: set):
    errors, warns = [], []
    d = json.loads(path.read_text(encoding="utf-8"))
    for ep in d.get("episodes", []):
        eid = ep.get("id", "?")
        region = ep.get("region")
        for k in ("purpose", "domain", "region", "scene"):
            if not ep.get(k):
                errors.append(f"{eid}: 편 메타 {k} 없음")
        if ep.get("purpose") and set(ep["purpose"]) - PURPOSE_OK:
            errors.append(f"{eid}: purpose 허용값 아님 {set(ep['purpose']) - PURPOSE_OK}")
        if ep.get("domain") and set(ep["domain"]) - DOMAIN_OK:
            errors.append(f"{eid}: domain 허용값 아님 {set(ep['domain']) - DOMAIN_OK}")
        turns = ep.get("turns", [])
        n = len(turns)
        if region in TURNS:
            lo, hi = TURNS[region]
            if not lo <= n <= hi:
                errors.append(f"{eid}: {region} 턴 수 {n} (허용 {lo}~{hi})")
        twists = [t["num"] for t in turns if t.get("twist") or "twist" in (t.get("tags") or [])]
        if len(twists) != 1:
            errors.append(f"{eid}: twist {len(twists)}회 (정확히 1회)")
        elif twists[0] <= n / 2:
            errors.append(f"{eid}: twist 위치 {twists[0]}/{n} — 본론 후반이어야 함")
        unknown = set()
        for t in turns:
            tid = f"{eid}#{t['num']}"
            my, rd = t.get("es") or "", t.get("rd") or ""
            ws = words(my)
            if not rd or not HANGUL.search(rd):
                errors.append(f"{tid}: 한글 독음(rd) 없음")
            elif NON_RD.search(rd):
                errors.append(f"{tid}: 독음에 한글·문장부호 외 문자 {NON_RD.findall(rd)}")
            if not t.get("ko"):
                errors.append(f"{tid}: 뜻(ko) 없음")
            if region in LENGTH:
                lo, hi, syl = LENGTH[region]
                if len(ws) < lo:
                    errors.append(f"{tid}: {region} 1단어 단답 금지 — '{my}'")
                if len(ws) > hi:
                    errors.append(f"{tid}: 어절 {len(ws)} > {hi}")
                if len(HANGUL.findall(rd)) > syl:
                    errors.append(f"{tid}: 독음 {len(HANGUL.findall(rd))}음절 > {syl}")
            bad = set(t.get("flags") or []) - FLAGS_OK
            if bad:
                errors.append(f"{tid}: flags 허용값 아님 {bad}")
            sp = t.get("speaker")
            other = {"A": "ကျွန်မ", "B": "ကျွန်တော်"}.get(sp)
            if other and other in my and "twist" not in (t.get("tags") or []):
                errors.append(f"{tid}: 화자 {sp} 1인칭 불일치({other}) — 의도된 말실수면 twist 태그")
            for w in ws:
                if w not in known and not any(w.startswith(k) or w.endswith(k) for k in known if len(k) >= 2):
                    unknown.add(w)
        if unknown:
            warns.append(f"{eid}: 앱 단어 목록 밖 어형 {len(unknown)}개 — {' '.join(sorted(unknown))}")
    return errors, warns


def main():
    files = [Path(a) for a in sys.argv[1:]] or sorted((DATA / "dialogues").glob("L*.json"))
    known = vocab()
    total_err = 0
    for f in files:
        errors, warns = check_file(f, known)
        print(f"== {f.relative_to(ROOT)}: 오류 {len(errors)} · 경고 {len(warns)}")
        for e in errors:
            print("  ERROR", e)
        for w in warns:
            print("  WARN ", w)
        total_err += len(errors)
    sys.exit(1 if total_err else 0)


if __name__ == "__main__":
    main()
