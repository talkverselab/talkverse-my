#!/usr/bin/env python3
"""회화 턴마다 `lemmas`([표면형, 기본형, 읽기]) 를 채운다 — 문장 레마 ↔ 단어장 연결(2026-11-04, 일본어앱 add_lemmas.py 의 미얀마어판).

미얀마어는 활용이 없으므로 토큰 = `es` 를 공백으로 나눈 어절(미얀마 문장부호 ။ ၊ … 와 ASCII 문장부호 제거). 어절이 단어장 표제어가 아니면
조사·종결·보조 표지(ပါ·တယ်·က·တာ …, 단어장에 있는 것만)를 끝에서 떼어 표제어 조각 여러 개로 나눈다(ပေးပါ → ပေး+ပါ, လာတာပါ → လာ+တာ+ပါ).
읽기 = 그림 단어 목록(talkversehanja `talkverse_art/words/my.csv` 의 `reading`, 라틴 전사). 목록에 없는 어절은 읽기 ''.
단어장(앱 Drift `words` 표 = `assets/data/freq/lang_es_top.csv`)에 없는 레마는 빈도순으로 `<git 루트>/data/review/write/missing_lemmas.csv`
(uk 세션에 넘기는 목록). 회화 본문(es·rd·ko·tags·twist·flags)은 건드리지 않고 `lemmas` 만 더한다.

  python3 tools/add_lemmas.py                 # L1.json 에 lemmas 채움 + missing_lemmas.csv
  python3 tools/add_lemmas.py --words <my.csv>  # 읽기 출처를 로컬 파일로(오프라인)
`tools/content_my.py` 가 L1.json 을 다시 쓸 때 마지막에 이 모듈의 `run()` 을 부른다(lemmas 가 빠지지 않게)."""
import csv
import io
import json
import re
import sys
import urllib.request
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent  # app/
GIT_ROOT = ROOT.parent
DIALOGUE = ROOT / "assets/data/dialogues/L1.json"
WORDS_CSV = ROOT / "assets/data/freq/lang_es_top.csv"
MISSING_CSV = GIT_ROOT / "data/review/write/missing_lemmas.csv"
READING_URL = "https://raw.githubusercontent.com/talkverselab/talkversehanja/main/talkverse_art/words/my.csv"

# 미얀마 문장부호(။ ၊)·말줄임·ASCII 문장부호 — 토큰에서 지운다
_PUNCT = "။၊…?!,.;:()\"'[]{}-–—/"
_PUNCT_RE = re.compile("[" + re.escape(_PUNCT) + "]")
_VAR_RE = re.compile(r"\{[a-z_]+\}")  # {name} 같은 자리표시


def tokens(text: str):
    """어절 토큰(공백 분리, 문장부호 제거, 빈 것 제외). 미얀마어 문자가 하나도 없는 토큰(숫자·라틴)은 뺀다."""
    s = _VAR_RE.sub(" ", text)
    s = _PUNCT_RE.sub(" ", s)
    out = []
    for w in s.split():
        if not any("က" <= c <= "႟" or "ꧠ" <= c <= "꧿" or "ꩠ" <= c <= "ꩿ" for c in w):
            continue
        out.append(w)
    return out


# 어절 끝에 붙는 조사·종결·보조 표지(단어장에 있는 것만 뗀다). 긴 것부터.
_PEEL = sorted(["ပါတယ်", "မလား", "မလဲ", "သလား", "တယ်", "မယ်", "ပါ", "ဘူး", "လား", "လဲ", "တာ", "ပြီ", "ပြီး", "နေ", "တဲ့", "ရင်", "လို့", "မှာ",
                "ကို", "က", "နဲ့", "တော့", "ပဲ", "လေ", "နော်", "ခဲ့", "ချင်", "နိုင်", "ရ", "ကြ", "လိုက်", "ထား", "ပေး", "သွား", "ဖို့", "တွေ",
                "ရဲ့", "မှ", "လည်း", "ပေါ့", "ကြည့်", "မယ့်", "ရော", "ဆို", "ဆိုရင်"], key=len, reverse=True)


def segment(w: str, known: set, depth: int = 0):
    """어절 → 단어장 표제어 조각. 어절 자체가 표제어면 그대로, 아니면 끝에서 조사·종결 표지를 떼어 본다(앞부분도 표제어여야 함).
    부정 접두 မ 도 뗀다. 못 나누면 None."""
    if w in known:
        return [w]
    if depth > 5:
        return None
    for s in _PEEL:
        if s in known and w.endswith(s) and len(w) > len(s):
            head = segment(w[: -len(s)], known, depth + 1)
            if head:
                return head + [s]
    if w.startswith("မ") and "မ" in known and len(w) > 1:
        rest = segment(w[1:], known, depth + 1)
        if rest:
            return ["မ"] + rest
    return None


def lemmas_for(text: str, readings: dict, known: set = frozenset()):
    """한 턴의 lemmas: [[표면형(어절), 기본형(표제어 조각), 읽기]] — 어절이 표제어가 아니면 조사·종결 표지를 떼어 여러 줄로."""
    out = []
    for w in tokens(text):
        parts = segment(w, known) or [w]
        for part in parts:
            out.append([w, part, readings.get(part, "")])
    return out


def load_readings(path: Path | None = None, fallback_doc: dict | None = None) -> dict:
    """어절 → 라틴 읽기. 로컬 파일 → GitHub my.csv → (실패 시) 기존 L1.json 의 lemmas 에 든 읽기."""
    raw = None
    if path is not None:
        raw = Path(path).read_text(encoding="utf-8")
    else:
        try:
            with urllib.request.urlopen(urllib.request.Request(READING_URL, headers={"User-Agent": "talkverse-my/0.1"}), timeout=15) as r:
                raw = r.read().decode("utf-8")
        except Exception as e:  # 오프라인
            print(f"add_lemmas: 읽기 목록을 받지 못함({e}) — 기존 lemmas 의 읽기를 재사용", file=sys.stderr)
    out = {}
    if raw:
        for row in csv.DictReader(io.StringIO(raw)):
            w, rd = (row.get("word") or "").strip(), (row.get("reading") or "").strip()
            if w and rd and w not in out:
                out[w] = rd
    if fallback_doc:
        for ep in fallback_doc.get("episodes", []):
            for t in ep.get("turns", []):
                for l in t.get("lemmas") or []:
                    if len(l) >= 3 and l[2] and l[1] not in out:
                        out[l[1]] = l[2]
    return out


def load_known(path: Path = WORDS_CSV) -> set:
    """앱 단어장(words 표)에 들어가는 어형 집합."""
    with open(path, encoding="utf-8", newline="") as f:
        return {(r.get("word") or "").strip() for r in csv.DictReader(f)} - {""}


def run(dialogue: Path = DIALOGUE, words_csv: Path | None = None, verbose: bool = True) -> tuple[int, int, Counter]:
    """L1.json 의 모든 턴에 lemmas 를 채우고 missing_lemmas.csv 를 쓴다. 반환 (레마 수, 단어장 있음 수, 없는 레마 Counter)."""
    doc = json.loads(dialogue.read_text(encoding="utf-8"))
    readings = load_readings(words_csv, fallback_doc=doc)
    known = load_known()
    miss, example = Counter(), {}
    total = hit = 0
    changed = False
    for ep in doc.get("episodes", []):
        for t in ep.get("turns", []):
            ls = lemmas_for(t.get("es") or "", readings, known)
            for _, base, _ in ls:
                total += 1
                if base in known:
                    hit += 1
                else:
                    miss[base] += 1
                    example.setdefault(base, (readings.get(base, ""), t.get("es") or ""))
            if t.get("lemmas") != ls:
                t["lemmas"] = ls
                changed = True
    if changed:
        dialogue.write_text(json.dumps(doc, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    MISSING_CSV.parent.mkdir(parents=True, exist_ok=True)
    with open(MISSING_CSV, "w", encoding="utf-8", newline="") as fo:
        w = csv.writer(fo)
        w.writerow(["lemma", "reading", "count", "example"])
        for base, n in sorted(miss.items(), key=lambda kv: (-kv[1], kv[0])):
            w.writerow([base, example[base][0], n, example[base][1]])
    if verbose:
        pct = f"{hit / total:.0%}" if total else "-"
        print(f"레마 {total} · 단어장 있음 {hit}({pct}) · 없는 레마 {len(miss)}종 → {MISSING_CSV.relative_to(GIT_ROOT)}")
    return total, hit, miss


if __name__ == "__main__":
    wp = None
    if "--words" in sys.argv:
        wp = Path(sys.argv[sys.argv.index("--words") + 1])
    run(words_csv=wp)
