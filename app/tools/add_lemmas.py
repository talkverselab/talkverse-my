#!/usr/bin/env python3
"""회화 턴마다 `lemmas`([표면형, 기본형, 읽기]) 를 채운다 — 문장 레마 ↔ 단어장 연결(2026-11-04, 일본어앱 add_lemmas.py 의 미얀마어판).

대상 = 편 파일 전부 `assets/data/dialogues/R*/<주제>/<편>.json`(2026-11-07 새 구조, 옛 L1.json 폐기). 턴의 미얀마어 칸은 `my`.
미얀마어는 활용이 없으므로 토큰 = `my` 를 공백으로 나눈 어절(미얀마 문장부호 ။ ၊ … 와 ASCII 문장부호 제거). 어절이 단어장 표제어가 아니면
조사·종결·보조 표지(ပါ·တယ်·က·တာ …, 단어장에 있는 것만)를 끝에서 떼어 표제어 조각 여러 개로 나눈다(ပေးပါ → ပေး+ပါ, လာတာပါ → လာ+တာ+ပါ).
읽기 = 그림 단어 목록(talkversehanja `talkverse_art/words/my.csv` 의 `reading`, 라틴 전사). 목록에 없는 어절은 읽기 ''.
단어장(앱 Drift `words` 표 = `assets/data/freq/lang_es_top.csv`)에 없는 레마는 빈도순으로 `<git 루트>/data/review/write/missing_lemmas.csv`
(uk 세션에 넘기는 목록). 회화 본문(my·rd·ko·tags·twist·flags)은 건드리지 않고 `lemmas` 만 더한다.

  python3 tools/add_lemmas.py                 # R*/ 아래 편 파일 전부에 lemmas 채움 + missing_lemmas.csv
  python3 tools/add_lemmas.py <폴더|파일>…     # 일부만(missing_lemmas.csv 는 그 범위만 집계)
  python3 tools/add_lemmas.py --words <my.csv>  # 읽기 출처를 로컬 파일로(오프라인)
편을 쓰거나 고친 뒤 작가 세션이 직접 돌린다(`docs/DIALOGUE_WRITER_MY.md` 「쓴 뒤」). `tools/content_my.py` 는 더 이상 회화를 쓰지 않는다."""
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
DIALOGUES = ROOT / "assets/data/dialogues"
WORDS_CSV = ROOT / "assets/data/freq/lang_es_top.csv"
MISSING_CSV = GIT_ROOT / "data/review/write/missing_lemmas.csv"
READING_URL = "https://raw.githubusercontent.com/talkverselab/talkversehanja/main/talkverse_art/words/my.csv"

# 미얀마 문장부호(။ ၊)·말줄임·ASCII 문장부호 — 토큰에서 지운다
_PUNCT = "။၊…?!,.;:()\"'[]{}-–—/"
_PUNCT_RE = re.compile("[" + re.escape(_PUNCT) + "]")
_VAR_RE = re.compile(r"\{[a-z_]+\}")  # {name} 같은 자리표시
# 인물 이름 — 조사로 쪼개지 않는다(ကိုကို → ကို+ကို 금지). check_dialogues.py NAMES 와 같게.
NAMES = {"စုစု", "မေ", "ကိုကို", "ဇော်", "အဲလက်စ်"}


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
    부정 접두 မ 도 뗀다. 인물 이름(NAMES)은 쪼개지 않는다. 못 나누면 None."""
    if w in known or w in NAMES:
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


# 단어장에 없지만 한 낱말인 것 — 조각으로 나누면 엉뚱한 뜻이 나온다(ကိုရင် 사미승 → 「~을/를」+「~하면」). 한 어절 안에서만 잇는다(12-26)
JOIN = {"ကနေ", "မလို့", "မနှစ်က", "ကိုရင်", "ကန်တော့", "ဆူးလေ", "ခဏခဏ", "မြေပဲ"}
# 문장마다 바로잡은 것 {문장: [[몇째 칩, 기본형, 뜻]]} — 뜻이 있으면 넷째 칸(단어장 뜻과 다른 이 문장의 뜻), 기본형이 여럿이면 다시 나눔
SENSE = json.loads((ROOT / "tools/lemma_sense_my.json").read_text(encoding="utf-8")) if (ROOT / "tools/lemma_sense_my.json").exists() else {}


def join(ls, readings):
    out, i = [], 0
    while i < len(ls):
        for n in (3, 2):
            g = ls[i:i + n]
            w = "".join(x[1] for x in g)
            if len(g) == n and len({x[0] for x in g}) == 1 and w in JOIN and w in g[0][0]:
                out.append([g[0][0], w, readings.get(w) or " ".join(x[2] for x in g if x[2])])
                i += n
                break
        else:
            out.append(ls[i])
            i += 1
    return out


def refine(text, ls, readings):
    """JOIN 으로 잇고, SENSE 에 적힌 문장은 칩의 기본형·뜻을 바로잡는다."""
    out = join(ls, readings)
    for i, bases, sense in sorted(SENSE.get(text, []), reverse=True):
        x = out[i]
        out[i:i + 1] = [[x[0], b, readings.get(b, "")] for b in bases] if len(bases) > 1 or bases[0] != x[1] else [x[:3] + [sense]]
    return out


def episode_files(targets=None):
    """편 파일 목록 — 기본은 dialogues/R*/<주제>/*.json 전부, 인자로 폴더·파일을 주면 그 범위만. 정렬된 리스트."""
    if not targets:
        return sorted(p for p in DIALOGUES.glob("R*/*/*.json") if p.is_file())
    out = []
    for t in targets:
        p = Path(t)
        if not p.is_absolute():
            p = (ROOT / p) if (ROOT / p).exists() else (Path.cwd() / p)
        out += sorted(p.rglob("*.json")) if p.is_dir() else [p]
    return out


def load_readings(path: Path | None = None, fallback_docs=()) -> dict:
    """어절 → 라틴 읽기. 로컬 파일 → GitHub my.csv → (실패 시) 기존 편 파일의 lemmas 에 든 읽기."""
    raw = None
    if path is not None:
        raw = Path(path).read_text(encoding="utf-8")
    else:
        try:
            with urllib.request.urlopen(urllib.request.Request(READING_URL, headers={"User-Agent": "talkverse-my/0.1"}), timeout=15) as r:
                raw = r.read().decode("utf-8")
        except Exception as e:  # 오프라인
            print(f"add_lemmas: 읽기 목록을 받지 못함({e}) — 기존 lemmas 의 읽기를 재사용", file=sys.stderr)
    out = json.loads((ROOT / "tools/reading_fix_my.json").read_text(encoding="utf-8"))  # 이 앱에서 고친 읽기(12-26)가 목록 것보다 먼저
    if raw:
        for row in csv.DictReader(io.StringIO(raw)):
            w, rd = (row.get("word") or "").strip(), (row.get("reading") or "").strip()
            if w and rd and w not in out:
                out[w] = rd
    for doc in fallback_docs:
        for t in doc.get("turns", []):
            for l in t.get("lemmas") or []:
                if len(l) >= 3 and l[2] and l[1] not in out:
                    out[l[1]] = l[2]
    return out


def load_known(path: Path = WORDS_CSV) -> set:
    """앱 단어장(words 표)에 들어가는 어형 집합."""
    with open(path, encoding="utf-8", newline="") as f:
        return {(r.get("word") or "").strip() for r in csv.DictReader(f)} - {""}


def run(targets=None, words_csv: Path | None = None, verbose: bool = True) -> tuple[int, int, Counter]:
    """편 파일(기본 R*/ 전부)의 모든 턴에 lemmas 를 채우고 missing_lemmas.csv 를 쓴다. 반환 (레마 수, 단어장 있음 수, 없는 레마 Counter)."""
    files = episode_files(targets)
    docs = {}
    for f in files:
        try:
            docs[f] = json.loads(f.read_text(encoding="utf-8"))
        except (OSError, ValueError) as e:  # 다른 세션이 쓰는 중인 파일은 건너뜀
            print(f"add_lemmas: {f.relative_to(ROOT)} 읽기 실패({e}) — 건너뜀", file=sys.stderr)
    readings = load_readings(words_csv, fallback_docs=docs.values())
    known = load_known()
    miss, example = Counter(), {}
    total = hit = 0
    changed_files = 0
    for f, doc in docs.items():
        changed = False
        for t in doc.get("turns", []):
            text = t.get("my") or t.get("es") or ""
            ls = refine(text, lemmas_for(text, readings, known), readings)
            for _, base, *_ in ls:
                total += 1
                if base in known:
                    hit += 1
                else:
                    miss[base] += 1
                    example.setdefault(base, (readings.get(base, ""), t.get("my") or t.get("es") or ""))
            if t.get("lemmas") != ls:
                t["lemmas"] = ls
                changed = True
        if changed:
            f.write_text(json.dumps(doc, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
            changed_files += 1
    MISSING_CSV.parent.mkdir(parents=True, exist_ok=True)
    with open(MISSING_CSV, "w", encoding="utf-8", newline="") as fo:
        w = csv.writer(fo)
        w.writerow(["lemma", "reading", "count", "example"])
        for base, n in sorted(miss.items(), key=lambda kv: (-kv[1], kv[0])):
            w.writerow([base, example[base][0], n, example[base][1]])
    if verbose:
        pct = f"{hit / total:.0%}" if total else "-"
        print(f"편 {len(docs)}(고침 {changed_files}) · 레마 {total} · 단어장 있음 {hit}({pct}) · 없는 레마 {len(miss)}종 → {MISSING_CSV.relative_to(GIT_ROOT)}")
    return total, hit, miss


if __name__ == "__main__":
    args = sys.argv[1:]
    wp = None
    if "--words" in args:
        i = args.index("--words")
        wp = Path(args[i + 1])
        del args[i:i + 2]
    run(targets=args or None, words_csv=wp)
