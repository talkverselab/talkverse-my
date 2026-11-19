#!/usr/bin/env python3
"""「언어감각 익히기」 과정 데이터 생성기 → assets/data/grammar/sense_course.json (일본어앱 sense_course 의 미얀마어판, 2026-11-19).

회화 원칙: 미얀마어 문장은 Claude 가 쓰지 않는다. 외울 대화·참고 예문은 전부 기존 회화 편 파일
(assets/data/dialogues/R*/**/*.json, 대사 = Grok)의 턴을 `my`·`rd`·`ko` 그대로 가져오고 출처(편 id·턴 번호)를 `src` 에 적는다.
이 파일이 쓰는 것은 한국어 제목·안내·참고 설명과 색 표시 규칙뿐이다.

- 급마다 외울 대화 1회(`kind: memorize`, 한 편의 이어진 턴 8~14줄) + 참고 1개(`kind: ref`, 표지마다 설명 + 짧은 회화 턴 1~2개).
- 색 표시 `{글자|번호}` = 그 급에서 보는 표지. 같은 번호 = 같은 색, 뜻은 `legend`. 표시를 지우면 원문과 똑같다(검사함).
- L3 외래어는 참고 대신 「외국어 단어」 메뉴로 가는 버튼(`open: gairaigo`).

  python3 tools/sense_course_my.py          # 다시 만든다(회화를 고친 뒤)
  python3 tools/sense_course_my.py --check  # 지금 JSON 의 문장이 회화 편과 글자 하나까지 같은지만 본다(다르면 1)
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
DATA = os.path.join(APP, "assets", "data")
OUT = os.path.join(DATA, "grammar", "sense_course.json")

NAME_KO = {"အဲလက်စ်": "알렉스", "စုစု": "수수", "ကိုကို": "코코", "မေ": "메", "ဇော်": "조"}
PUNCT = "။၊…?!,."


def load_eps():
    eps = {}
    for p in sorted(glob.glob(os.path.join(DATA, "dialogues", "R*", "*", "*.json"))):
        d = json.load(open(p, encoding="utf-8"))
        eps[d["id"]] = d
    return eps


# ── 색 표시 규칙 ──
# 규칙 = (번호, 정규식). 어절(공백으로 나눈 조각, 끝 문장부호 뺌) 하나에 정규식을 맞춰 `m` 그룹을 칠한다.
def W(*words):
    """어절 전체가 이 낱말일 때."""
    return r"^(?P<m>" + "|".join(map(re.escape, words)) + r")$"


def END(*sfx):
    """어절 끝(뒤에 붙는 말까지) — 앞에 다른 글자가 있을 때."""
    return r"(?<=.)(?P<m>" + "|".join(map(re.escape, sfx)) + r")$"


def mark_line(text, rules):
    out = []
    used = set()
    for tok in re.split(r"(\s+)", text):
        if not tok or tok.isspace():
            out.append(tok)
            continue
        core = tok.rstrip(PUNCT)
        tail = tok[len(core):]
        lead_len = len(core) - len(core.lstrip(PUNCT))
        lead, core = core[:lead_len], core[lead_len:]
        spans = []
        for n, rx in rules:
            for m in re.finditer(rx, core):
                s, e = m.span("m")
                if s == e or any(not (e <= a or s >= b) for a, b, _ in spans):
                    continue
                spans.append((s, e, n))
                used.add(n)
        spans.sort()
        piece, i = [], 0
        for s, e, n in spans:
            piece.append(core[i:s])
            piece.append("{%s|%d}" % (core[s:e], n))
            i = e
        piece.append(core[i:])
        out.append(lead + "".join(piece) + tail)
    return "".join(out), used


def plain(s):
    return re.sub(r"\{([^|}]+)\|\d+\}", r"\1", s)


# ── 급 설계(한국어 설명만 Claude, 문장은 회화 편에서) ──
# memorize: [(편 id, 첫 턴 num, 끝 턴 num), …]
# legend: [(번호, 표시 글자, 한국어 뜻)] · rules: [(번호, 정규식)]
# ref: [(머리, 설명, 예문 찾는 정규식(문장 전체 대상))]
LEVELS = [
    dict(
        id="L1", title="조사 익히기",
        lesson_title="조사 익히기 (က·ကို·မှာ·နဲ့·ထက်)",
        note="일부러 조사를 설명하지 않았어요. 대화를 외우면 저절로 익혀요. 색 글자가 조사예요.",
        memorize=[("r2_culture_b5", 1, 10)],
        legend=[(1, "က", "~이/가 · ~은/는"), (2, "ကို", "~을/를 · ~에게"), (3, "မှာ", "~에(서)"),
                (4, "နဲ့", "~와/과 · ~(으)로"), (5, "ထက်", "~보다")],
        rules=[(1, W("က")), (2, W("ကို")), (3, W("မှာ")), (4, W("နဲ့")), (5, W("ထက်"))],
        footnotes=[
            "미얀마어 조사는 낱말 뒤에 따로 붙어요 — 한국어처럼 「명사 + 조사」 순서예요 (ဆိုင် မှာ = 가게에서).",
            "က 는 「~이/가」와 「~은/는」을 함께 맡아요. 무엇을 말하려는지 앞에 세울 때도 써요.",
            "말할 때는 조사를 자주 빼요 — 빼도 뜻이 통하면 안 써요.",
        ],
        ref_title="조사 한눈에 (က·ကို·မှာ·နဲ့·ရဲ့·ထဲ·ထက်)",
        ref=[
            ("က  ~이/가 · ~은/는 · ~에서", "주어나 말하려는 대상 뒤. 장소·때 뒤에 오면 「~에서(부터)」.", r"(^|\s)က(\s|[။၊]|$)"),
            ("ကို  ~을/를 · ~에게", "목적어 뒤. 사람 뒤에 오면 「~에게」, 장소 뒤에 오면 「~(으)로」.", r"(^|\s)ကို(\s|[။၊]|$)"),
            ("မှာ  ~에 · ~에서", "있는 곳·일어나는 곳·때. (동사 뒤의 မှာ 는 「~ㄹ 거야」 — L2)", r"(^|\s)မှာ(\s|[။၊]|$)"),
            ("နဲ့  ~와/과 · ~(으)로", "함께·수단. (동사 뒤 မ~နဲ့ 는 「~하지 마」 — L5)", r"[^\sမ]+\sနဲ့(\s|[။၊]|$)"),
            ("ရဲ့  ~의", "가진 사람·것. 말할 때는 자주 빼요 — ငါ့ (나의)처럼 소리가 바뀌기도 해요.", r"(^|\s)ရဲ့(\s|[။၊]|$)"),
            ("ထဲ  ~안 · ~속", "안쪽. ထဲ မှာ (안에), ထဲ က (안에서) 처럼 다른 조사와 함께.", r"(^|\s)ထဲ(\s|[။၊]|$)"),
            ("ထက်  ~보다", "견줄 때. ထက် ပို ~ = ~보다 더 ~.", r"(^|\s)ထက်(\s|[။၊]|$)"),
        ],
    ),
    dict(
        id="L2", title="서술어 끝 익히기",
        lesson_title="서술어 끝 (တယ်·မယ်·ပြီ·ဘူး·လား·လဲ)",
        note="문장 끝이 시간과 말투를 정해요. 색 글자만 바뀌는 걸 느껴 보세요.",
        memorize=[("r2_life_b7", 1, 10)],
        legend=[(1, "တယ်", "~다 · ~어요 (지금·지난 일)"), (2, "မယ်", "~ㄹ 거야 · ~ㄹ게"), (3, "ပြီ", "~했다 · 이제 ~다"),
                (4, "ဘူး", "~지 않다 (부정)"), (5, "လား", "~니? (예/아니오)"), (6, "လဲ", "~니? (뭐·왜·어디)")],
        rules=[(1, END("တယ်")), (2, END("မယ်")), (3, END("ပြီ")), (4, END("ဘူး")), (5, END("လား")), (5, W("လား")),
               (6, END("လဲ"))],
        footnotes=[
            "미얀마어 동사는 사람·시제에 따라 모양이 바뀌지 않아요. 끝에 붙는 말만 바꿔요.",
            "တယ် 는 지금 일과 지난 일 모두에 써요 — 「먹어요 / 먹었어요」를 앞뒤 말로 가려요.",
            "의문사(ဘာ 뭐 · ဘယ် 어디 · ဘာလို့ 왜)가 있으면 လဲ, 없으면 လား.",
        ],
        ref_title="서술어 끝 한눈에",
        ref=[
            ("~တယ်  ~다 · ~어요", "평서. 지금과 지난 일 모두.", r"တယ်။"),
            ("~မယ်  ~ㄹ 거야 · ~ㄹ게", "앞으로 할 일·마음먹은 일. 묻는 말은 ~မလဲ · ~မလား.", r"မယ်။"),
            ("~ပြီ  ~했다 · 이제 ~다", "다 됐거나 막 바뀐 상태.", r"ပြီ။"),
            ("မ~ဘူး  ~지 않다", "부정은 앞 မ + 끝 ဘူး 한 쌍 (L5).", r"^မ\S*ဘူး။"),
            ("~လား  ~니? (예/아니오)", "대답이 「응/아니」인 물음.", r"လား။"),
            ("~လဲ  ~니? (뭐·어디·왜)", "의문사와 함께.", r"လဲ။"),
        ],
    ),
    dict(
        id="L3", title="외국어 단어 익히기",
        lesson_title="외국어 단어 익히기 (영어 → 미얀마 글자)",
        note="영어에서 온 낱말은 소리만 듣고도 알 수 있어요. 색 글자가 영어에서 온 말이에요.",
        memorize=[("r1_life_b5", 1, 8)],
        legend=[(1, "ဖုန်း", "phone 휴대폰"), (2, "အင်တာနက်", "internet 인터넷"), (3, "ဒေတာ", "data 데이터"),
                (4, "ဝိုင်ဖိုင်", "wifi 와이파이"), (5, "ဗီဒီယို", "video 영상")],
        rules=[(1, W("ဖုန်း")), (2, W("အင်တာနက်")), (3, W("ဒေတာ")), (4, W("ဝိုင်ဖိုင်")), (5, W("ဗီဒီယို"))],
        footnotes=[
            "영어 끝 자음은 받침 기호 ် 로 닫아요 (internet → အင်တာနက်).",
            "f 소리는 ဖ (ㅍ), v 소리는 ဗ (ㅂ) 로 적어요 (phone → ဖုန်း, video → ဗီဒီယို).",
            "모음으로 시작하는 영어 낱말은 အ 로 시작해요 (internet → အင်…).",
        ],
        link="gairaigo",
        ref_open=("외국어 단어 익히기 메뉴 열기", "gairaigo"),
    ),
    dict(
        id="L4", title="존댓말·반말 익히기",
        lesson_title="존댓말·반말 (ပါ·ခင်ဗျာ·နော်)",
        note="친구끼리는 짧게, 가게 직원과는 ပါ 를 넣어 말해요. 같은 자리에서 두 말투가 섞여요.",
        memorize=[("r1_culture_a6", 1, 8), ("r1_travel_a6", 1, 8)],
        legend=[(1, "ပါ", "공손 (~요 · ~세요)"), (2, "ခင်ဗျာ", "남자의 공손한 끝말 (여자는 ရှင်)"), (3, "နော်", "~지? · ~요 (부드럽게)")],
        rules=[(1, END("ပါ", "ပါပြီ", "ပါဘူး", "ပါတယ်", "ပါဦး", "ပါရစေ")), (1, W("ပါ")), (1, W("ပါဦး")), (2, W("ခင်ဗျာ", "ရှင်", "ဗျ")),
               (3, W("နော်")), (3, END("နော်"))],
        footnotes=[
            "ပါ 는 동사 바로 뒤에 넣어요 — 반말 ယူမယ် (가질게) → 존댓말 ယူပါမယ် (가질게요).",
            "명령도 ပါ 하나로 부드러워져요 — ပေး (줘) → ပေးပါ (주세요).",
            "반말 명령은 동사 하나로 끝나요 — သောက် (마셔), ခေါက် (두드려).",
        ],
        ref_title="공손한 말 한눈에",
        ref=[
            ("~ပါ  ~요 · ~세요", "동사 뒤에 넣으면 공손해져요. 부탁 ~ပေးပါ = ~해 주세요.", r"ပေးပါ။"),
            ("ခင်ဗျာ · ရှင်  네 · ~요", "말끝에 붙이는 공손한 말. 남자는 ခင်ဗျာ(ဗျ), 여자는 ရှင်.", r"(^|\s)(ခင်ဗျာ|ရှင်|ဗျ)။"),
            ("နော်  ~지? · ~요", "확인하거나 부드럽게 할 때.", r"နော်။"),
            ("ကျေးဇူးပါ · တောင်းပန်ပါတယ်", "고마워요 · 죄송해요 — 자주 쓰는 공손한 인사.", r"^(ကျေးဇူး|တောင်းပန်ပါတယ်)"),
        ],
    ),
    dict(
        id="L5", title="부정 익히기",
        lesson_title="부정 (မ~ဘူး·မ~နဲ့)",
        note="부정은 앞에 မ, 끝에 ဘူး 를 함께 붙여요. 「하지 마」는 မ~နဲ့.",
        memorize=[("r2_life_b4", 1, 10)],
        legend=[(1, "မ", "부정 앞말 (안 ~)"), (2, "ဘူး", "부정 끝말 (~지 않다)"), (3, "နဲ့", "~하지 마 (မ~နဲ့)"),
                (4, "ဘဲ", "~하지 않고 (မ~ဘဲ)"), (5, "ရင်", "~하면 (မ~ရင် = 안 ~하면)")],
        rules=[(1, r"^(?P<m>မ)(?=\S*(ဘူး|နဲ့|ဘဲ|ရင်)$)"), (2, END("ဘူး")), (3, r"^မ\S+(?P<m>နဲ့)$"), (4, r"^မ\S+(?P<m>ဘဲ)$"),
               (5, r"^မ\S+(?P<m>ရင်)$")],
        footnotes=[
            "မ 는 동사 바로 앞, ဘူး 는 맨 끝 — မဟုတ်ပါဘူး (아니에요) 처럼 ပါ 는 그 사이에 들어가요.",
            "「~하지 마」는 ဘူး 대신 နဲ့ — မပြောနဲ့ (말하지 마).",
            "မ~ဘူး 는 지금·지난 일 모두 — 「안 해 / 안 했어」는 앞뒤 말로 가려요.",
        ],
        ref_title="부정 한눈에",
        ref=[
            ("မ~ဘူး  ~지 않다", "동사 앞 မ + 끝 ဘူး.", r"^မ\S*ဘူး။"),
            ("မ~ပါဘူး  ~지 않아요", "공손하게는 ပါ 를 사이에.", r"^မ\S*ပါဘူး။"),
            ("မ~နဲ့  ~하지 마", "말리거나 금할 때.", r"မ\S+နဲ့။"),
            ("မ~သေးဘူး  아직 ~지 않았다", "သေး = 아직 (L9).", r"မ\S+သေးဘူး"),
        ],
    ),
    dict(
        id="L6", title="숫자·세는 말 익히기",
        lesson_title="숫자·세는 말 (တစ် လုံး·ဆယ် လုံး)",
        note="숫자 뒤에 「무엇을 세는지」를 붙여요. 한국어 「한 개·세 잔·두 명」과 같아요.",
        memorize=[("r1_life_b3", 1, 8)],
        legend=[(1, "တစ်·နှစ်·သုံး…", "숫자"), (2, "လုံး·ခွက်·ယောက်…", "세는 말 (개·잔·명…)"), (3, "ရာ·ထောင်·သောင်း", "백·천·만")],
        rules=[(1, W("တစ်", "နှစ်", "သုံး", "လေး", "ငါး", "ခြောက်", "ခုနစ်", "ရှစ်", "ကိုး", "ဆယ်")),
               (2, W("လုံး", "ခွက်", "ယောက်", "ခု", "ကောင်", "ပွဲ", "ကဒ်", "ချောင်း", "ပုံ", "ခါ", "ထည်", "တိုင်", "ရွက်")),
               (3, W("ရာ", "ထောင်", "သောင်း"))],
        footnotes=[
            "순서는 「물건 + 숫자 + 세는 말」 — ကြက်ဥ တစ် လုံး (계란 한 개).",
            "လုံး = 둥근 것·물건, ခွက် = 잔, ယောက် = 사람, ခု = 물건 일반, ကောင် = 동물.",
            "돈은 ကျပ် (짯). 만 = သောင်း 이 따로 있어서 한국어처럼 「만」 단위로 셀 수 있어요.",
        ],
        ref_title="숫자·세는 말 한눈에",
        ref=[
            ("~ လုံး  ~개 (둥근 것)", "계란·과일·병처럼 둥글거나 덩어리진 것.", r"\sလုံး"),
            ("~ ခွက်  ~잔", "차·커피·물.", r"\s(တစ်|နှစ်|သုံး|လေး|ငါး)\sခွက်"),
            ("~ ယောက်  ~명", "사람.", r"\sယောက်"),
            ("~ ခု  ~개", "물건 일반 — 모르면 ခု.", r"\sခု(\s|[။၊]|$)"),
            ("ရာ · ထောင် · သောင်း  백 · 천 · 만", "숫자 뒤에 자리 말을 붙여요 — နှစ် ထောင် (2천), ငါး သောင်း (5만).", r"\s(ထောင်|သောင်း)"),
        ],
    ),
    dict(
        id="L7", title="하고 싶다·할 줄 안다·해야 한다",
        lesson_title="동사 뒤 도우미 (ချင်·တတ်·နိုင်·ရ)",
        note="동사 뒤에 짧은 말을 붙이면 「~하고 싶다·~할 줄 안다·~해야 한다」가 돼요.",
        memorize=[("r1_travel_b4", 1, 8), ("r2_culture_b7", 1, 6)],
        legend=[(1, "ချင်", "~하고 싶다"), (2, "တတ်", "~할 줄 안다"), (3, "နိုင်", "~할 수 있다"), (4, "ရ", "~해야 한다 · ~해도 된다")],
        rules=[(1, r"(?<=.)(?P<m>ချင်)"), (2, r"(?P<m>တတ်)"), (3, r"(?<=.)(?P<m>နိုင်)"),
               (4, r"(?:(?<=[ါ-ှ်း့])|^|(?<=^မ))(?P<m>ရ)(?=ပါ|မ(?!်)|တယ်|$)")],
        footnotes=[
            "도우미 말은 동사 바로 뒤, 끝말(တယ်·မယ်) 앞 — သွား + ချင် + တယ် = 가고 싶어.",
            "ရ 는 두 가지 — 동사 뒤면 「~해야 해」(ပေးရပါမယ်), 혼자면 「돼 / 괜찮아」(ရပါတယ်).",
            "တတ် 는 배워서 할 줄 아는 것, နိုင် 는 힘·상황이 돼서 할 수 있는 것.",
        ],
        ref_title="동사 뒤 도우미 한눈에",
        ref=[
            ("~ချင်  ~하고 싶다", "바람. 묻는 말 ~ချင်လား (~하고 싶어?).", r"ချင်တယ်။"),
            ("~တတ်  ~할 줄 안다", "배워서 익힌 솜씨. 「자주 ~하다(버릇)」라는 뜻도 있어요.", r"တတ်"),
            ("~နိုင်  ~할 수 있다", "힘·상황. မ~နိုင်ဘူး = 못 ~해.", r"\Sနိုင်(?!ငံ)"),
            ("~ရ  ~해야 한다", "의무. ~ရမယ် (~해야 해), ~ရမလဲ (어떻게 ~해야 해?).", r"\Sရမ(ယ်|လဲ)"),
            ("ရ(ပါ)တယ်  돼요 · 괜찮아요", "허락·괜찮음. မရ(ပါ)ဘူး = 안 돼(요).", r"^ရ(ပါ)?တယ်"),
        ],
    ),
    dict(
        id="L8", title="해 보다·해 주다·하자",
        lesson_title="해 보다·해 주다·하자 (ကြည့်·ပေး·လိုက်·ရအောင်)",
        note="동사 뒤에 붙어 「해 보다·해 주다·해 버리다」를 만드는 말과, 「~하자」를 익혀요.",
        memorize=[("r2_life_b2", 1, 10)],
        legend=[(1, "ကြည့်", "~해 보다"), (2, "ပေး", "~해 주다"), (3, "လိုက်", "~해 버리다 · 확 ~하다"), (4, "ရအောင်", "~하자")],
        rules=[(1, r"(?<=.)(?P<m>ကြည့်)"), (2, r"(?<=.)(?P<m>ပေး)"), (3, r"(?<=.)(?P<m>လိုက်)"), (4, r"(?<=.)(?P<m>ရအောင်)")],
        footnotes=[
            "ကြည့် 는 혼자 쓰면 「보다」 — 동사 뒤에 붙으면 「~해 보다」 (ဆက်ကြည့်မယ် = 전화해 볼게).",
            "ပေး 는 혼자 쓰면 「주다」 — 동사 뒤에 붙으면 「~해 주다」.",
            "「~하자」는 ~ရအောင် 또는 ~ကြစို့. 여럿이 함께면 동사 뒤에 ကြ 를 넣어요 (စားကြရအောင် = 같이 먹자).",
        ],
        ref_title="해 보다·해 주다·하자 한눈에",
        ref=[
            ("~ကြည့်  ~해 보다", "시험 삼아 해 볼 때.", r"[^\sမ]ကြည့်(မယ်|ပါ|ဦး|။)"),
            ("~ပေး  ~해 주다", "남을 위해. 부탁 ~ပေးပါ = ~해 주세요.", r"\Sပေး(ပါ|မယ်)"),
            ("~လိုက်  ~해 버리다", "확 해 버리거나 짧게 할 때.", r"\Sလိုက်(ပါ|မယ်|ရင်|။)"),
            ("~ရအောင် · ~ကြစို့  ~하자", "권유.", r"(ရအောင်|စို့)။"),
            ("~ပါဦး  좀 ~해 주세요", "부드러운 부탁. 끝에 ဦး 를 붙여요.", r"ပါဦး။"),
        ],
    ),
    dict(
        id="L9", title="때의 흐름 익히기",
        lesson_title="때의 흐름 (ပြီ·နေ·တော့)",
        note="일이 「막 바뀜·하는 중·이제·아직」 어디쯤인지 동사 뒤 말이 알려 줘요.",
        memorize=[("r1_friends_b5", 1, 8)],
        legend=[(1, "ပြီ", "~했다 · 이제 ~다 (바뀜)"), (2, "နေ", "~하고 있다 (하는 중)"), (3, "တော့", "이제 · 곧")],
        rules=[(1, END("ပြီ")), (2, r"(?<=.)(?P<m>နေ)(?=တယ်|တာ|ပြီ|လို့|မှ|$)"), (2, r"^(?P<m>နေ)(?=တယ်$)"),
               (3, r"(?<=.)(?P<m>တော့)")],
        footnotes=[
            "~ပြီ = 상태가 바뀜 — မိုး သည်း လာပြီ (비가 세졌다 → 지금 세다).",
            "~နေ = 하는 중·그 상태로 있음 — ကျပ် နေတယ် (좁아 / 끼어 있어).",
            "မ~တော့ဘူး = 이제 안 ~해, မ~သေးဘူး = 아직 안 ~했어. ~တော့မယ် = 곧 ~할 거야.",
        ],
        ref_title="때의 흐름 한눈에",
        ref=[
            ("~ပြီ  ~했다 · 이제 ~다", "다 됐거나 바뀌었을 때.", r"\Sပြီ။"),
            ("~နေ(တယ်)  ~하고 있다", "진행·지속.", r"\Sနေ(တယ်|တာ)"),
            ("~တော့မယ်  곧 ~할 거야", "일이 코앞일 때.", r"တော့မယ်"),
            ("မ~တော့ဘူး  이제 안 ~해", "그만둔 일.", r"မ\S+တော့ဘူး"),
            ("မ~သေးဘူး  아직 안 ~했어", "아직 일어나지 않은 일.", r"မ\S+သေးဘူး"),
            ("~ခဲ့  ~했었다", "지난 일을 또렷하게 (생략해도 돼요).", r"\Sခဲ့(တယ်|တာ)"),
        ],
    ),
    dict(
        id="L10", title="이유·조건 말하기",
        lesson_title="이유·조건 (လို့·ရင်·ဆို·ကြောင့်)",
        note="「~해서·~하면·그럼」을 붙이면 말이 이어져요. 색 글자를 따라 앞뒤를 이어 보세요.",
        memorize=[("r2_culture_b3", 2, 11)],
        legend=[(1, "လို့", "~해서 · ~니까 (이유)"), (2, "ရင်", "~하면 (조건)"), (3, "ဆို", "~(이)면 · 그럼"), (4, "ကြောင့်", "~때문에")],
        rules=[(1, r"(?<=.)(?P<m>လို့)"), (2, r"(?<=.)(?P<m>ရင်)$"), (3, r"(?P<m>ဆို)(?=$|ရင်)"), (3, r"^ဒါ(?P<m>ဆို)$"),
               (4, r"(?P<m>ကြောင့်)")],
        footnotes=[
            "이유·조건 말은 앞 문장 끝에 붙고, 뒤에 결과가 와요 — ပြောရင် မပြည့်ဘူး (말하면 안 이뤄져).",
            "ဘာလို့ = 왜 — 묻는 말에도 လို့ 가 들어가요.",
            "ဒါဆို = 「그럼」 — 앞사람 말을 받아 이어 갈 때.",
        ],
        ref_title="이유·조건 한눈에",
        ref=[
            ("~လို့  ~해서 · ~니까", "이유.", r"(?<!ဘာ)(?<=\S)လို့(\s|။)"),
            ("~ရင်  ~하면", "조건. ~ချင်ရင် = ~하고 싶으면.", r"\Sရင်\s"),
            ("~ဆို(ရင်)  ~(이)면", "명사 뒤 조건.", r"\sဆို(ရင်)?\s"),
            ("ဒါဆို  그럼", "앞 말을 받아서.", r"^ဒါဆို"),
            ("~ကြောင့်  ~때문에", "원인. ဘာကြောင့်လဲ = 왜?", r"ကြောင့်"),
        ],
    ),
]


def who_of(d, sp):
    name = (d.get("speakers") or {}).get(sp, sp)
    return NAME_KO.get(name, name)


def build():
    eps = load_eps()
    used_lines = set()
    for lv in LEVELS:
        for ep, a, b in lv.get("memorize", []):
            for t in eps[ep]["turns"]:
                if a <= t["num"] <= b:
                    used_lines.add(t["my"])
    levels = []
    for lv in LEVELS:
        sentences = []
        for ep, a, b in lv["memorize"]:
            d = eps[ep]
            turns = [t for t in d["turns"] if a <= t["num"] <= b]
            if len(turns) != b - a + 1:
                sys.exit(f"{lv['id']}: {ep} 턴 {a}~{b} 가 모자람")
            for t in turns:
                my, _ = mark_line(t["my"], lv["rules"])
                assert plain(my) == t["my"], (lv["id"], ep, t["num"])
                sentences.append({"who": who_of(d, t["speaker"]), "my": my, "rd": t["rd"], "ko": t["ko"],
                                  "src": {"ep": ep, "num": t["num"]}})
        scenes = [{"ep": ep, "title": eps[ep]["title"], "emoji": eps[ep].get("emoji", ""), "from": a, "to": b}
                  for ep, a, b in lv["memorize"]]
        talk = {"id": f"{lv['id']}-talk", "title": lv["lesson_title"], "kind": "memorize", "note": lv["note"], "scenes": scenes,
                "legend": [{"n": n, "my": m, "ko": k} for n, m, k in lv["legend"]],
                "sentences": sentences, "footnotes": lv["footnotes"]}
        if lv.get("link"):
            talk["link"] = lv["link"]
        lessons = [talk]
        if lv.get("ref_open"):
            title, target = lv["ref_open"]
            lessons.append({"id": f"{lv['id']}-ref", "kind": "ref", "open": target, "title": title})
        elif lv.get("ref"):
            points = []
            for head, tip, rx in lv["ref"]:
                pool = []
                for d in eps.values():
                    for t in d["turns"]:
                        s = t["my"]
                        if "…" in s or s in used_lines or not re.search(rx, s):
                            continue
                        pool.append((len(s.split()), d["region"], d["id"], t))
                pool.sort(key=lambda x: (x[0] > 6, x[1], x[0]))
                ex, seen_ep = [], set()
                for _, _, ep, t in pool:
                    if ep in seen_ep:
                        continue
                    seen_ep.add(ep)
                    ex.append({"my": t["my"], "rd": t["rd"], "ko": t["ko"], "src": {"ep": ep, "num": t["num"]}})
                    if len(ex) == 2:
                        break
                if not ex:
                    print(f"  ! {lv['id']} 참고 「{head}」 예문 없음")
                points.append({"head": head, "tip": tip, "sentences": ex})
            lessons.append({"id": f"{lv['id']}-ref", "kind": "ref", "title": lv["ref_title"], "points": points})
        levels.append({"id": lv["id"], "title": lv["title"], "lessons": lessons})
    return {
        "_meta": "tools/sense_course_my.py 가 만든다 — 문장은 회화 편 파일의 턴 그대로(src = 편 id·턴 번호), 설명만 한국어로 씀. 손으로 고치지 말 것.",
        "title": "언어감각 익히기",
        "subtitle": "정규과정 · 대화 통째로 외우기 → 참고",
        "levels": levels,
    }


def check(doc):
    eps = load_eps()
    bad = 0
    for lv in doc["levels"]:
        for ls in lv["lessons"]:
            items = list(ls.get("sentences", []))
            for p in ls.get("points", []):
                items += p["sentences"]
            for s in items:
                ep, num = s["src"]["ep"], s["src"]["num"]
                t = next((t for t in eps.get(ep, {}).get("turns", []) if t["num"] == num), None)
                if t is None or plain(s["my"]) != t["my"] or s["rd"] != t["rd"] or s["ko"] != t["ko"]:
                    bad += 1
                    print(f"  다름 {lv['id']} {ls['id']} {ep}#{num}")
    return bad


def main():
    if "--check" in sys.argv:
        bad = check(json.load(open(OUT, encoding="utf-8")))
        print("회화 편과 같음" if not bad else f"다른 문장 {bad}개 — python3 tools/sense_course_my.py 로 다시 만들 것")
        sys.exit(1 if bad else 0)
    doc = build()
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
        f.write("\n")
    n = sum(len(ls.get("sentences", [])) for lv in doc["levels"] for ls in lv["lessons"])
    r = sum(len(p["sentences"]) for lv in doc["levels"] for ls in lv["lessons"] for p in ls.get("points", []))
    print(f"{OUT} — 급 {len(doc['levels'])} · 외울 문장 {n} · 참고 예문 {r}")
    assert check(doc) == 0


if __name__ == "__main__":
    main()
