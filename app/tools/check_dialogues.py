#!/usr/bin/env python3
"""회화 자동 검사 v2 — 편 파일(`assets/data/dialogues/R<레벨>/<주제>/<편id>.json`) 기준. 2026-11-07 회화 작성 해제 뒤 새 구조.
공통 원칙(https://talkverse.uk/talkverse/dialogue-rules/ §13 ①) + 미얀마어 특이점(docs/DIALOGUE_RULES_MY.md·DIALOGUE_WRITER_MY.md).

  python3 tools/check_dialogues.py                    # dialogues/R*/**/*.json 전부
  python3 tools/check_dialogues.py <파일|폴더> ...     # 일부만
  python3 tools/check_dialogues.py --stats            # 반전 종류 비율·어휘 통계까지
  python3 tools/check_dialogues.py --fix-rd           # 모든 턴의 rd 를 tools/rd_my.py 로 다시 만듦(턴에 "rd_manual": true 면 건너뜀) —
                                                      #   덮어쓰기 전에 바뀌는 턴 수와 40턴 표본을 <git 루트>/data/review/write/rd_diff_sample.md 에 쓴다
검사: 필수 필드 · 턴 수(R1 6~8 / R2 8~12 / R3 12~16) · 턴 길이(어절·독음 음절) · 1단어 단답(채팅·반전·마지막 턴 제외) ·
      독음 한글만 · twist 1회(후반)·twist_type · flags · 화자가 speakers 에 있음 · A(학습자) 대사에 1인칭·성별 끝말 없음 ·
      어휘 상한(R1 ≤500위 · R2 ≤1,000위 · R3 ≤1,500위, 나눈 순위 `corpus/freq_my_split.tsv` 기준 — 상한 밖 내용어가 편당 7개 이상이면 오류(4~6 경고)) ·
      출처·작품명 금지어. 오류가 하나라도 있으면 종료 코드 1."""
import csv
import json
import random
import re
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rd_my  # noqa: E402  독음 생성기(tools/rd_my.py)

ROOT = Path(__file__).resolve().parent.parent  # app/
GIT_ROOT = ROOT.parent
DLG = ROOT / "assets/data/dialogues"
WORDS_CSV = ROOT / "assets/data/freq/lang_es_top.csv"
SPLIT_TSV = GIT_ROOT / "corpus/freq_my_split.tsv"
RD_DIFF_MD = GIT_ROOT / "data/review/write/rd_diff_sample.md"
LEARNER_NAME = "အဲလက်စ်"  # 학습자 A 고정 이름(알렉스, 사용자 결정 2026-11-07 — {name} 자리표시 폐지)
# 인물 이름 — 어휘 분절(segment)에서 조사로 쪼개지 않는다(ကိုကို → ကို+ကို 금지)
NAMES = {"စုစု", "မေ", "ကိုကို", "ဇော်", LEARNER_NAME}

TURNS = {"R1": (6, 8), "R2": (8, 12), "R3": (12, 16)}
# (최소 어절, 최대 어절, 독음 최대 음절) — 미얀마어 기준(DIALOGUE_RULES_MY.md)
LENGTH = {"R1": (2, 9, 22), "R2": (2, 12, 30), "R3": (1, 999, 999)}
CAP = {"R1": 500, "R2": 1000, "R3": 1500}
KINDS = {"survival", "short", "long", "chat"}
TWIST_TYPES = {"chaos", "slip", "reveal", "emotion", "ignore"}
FLAGS_OK = {"alcohol", "profanity_mild", "jealousy", "haggle", "romance", "argument"}
ISLANDS = {"survival", "friends", "love", "life", "travel", "culture", "work", "study"}
REQUIRED = ["id", "region", "island", "kind", "title", "emoji", "scene", "speakers", "register", "twist", "twist_type", "turns"]
BANNED = re.compile(r"opus|opensubtitles|netflix|youtube|유튜브|넷플릭스|자막\s*코퍼스|말뭉치\s*이름", re.I)
MY_PUNCT = "။၊…?!,.;:()\"'[]{}-–—/"
HANGUL = re.compile(r"[가-힣]")
NON_RD = re.compile(r"[^가-힣\s…,.?!\-~·()]")
LEARNER_FORBIDDEN = ["ကျွန်တော်", "ကျွန်မ", "ခင်ဗျ", "ဗျာ", "ရှင့်", "ရှင်။", " ရှင်"]


def words(s: str):
    s = re.sub(r"\{[a-z_]+\}", " ", s)
    return [w for w in re.split(r"\s+", s.translate(str.maketrans("", "", MY_PUNCT))) if w]


def load_known():
    with WORDS_CSV.open(encoding="utf-8") as f:
        return {r["word"] for r in csv.DictReader(f)} - {""}


def load_ranks():
    if not SPLIT_TSV.exists():
        return {}
    out = {}
    for i, line in enumerate(SPLIT_TSV.open(encoding="utf-8"), 1):
        out.setdefault(line.split("\t")[0], i)
    return out


_PEEL = sorted(["ပါတယ်", "မလား", "မလဲ", "သလား", "တယ်", "မယ်", "ပါ", "ဘူး", "လား", "လဲ", "တာ", "ပြီ", "ပြီး", "နေ", "တဲ့", "ရင်", "လို့", "မှာ",
                "ကို", "က", "နဲ့", "တော့", "ပဲ", "လေ", "နော်", "ခဲ့", "ချင်", "နိုင်", "ရ", "ကြ", "လိုက်", "ထား", "ပေး", "သွား", "ဖို့", "တွေ",
                "ရဲ့", "မှ", "လည်း", "ပေါ့", "ကြည့်", "မယ့်", "ရော", "ဆို", "ဆိုရင်", "ဗျ", "ရှင်", "ဦး", "စမ်း", "စရာ", "လုံး", "ဘက်", "တိုင်း", "ရမလား", "ရမယ်", "သေး", "ချင်တယ်", "နေတယ်"], key=len, reverse=True)


def segment(w, known, depth=0):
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


def check_file(path: Path, known: set, ranks: dict, stats: dict):
    errors, warns = [], []
    try:
        ep = json.loads(path.read_text(encoding="utf-8"))
    except Exception as e:
        return [f"{path.name}: JSON 오류 {e}"], []
    eid = ep.get("id", path.stem)
    for k in REQUIRED:
        if k not in ep:
            errors.append(f"{eid}: 필수 필드 {k} 없음")
    if ep.get("id") != path.stem:
        errors.append(f"{eid}: id 와 파일 이름 다름({path.stem})")
    region, island, kind = ep.get("region"), ep.get("island"), ep.get("kind")
    if region not in TURNS:
        errors.append(f"{eid}: region {region} (R1·R2·R3)")
    if island not in ISLANDS:
        errors.append(f"{eid}: island {island}")
    if kind not in KINDS:
        errors.append(f"{eid}: kind {kind}")
    if path.parent.name != island or path.parent.parent.name != region:
        errors.append(f"{eid}: 폴더 {path.parent.parent.name}/{path.parent.name} 와 region/island 불일치")
    if ep.get("twist_type") not in TWIST_TYPES:
        errors.append(f"{eid}: twist_type {ep.get('twist_type')}")
    bad = set(ep.get("flags") or []) - FLAGS_OK
    if bad:
        errors.append(f"{eid}: flags 허용값 아님 {bad}")
    spk = ep.get("speakers") or {}
    if spk.get("A") != LEARNER_NAME:
        errors.append(f"{eid}: speakers.A 는 {LEARNER_NAME} 이어야 함")
    turns = ep.get("turns") or []
    n = len(turns)
    if region in TURNS:
        lo, hi = TURNS[region]
        if not lo <= n <= hi:
            errors.append(f"{eid}: {region} 턴 수 {n} (허용 {lo}~{hi})")
    tw = ep.get("twist")
    if not isinstance(tw, int) or not 1 <= tw <= n:
        errors.append(f"{eid}: twist 턴 번호 {tw}")
    elif tw <= n / 2:
        errors.append(f"{eid}: twist 위치 {tw}/{n} — 본론 후반이어야 함")
    text_all = json.dumps(ep, ensure_ascii=False)
    if BANNED.search(text_all):
        errors.append(f"{eid}: 출처·작품명 금지어 포함")
    over = []
    for i, t in enumerate(turns, 1):
        tid = f"{eid}#{i}"
        if t.get("num") != i:
            errors.append(f"{tid}: num 이 순서와 다름({t.get('num')})")
        s = t.get("speaker")
        if s not in spk:
            errors.append(f"{tid}: 화자 {s} 가 speakers 에 없음")
        my, rd, ko = t.get("my") or "", t.get("rd") or "", t.get("ko") or ""
        if not my:
            errors.append(f"{tid}: 미얀마어(my) 없음")
        if not rd or not HANGUL.search(rd):
            errors.append(f"{tid}: 한글 독음(rd) 없음")
        elif NON_RD.search(rd):
            errors.append(f"{tid}: 독음에 한글·문장부호 외 문자 {NON_RD.findall(rd)}")
        if not ko:
            errors.append(f"{tid}: 뜻(ko) 없음")
        if s == "A":
            for f_ in LEARNER_FORBIDDEN:
                # ရှင်းရှင်း(분명히)·ရှင်း(깨끗) 은 다른 낱말 — ရှင် 바로 뒤에 း 가 오면 끝말이 아님(2026-11-18)
                if f_ in (my + "။").replace("ရှင်း", "◇"):
                    errors.append(f"{tid}: 학습자(A) 대사에 1인칭·성별 끝말 {f_.strip()} — 남녀 공용으로")
                    break
        ws = words(my)
        if region in LENGTH:
            lo, hi, syl = LENGTH[region]
            last_or_twist = i == n or i == tw or kind == "chat"
            if len(ws) < lo and not last_or_twist:
                errors.append(f"{tid}: {region} 1단어 단답 — '{my}'")
            if len(ws) > hi:
                errors.append(f"{tid}: 어절 {len(ws)} > {hi}")
            if len(HANGUL.findall(rd)) > syl:
                errors.append(f"{tid}: 독음 {len(HANGUL.findall(rd))}음절 > {syl}")
        if kind == "chat" and t.get("ui") != "bubble":
            warns.append(f"{tid}: 채팅 편인데 ui:bubble 없음")
        # 어휘 상한
        for w in ws:
            for piece in segment(w, known) or [w]:
                r = ranks.get(piece)
                stats["lemmas"] += 1
                if piece in known:
                    stats["known"] += 1
                if r is None or r > CAP.get(region, 1500):
                    if piece not in known and piece not in NAMES:  # 인물 이름은 어휘 상한에 안 센다
                        over.append(piece)
    if over:
        uniq = sorted(set(over))
        msg = f"{eid}: 상한({CAP.get(region)}위)·단어장 밖 내용어 {len(uniq)}개 — {' '.join(uniq)}"
        (errors if len(uniq) > 6 else warns).append(msg)  # 4~6개 경고, 7개부터 오류
    stats["twist"][ep.get("twist_type")] += 1
    stats["kind"][kind] += 1
    stats["region"][region] += 1
    stats["love_emotion"] += 1 if island == "love" and ep.get("twist_type") == "emotion" else 0
    return errors, warns


def fix_rd(files):
    """모든 턴의 rd 를 rd_my.read(my) 로 다시 만든다(rd_manual 턴 제외). 덮어쓰기 전에 바뀌는 턴 수·표본 40턴을 RD_DIFF_MD 에 쓴다."""
    docs, changes = {}, []
    total = 0
    for f in files:
        ep = json.loads(f.read_text(encoding="utf-8"))
        docs[f] = ep
        for t in ep.get("turns") or []:
            total += 1
            if t.get("rd_manual") is True:
                continue
            new = rd_my.read(t.get("my") or "")
            if new != (t.get("rd") or ""):
                changes.append((f"{ep.get('id', f.stem)}#{t.get('num')}", t.get("my") or "", t.get("rd") or "", new))
    random.seed(20261107)
    sample = sorted(random.sample(changes, min(40, len(changes))))
    RD_DIFF_MD.parent.mkdir(parents=True, exist_ok=True)
    lines = [f"# rd 재생성 표본 — 바뀐 턴 {len(changes)} / 전체 {total} (tools/check_dialogues.py --fix-rd, tools/rd_my.py)", "",
             "| 턴 | 미얀마어 | 이전 rd | 새 rd |", "|---|---|---|---|"]
    lines += [f"| {tid} | {my} | {old} | {new} |" for tid, my, old, new in sample]
    RD_DIFF_MD.write_text("\n".join(lines) + "\n", encoding="utf-8")
    changed_files = 0
    for f, ep in docs.items():
        dirty = False
        for t in ep.get("turns") or []:
            if t.get("rd_manual") is True:
                continue
            new = rd_my.read(t.get("my") or "")
            if new != (t.get("rd") or ""):
                t["rd"] = new
                dirty = True
        if dirty:
            f.write_text(json.dumps(ep, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
            changed_files += 1
    print(f"== --fix-rd: 턴 {len(changes)}/{total} 바뀜 · 파일 {changed_files} · 표본 {RD_DIFF_MD.relative_to(GIT_ROOT)}")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    files = []
    for a in args or [DLG]:
        p = Path(a).resolve()
        files += sorted(p.rglob("r*_*.json")) if p.is_dir() else [p]
    files = [f for f in files if f.suffix == ".json" and f.name[0] == "r"]
    if "--fix-rd" in sys.argv:
        fix_rd(files)
    known, ranks = load_known(), load_ranks()
    stats = {"lemmas": 0, "known": 0, "twist": Counter(), "kind": Counter(), "region": Counter(), "love_emotion": 0}
    total_err = 0
    for f in files:
        errors, warns = check_file(f, known, ranks, stats)
        if errors or warns:
            print(f"== {f.relative_to(ROOT)}: 오류 {len(errors)} · 경고 {len(warns)}")
        for e in errors:
            print("  ERROR", e)
        for w in warns:
            print("  WARN ", w)
        total_err += len(errors)
    n = len(files)
    chaos = stats["twist"]["chaos"]
    print(f"== 편 {n} · 오류 {total_err} · 구간 {dict(stats['region'])} · 종류 {dict(stats['kind'])}")
    if n:
        print(f"   반전 {dict(stats['twist'])} · chaos {chaos / n:.0%}(30% 이상이어야 함) · 어휘 단어장 일치 {stats['known'] / max(1, stats['lemmas']):.0%}")
        if n >= 10 and chaos / n < 0.30:
            print("  ERROR chaos 비율 30% 미만")
            total_err += 1
    sys.exit(1 if total_err else 0)


if __name__ == "__main__":
    main()
