#!/usr/bin/env python3
"""「외국어 단어」(영어에서 온 미얀마어 낱말) 데이터 → assets/data/vocab/gairaigo.json (일본어앱 gairaigo 의 미얀마어판, 2026-11-19).

낱말 목록만(문장 없음). 낱말은 앱 단어표(freq/lang_es_top.csv)·회화 편 레마·여행 단어에 있는 것을 먼저 골랐다(src 칸:
F=절벽 단어 순위, D=회화 편에 나옴, T=여행 단어, -=목록 보충). 읽기(rd)는 tools/rd_my.py 규칙 변환.
단계 st: 1 = 회화·생활에 바로 나오는 핵심, 2 = 절벽 단어에 있는 것, 3 = 더 넓게.

  python3 tools/gairaigo_my.py
"""
import csv
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from rd_my import read  # noqa: E402

DATA = os.path.join(APP, "assets", "data")
OUT = os.path.join(DATA, "vocab", "gairaigo.json")

INTRO = ("미얀마어에는 영어에서 온 낱말이 많아요. 영어 소리를 미얀마 글자로 옮겨 적었기 때문에, "
         "소리 내어 읽으면 뜻이 떠올라요. 몇 가지 규칙만 알면 처음 보는 낱말도 읽을 수 있어요.")

RULES = [
    ["끝 자음 (t·k·n·m …)", "받침 기호 ် 로 닫기", "internet → အင်တာနက် · game → ဂိမ်း"],
    ["-er · -or · -ar 끝", "ာ (아) 로 끝내기", "computer → ကွန်ပျူတာ · doctor → ဒေါက်တာ"],
    ["r 소리", "거의 읽지 않아요", "car → ကား · card → ကတ်"],
    ["f 소리", "ဖ (ㅍ)", "phone → ဖုန်း · coffee → ကော်ဖီ"],
    ["v 소리", "ဗ (ㅂ)", "video → ဗီဒီယို"],
    ["모음으로 시작", "အ 로 시작", "OK → အိုကေ · account → အကောင့်"],
    ["긴 소리·힘준 소리", "성조 부호 း · ့", "phone → ဖုန်း · account → အကောင့်"],
    ["s 가 끝에 겹칠 때", "စ် 를 덧붙이기", "bus → ဘတ်စ် · passport → ပတ်စ်ပို့"],
    ["영어 + 미얀마 낱말", "뒤에 뜻 낱말을 붙여요", "ဘတ်စ်ကား = bus + ကား(차) · ကိတ်မုန့် = cake + မုန့်(과자)"],
]

# (줄기 id, 제목, 이모지, 규칙 설명, [(미얀마어, 영어, 한국어, 단계, 메모)])
BRANCHES = [
    ("final", "끝 자음 닫기", "🔚", "영어 낱말 끝의 자음은 받침 기호 ် 로 닫아요. 받침은 짧게 끊어 읽어요.", [
        ("ဖုန်း", "phone", "휴대폰 · 전화", 1, None),
        ("အင်တာနက်", "internet", "인터넷", 1, None),
        ("ဝိုင်ဖိုင်", "wifi", "와이파이", 1, None),
        ("ပတ်စ်ပို့", "passport", "여권", 1, None),
        ("ဟိုတယ်", "hotel", "호텔", 1, "끝 l 은 ယ် 로"),
        ("နံပါတ်", "number", "번호", 1, None),
        ("မိနစ်", "minute", "분 (시간)", 1, None),
        ("ဂိမ်း", "game", "게임", 2, None),
        ("ဘဏ်", "bank", "은행", 2, None),
        ("စက္ကန့်", "second", "초 (시간)", 2, None),
        ("ဘွတ်ကင်", "booking", "예약", 3, None),
        ("ကောလိပ်", "college", "대학", 3, None),
        ("ဂိုး", "goal", "골 (축구)", 3, "끝 l 은 읽지 않아요"),
    ]),
    ("a_end", "-er·-or 은 ာ", "🅰️", "영어 낱말 끝의 -er·-or·-ar·-a 는 ာ (아) 로 끝내요.", [
        ("ဒေတာ", "data", "데이터", 1, None),
        ("ဒေါ်လာ", "dollar", "달러", 1, None),
        ("ကွန်ပျူတာ", "computer", "컴퓨터", 2, None),
        ("ဒေါက်တာ", "doctor", "의사 · 박사", 2, None),
        ("ကင်မရာ", "camera", "카메라", 2, None),
        ("မစ္စတာ", "mister", "미스터 (~씨)", 3, None),
        ("ပါတနာ", "partner", "파트너", 3, None),
        ("စတစ်ကာ", "sticker", "스티커", 3, None),
        ("မီတာ", "meter", "미터", 3, None),
    ]),
    ("vowel", "모음 끝 그대로", "🎵", "영어 낱말이 모음으로 끝나면 비슷한 모음 기호로 그대로 적어요 (ီ 이 · ို 오).", [
        ("ကော်ဖီ", "coffee", "커피", 1, "f 는 ဖ"),
        ("ဗီဒီယို", "video", "영상", 1, "v 는 ဗ"),
        ("ကီလို", "kilo", "킬로 (무게)", 1, None),
        ("တက္ကစီ", "taxi", "택시", 1, None),
        ("ဘက်ထရီ", "battery", "배터리", 2, None),
        ("ပါတီ", "party", "파티", 2, None),
        ("ရေဒီယို", "radio", "라디오", 3, None),
        ("တီဗီ", "TV", "텔레비전", 3, None),
        ("ပီဇာ", "pizza", "피자", 3, None),
        ("ဘီယာ", "beer", "맥주", 3, None),
        ("ဆိုဖာ", "sofa", "소파 (긴 의자)", 3, None),
        ("ကာရာအိုကေ", "karaoke", "노래방", 3, "일본어에서 영어를 거쳐 온 말"),
        ("ပင်နယ်တီ", "penalty", "페널티", 3, None),
    ]),
    ("a_start", "모음 시작은 အ", "🔤", "영어 낱말이 모음으로 시작하면 맨 앞에 အ 를 써요.", [
        ("အိုကေ", "OK", "좋아 · 오케이", 1, None),
        ("အကောင့်", "account", "계정 · 계좌", 3, None),
        ("အဲကွန်း", "air-con", "에어컨", 3, None),
    ]),
    ("talk", "말버릇·인사", "💬", "말할 때 그대로 섞어 쓰는 영어 인사말이에요.", [
        ("ဟယ်လို", "hello", "여보세요 · 안녕", 1, "전화 받을 때"),
        ("ဆောရီး", "sorry", "미안", 1, None),
        ("ဘိုင်", "bye", "안녕 (헤어질 때)", 2, None),
    ]),
    ("compound", "영어 + 미얀마 낱말", "🧩", "영어 낱말 뒤에 뜻을 알려 주는 미얀마 낱말을 붙인 말이에요. r 소리는 거의 읽지 않아요 (car → ကား).", [
        ("ကား", "car", "차 · 버스", 1, "r 은 읽지 않아요"),
        ("ဘတ်စ်ကား", "bus", "버스", 1, "bus + ကား(차)"),
        ("ကိတ်မုန့်", "cake", "케이크", 1, "cake + မုန့်(과자)"),
        ("ကတ်", "card", "카드", 2, "r 은 읽지 않아요"),
        ("ဘောလုံး", "ball", "공 · 축구", 2, "ball + လုံး(둥근 것)"),
        ("ဖုန်းနံပါတ်", "phone number", "전화번호", 2, None),
        ("ကားဂိတ်", "car gate", "버스 터미널", 3, "ကား + gate"),
    ]),
]


def sources():
    freq = {r["word"]: r["rank"] for r in csv.DictReader(open(os.path.join(DATA, "freq", "lang_es_top.csv"), encoding="utf-8"))}
    dlg = set()
    for p in glob.glob(os.path.join(DATA, "dialogues", "R*", "*", "*.json")):
        for t in json.load(open(p, encoding="utf-8"))["turns"]:
            dlg.update(l[1] for l in (t.get("lemmas") or []))
            dlg.update(t["my"].replace("။", " ").replace("၊", " ").split())
    travel = set()

    def walk(o):
        if isinstance(o, dict):
            if "tx" in o:
                travel.add(o["tx"])
            for v in o.values():
                walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)

    walk(json.load(open(os.path.join(DATA, "vocab", "travel_words.json"), encoding="utf-8")))
    return freq, dlg, travel


def main():
    freq, dlg, travel = sources()
    seen = set()
    branches = []
    for bid, title, emoji, rule, words in BRANCHES:
        out = []
        for my, en, ko, st, note in words:
            assert my not in seen, my
            seen.add(my)
            src = "".join([f"F{freq[my]}" if my in freq else "", "D" if my in dlg else "", "T" if my in travel else ""]) or "-"
            w = {"my": my, "en": en, "ko": ko, "rd": read(my), "st": st, "src": src}
            if note:
                w["note"] = note
            out.append(w)
        branches.append({"id": bid, "title": title, "emoji": emoji, "rule": rule, "words": out})
    doc = {"_meta": "tools/gairaigo_my.py 가 만든다 — 영어에서 온 낱말 목록(문장 없음). 손으로 고치지 말 것.",
           "intro": INTRO, "rules_table": RULES, "branches": branches}
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
        f.write("\n")
    n = len(seen)
    have = sum(1 for b in branches for w in b["words"] if w["src"] != "-")
    print(f"{OUT} — 줄기 {len(branches)} · 낱말 {n} (앱 데이터에 있는 것 {have}) · 단계 "
          + " / ".join(f"{s}: {sum(1 for b in branches for w in b['words'] if w['st'] == s)}" for s in (1, 2, 3)))


if __name__ == "__main__":
    main()
