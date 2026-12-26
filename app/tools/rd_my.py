#!/usr/bin/env python3
"""미얀마어(유니코드) → 한글 독음(rd) 결정론 변환기 — 회화 편 파일의 `rd` 는 이 도구가 만든다(2026-11-07).
손으로 쓴 150편 독음이 작가마다 달라(စ ㅅ/ㅉ, ကိုကို 꼬꼬/코코 …) 규칙 하나로 통일. 표기표 = docs/DIALOGUE_RULES_MY.md 「한글 독음 표기표」.

  python3 tools/rd_my.py "မင်္ဂလာပါ။ လက်ဖက်ရည် တစ်ခွက် ပေးပါ။"   → 밍글라바. 라펫예 떠퀫 뻬바.
  from rd_my import read; read(text) -> str

규칙 요약(상세는 docs/DIALOGUE_RULES_MY.md)
- 음절 나누기 = lib/services/my_script.dart `MyScript.syllables` 와 같다(자음은 뒤에 ် 또는 ္ 가 오지 않으면 새 음절, ္ 뒤 자음은 붙음).
- 초성: 무기음 က 까·စ 싸·တ 따·ပ 빠, ကျ/ကြ 짜 · 유기음 ခ 카·ဆ 사·ထ 타·ဖ 파, ချ/ခြ 차 · 유성 ဂ 가·ဇ 자·ဒ 다·ဗ 바, ဂျ 자 · သ 따 · ဟ 하 · ရ/ယ 야 ·
  လ 라 · ဝ 와 · င 응아 · ည 냐 · နှ/မှ/လှ 흐나·흐마·흘라 · ရှ 샤 · ျ ြ 는 ㅑ 계열(ပျ 뺘), ွ 는 ㅘ 계열(ကွ 꽈).
- 운(모음+받침): -က် 엣 · -စ် 잇 · -တ်/-ပ် 앗 · -ိတ်/-ိပ် 에잇 · -ုတ်/-ုပ်/-ုက် 옷 · -ိုက် 아익 · -ောက် 아욱 · -ွက် 웻 (폐쇄음 받침 = ㅅ) ·
  -င် 인 · -န်/-မ်/-ံ 안 · -ိန်/-ိမ် 에인 · -ိုင် 아인 · -ောင် 아웅 · -ုန်/-ုမ် 온 · -ုံ 옹 · -ွန် 운 · -ည် 이(လည်း 래·နည်း 내·ရည် 예) · -ယ် 에(ဘယ် 배) ·
  ာ 아 · ိ 이 · ု 우 · ေ 에 · ဲ 애 · ော/ော် 어 · ို 오. 성조(့ း)·장단 무표기.
- 유성음화: 어절 첫 음절은 유성음화하지 않는다(단, 어절 전체가 조사면 아래). 어절 안 둘째 음절부터 무기음(က စ တ ပ သ)은 앞 음절이 열린·비음
  음절이면 ㄱ·ㅈ·ㄷ·ㅂ·ㄷ(ထမင်းစား 타민자·ဘယ်သူ 배두). 조사·종결 표지(PARTICLES)는 앞 음절 종류와 상관없이 늘 유성음(ပါ 바·တယ် 데·ကို 고·တာ 다·
  ပဲ 배·ပြီ 비·တော့ 더·ကြ 자·ခဲ့ 개·နော် 노) — 어절 전체가 조사(ပဲ·က·ပါ…)여도 같은 문장 안 앞 어절이 있으면 유성음.
- 약화 음절(ə): 수사 တစ်·နှစ် 가 같은 어절의 다른 음절 앞에 오면 받침을 떼고 떠·흐너(တစ်ခု 떠쿠·နှစ်ခွက် 흐너퀫·တစ်ပုဒ် 떠봇); တစ် 는 띄어 쓴 다음 어절 앞에서도 떠(တစ် ယောက် 떠야욱). 모음 기호·받침 없는
  맨 자음 음절은 「아」 그대로 쓰고 뒤 무기음을 유성음화시키되(ကတိ 거디·စကား 저가), 접두 မ(부정)·အ(명사화) 뒤는 유성음화하지 않는다(မကျန် 마짠·အကုန် 아꽁).
- ㄹ 이어쓰기: 어절 안에서 받침 없는 단모음 음절 뒤에 ㄹ 초성이 오면 앞 음절에 ㄹ 받침을 더한다(မလာ 말라·ဘယ်လို 밸로·ဒါလား 달라·ဦးလေး 울레).
- 예외 사전(EXCEPTIONS): 인물 이름·외래어·지명·관용 표기(အဲလက်စ် 알렉스·ကိုကို 코코·စုစု 수수·ကိုရီးယား 코리야·ရန်ကုန် 양곤·…)는 어절 앞부분이
  일치하면 그 독음을 쓰고 남은 조사만 규칙으로 잇는다.
- `{name}` 같은 자리표시는 그대로, ။ → '.', ၊ → ',', 그 밖 문장부호(… ? ! , .)는 그대로. 숫자 ၀-၉ 는 미얀마어 수사(네 자리까지 자리값)."""
import re
import sys

# ── 문자 분류(my_script.dart 와 동일) ──
ASAT, VIRAMA, DOT, VISARGA, ANUSVARA = "်", "္", "့", "း", "ံ"


def is_cons(c): return "က" <= c <= "အ" or c == "ဿ"
def is_indep(c): return "ဣ" <= c <= "ဪ"
def is_digit(c): return "၀" <= c <= "၉"
def is_symbol(c): return "၌" <= c <= "၏"
def is_medial(c): return "ျ" <= c <= "ှ"
def is_tone(c): return c in (DOT, VISARGA)
def is_my(c): return "က" <= c <= "႟"
def is_punct(c): return c in "၊။"


def _closes(r, i):
    j = i + 1
    while j < len(r) and r[j] == DOT:
        j += 1
    return j < len(r) and r[j] in (ASAT, VIRAMA)


def syllables(word: str):
    """미얀마 글자만 남겨 음절로 나눈다(문장부호 제외). `MyScript.syllables` 와 같은 규칙."""
    r = [c for c in word if is_my(c) and not is_punct(c)]
    out, cur = [], []
    for i, c in enumerate(r):
        prev = r[i - 1] if i else ""
        start = False
        if is_cons(c):
            start = prev != VIRAMA and not _closes(r, i)
        elif is_indep(c) or is_symbol(c):
            start = True
        elif is_digit(c):
            start = not is_digit(prev)
        if start and cur:
            out.append("".join(cur))
            cur = []
        cur.append(c)
    if cur:
        out.append("".join(cur))
    return out


# ── 한글 조립 ──
CHO = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
JUNG = "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ"
JONG = " ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ"


def compose(cho, jung, jong=" "):
    return chr(0xAC00 + (CHO.index(cho) * 21 + JUNG.index(jung)) * 28 + JONG.index(jong))


def decompose(ch):
    o = ord(ch) - 0xAC00
    return CHO[o // 588], JUNG[(o % 588) // 28], JONG[o % 28]


Y_GLIDE = {"ㅏ": "ㅑ", "ㅐ": "ㅖ", "ㅓ": "ㅕ", "ㅔ": "ㅖ", "ㅗ": "ㅛ", "ㅜ": "ㅠ"}
W_GLIDE = {"ㅏ": "ㅘ", "ㅐ": "ㅙ", "ㅔ": "ㅞ", "ㅣ": "ㅟ", "ㅓ": "ㅝ"}

# ── 초성표: 자음 → (초성, 유성음화 초성|None). ŋ=응아, ɲ=냐, y=야, w=와 ──
ONSET = {
    "က": ("ㄲ", "ㄱ"), "ခ": ("ㅋ", None), "ဂ": ("ㄱ", None), "ဃ": ("ㄱ", None), "င": ("ŋ", None),
    "စ": ("ㅆ", "ㅈ"), "ဆ": ("ㅅ", None), "ဇ": ("ㅈ", None), "ဈ": ("ㅈ", None), "ဉ": ("ɲ", None), "ည": ("ɲ", None),
    "ဋ": ("ㄸ", "ㄷ"), "ဌ": ("ㅌ", None), "ဍ": ("ㄷ", None), "ဎ": ("ㄷ", None), "ဏ": ("ㄴ", None),
    "တ": ("ㄸ", "ㄷ"), "ထ": ("ㅌ", None), "ဒ": ("ㄷ", None), "ဓ": ("ㄷ", None), "န": ("ㄴ", None),
    "ပ": ("ㅃ", "ㅂ"), "ဖ": ("ㅍ", None), "ဗ": ("ㅂ", None), "ဘ": ("ㅂ", None), "မ": ("ㅁ", None),
    "ယ": ("y", None), "ရ": ("y", None), "လ": ("ㄹ", None), "ဝ": ("w", None), "သ": ("ㄸ", "ㄷ"), "ဿ": ("ㄸ", None),
    "ဟ": ("ㅎ", None), "ဠ": ("ㄹ", None), "အ": ("ㅇ", None),
}
# ျ/ြ 가 붙으면 파찰음으로 흡수되는 초성 — 그 밖(ပ ဖ ဗ မ လ)은 ㅑ 계열 모음
PALATAL = {"ㄲ": ("ㅉ", "ㅈ"), "ㅋ": ("ㅊ", None), "ㄱ": ("ㅈ", None), "ㅆ": ("ㅆ", "ㅈ"), "ㅅ": ("ㅅ", None), "ㅈ": ("ㅈ", None)}

# ── 운(모음·받침)표: 성조 기호를 뺀 나머지 그대로. 값 = ㅇ 초성 한글(첫 글자에 초성·반모음을 끼운다) ──
RHYME = {
    "": "아", "ာ": "아", "ါ": "아", "ိ": "이", "ီ": "이", "ု": "우", "ူ": "우", "ေ": "에", "ဲ": "애",
    "ော": "어", "ေါ": "어", "ော်": "어", "ေါ်": "어", "ို": "오", "ိုယ်": "오", "ိုလ်": "오", "ိုဝ်": "오",
    # 폐쇄음 받침(성문 폐쇄) → ㅅ
    "က်": "엣", "ာက်": "앗", "ိက်": "엣", "ုက်": "옷", "ိုက်": "아익", "ောက်": "아욱", "ေါက်": "아욱", "ွက်": "웻", "ေက်": "엣",
    "စ်": "잇", "ိစ်": "잇", "ွစ်": "윗", "ဲစ်": "엣", "ာစ်": "앗",
    "တ်": "앗", "ာတ်": "앗", "ါတ်": "앗", "ိတ်": "에잇", "ုတ်": "옷", "ွတ်": "웃", "ေတ်": "엣", "ဒ်": "앗", "ိဒ်": "에잇",
    "ပ်": "앗", "ာပ်": "앗", "ါပ်": "앗", "ိပ်": "에잇", "ုပ်": "옷", "ွပ်": "웃", "ုဒ်": "옷", "တ်စ်": "앗스", "က်စ်": "엣스",
    # 비음 받침 → ㄴ (-ောင် 아웅·-ုံ 옹 은 ㅇ)
    "င်": "인", "ိုင်": "아인", "ောင်": "아웅", "ေါင်": "아웅", "ွင်": "윈",
    "န်": "안", "ာန်": "안", "ါန်": "안", "ိန်": "에인", "ုန်": "온", "ွန်": "운", "ေန်": "엔", "ဲန်": "앤",
    "မ်": "안", "ာမ်": "안", "ိမ်": "에인", "ုမ်": "온", "ွမ်": "운",
    "ဏ်": "안", "ုဏ်": "온", "ိဏ်": "에인",
    "ံ": "안", "ုံ": "옹", "ိံ": "에인", "ွံ": "운",
    "ည်": "이", "ဉ်": "인", "ာဉ်": "인", "ဥ်": "인",
    "ယ်": "에", "ွယ်": "웨",
    # ွ 계열
    "ွ": "와", "ွာ": "와", "ွါ": "와", "ွေ": "웨", "ွဲ": "웨", "ွိ": "위", "ွီ": "위", "ွော": "워", "ွော်": "워", "ွို": "오",
}
# 음절(성조 제외) 단위 운 예외 — ည် 는 낱말마다 소리가 달라서
RHYME_BY_SYL = {"လည်": "애", "နည်": "애", "ရည်": "에", "ဆည်": "애", "သည်": "이", "ဘယ်": "애", "ဘည်": "애", "တည်": "애", "ထည်": "애", "မည်": "이"}
INDEP = {"ဣ": "이", "ဤ": "이", "ဥ": "우", "ဦ": "우", "ဧ": "에", "ဩ": "어", "ဪ": "어", "ဢ": "이",
         "၌": "흐나익", "၍": "유에", "၎": "라가웅", "၏": "이"}
DIGITS = {"၀": "똔냐", "၁": "띳", "၂": "흐닛", "၃": "똥", "၄": "레", "၅": "응아", "၆": "차욱", "၇": "쿤닛", "၈": "싯", "၉": "꼬"}
DIGIT_RED = {"၁": "떠", "၂": "흐너", "၃": "똥", "၄": "레", "၅": "응아", "၆": "차욱", "၇": "쿤나", "၈": "싯", "၉": "꼬"}
REDUCED_NUM = {"တစ်": "떠", "နှစ်": "흐너"}  # 다른 음절 앞의 수사 1·2

# 조사·종결·보조 표지 — 조사 자리(어절 둘째 음절부터, 또는 어절 전체가 조사이고 앞 어절이 있을 때)에서는 늘 유성음.
# check_dialogues.py `_PEEL` 의 조사·종결 부분(동사성 보조 ပေး·သွား·ထား·နေ·ကြည့်·ချင်·နိုင်·ဆို 는 제외 — 유성음화하지 않음).
PARTICLES = ["ပါတယ်", "မလား", "မလဲ", "သလား", "ရမလား", "ရမယ်", "ဆိုရင်", "တယ်", "မယ်", "မယ့်", "ပါ", "ဘူး", "လား", "လဲ", "တာ", "ပြီ", "ပြီး", "တဲ့",
             "ရင်", "လို့", "မှာ", "ကို", "က", "နဲ့", "တော့", "ပဲ", "လေ", "နော်", "ဖို့", "တွေ", "ရဲ့", "မှ", "လည်း", "ပေါ့", "ရော", "ဗျ", "ရှင်",
             "ကြ", "စရာ", "သေး", "ခဲ့", "တော်", "ကော", "ပေါ်", "ကွာ", "ကွ", "ရ", "ပ", "ပါ့", "ဦး", "ဗျာ", "ကွယ်"]
PARTICLES = sorted(set(PARTICLES), key=len, reverse=True)
# 조사 자리에서 규칙과 다른 관용 독음
PARTICLE_FIXED = {"ခဲ့": "개", "စရာ": "저야", "နော်": "노", "ဦး": "옹"}

# 예외 사전(어절 앞부분 일치, 뒤는 조사만 허용). 이름·외래어·지명·관용 표기.
EXCEPTIONS = {
    "ယောက်ျား": "야욱짜", "ယောကျ်ား": "야욱짜",
    "အဲလက်စ်": "알렉스", "ကိုကို": "코코", "စုစု": "수수", "မေ": "메", "ဇော်": "조",
    "ကျွန်တော်": "쩌노", "ကျွန်တော့်": "쩌노", "ကျွန်မ": "쩌마", "ခင်ဗျာ": "킨뱌", "ခင်ဗျ": "킨뱌",
    "ကိုရီးယား": "코리야", "ကိုရီးယန်း": "코리얀", "ဆိုးလ်": "서울", "မြန်မာ": "먄마", "ဗမာ": "바마",
    "ရွှေတိဂုံ": "쉐다곤", "သနပ်ခါး": "타나카", "လုံချည်": "론지", "မုန့်ဟင်းခါး": "모힝가", "ပလာတာ": "팔라타", "နံပြား": "난",
    "လက်ဖက်ရည်": "라펫예", "ပုဂံ": "바간", "မန္တလေး": "만달레이", "ရန်ကုန်": "양곤", "သင်္ကြန်": "띤잔", "မင်္ဂလာပါ": "밍글라바", "မင်္ဂလာ": "밍글라",
    "ကလေး": "칼레", "စကား": "저가", "နာမည်": "나메", "ဘုရား": "퍼야", "ဘုန်းကြီး": "폰지", "ဖိနပ်": "퍼낫", "တကယ်": "떠개", "သီချင်း": "떠친",
    "ကိစ္စ": "께잇사", "တက္ကစီ": "땟까시", "ကုမ္ပဏီ": "꼰바니", "ကီလို": "킬로", "အန်တီ": "안띠", "ပတ်စ်ပို့": "빳스뽀", "ဦး": "우",
    "ဒေါ်": "더", "ဟုတ်ကဲ့": "홋깨", "ဆောရီး": "서리", "ဟိုတယ်": "호테", "ဟယ်လို": "핼로", "ဖုန်း": "폰", "ဒေါ်လာ": "달라", "ကစား": "가자", "ကတိ": "거디", "ကတည်း": "거대", "တံခါး": "더가", "ဘတ်စ်ကား": "밧스까",
}
EXC_KEYS = sorted(EXCEPTIONS, key=len, reverse=True)
PLACEHOLDER = re.compile(r"\{[a-z_]+\}")
PUNCT_MAP = {"။": ".", "၊": ","}


class Syl:
    """음절 분석 결과. kind = open | nasal | stop | reduced(약화, 뒤를 유성음화시키지 않음) | bare(맨 자음, 뒤를 유성음화시킴)."""
    __slots__ = ("src", "cho", "voiced", "glide", "rhyme", "kind", "fixed", "pre")

    def __init__(self, src):
        self.src, self.fixed, self.pre = src, None, ""
        self.cho, self.voiced, self.glide, self.rhyme, self.kind = "ㅇ", None, "", "아", "open"

    def hangul(self, voice=False) -> str:
        if self.fixed is not None:
            return self.fixed
        cho = self.voiced if (voice and self.voiced) else self.cho
        c0, v0, j0 = decompose(self.rhyme[0])
        tail, pre = self.rhyme[1:], self.pre
        if cho == "ŋ":
            pre, cho = pre + "응", "ㅇ"
        elif cho == "ɲ":
            cho, v0 = "ㄴ", Y_GLIDE.get(v0, v0)
        elif cho == "y":
            cho, v0 = "ㅇ", Y_GLIDE.get(v0, v0)
            if "w" in self.glide:  # ရွာ 유와
                pre += "유"
        elif cho == "w":
            cho, v0 = "ㅇ", W_GLIDE.get(v0, v0)
        if "y" in self.glide:
            v0 = Y_GLIDE.get(v0, v0)
        return pre + compose(cho, v0, j0) + tail


def _parse(s: str) -> Syl:
    """음절 → Syl. 겹자음(္)은 위 글자를 앞 음절 받침, 아래 글자를 새 음절 초성으로 읽어 한 덩어리로 돌려준다."""
    syl = Syl(s)
    if s[0] in INDEP:
        syl.fixed = INDEP[s[0]]
        return syl
    if is_digit(s[0]):
        syl.fixed = _number(s)
        return syl
    if VIRAMA in s:
        k = s.index(VIRAMA)
        upper, lower = s[:k].rstrip(ASAT), s[k + 1:]
        up = _parse(upper + ASAT)
        lo = _parse(lower) if lower else None
        syl.fixed = up.hangul() + (lo.hangul(voice=up.kind in ("open", "nasal")) if lo else "")
        syl.kind = lo.kind if lo else up.kind
        return syl
    i = 0
    cho, voiced = "ㅇ", None
    if is_cons(s[0]):
        cho, voiced = ONSET.get(s[0], ("ㅇ", None))
        i = 1
    glide = ""
    while i < len(s) and is_medial(s[i]):
        m = s[i]
        if m in "ျြ":
            if cho in PALATAL:
                cho, voiced = PALATAL[cho]
            elif cho not in ("y", "ŋ", "ɲ"):
                glide += "y"
        elif m == "ွ":
            glide += "w"
        elif m == "ှ":
            if cho == "y":                      # ရှ/ယှ = sh → 샤
                cho, glide = "ㅅ", glide + "y"
            elif cho in ("ㄴ", "ㅁ", "ɲ"):        # နှ မှ → 흐나·흐마 (ငှ 는 응 그대로)
                syl.pre = "흐"
            elif cho == "ㄹ":                    # လှ → 흘라
                syl.pre = "흘"
            elif cho == "w":                    # ဝှ → 화
                cho, glide = "ㅎ", glide + "w"
        i += 1
    if cho == "ㄹ" and "y" in glide and syl.pre == "흘":  # လျှ = sh → 샤
        cho, syl.pre = "ㅅ", ""
    rest = "".join(c for c in s[i:] if not is_tone(c))
    base = s[0] + rest if is_cons(s[0]) else rest
    if base in RHYME_BY_SYL:
        hangul = RHYME_BY_SYL[base]
    else:
        hangul = RHYME.get(("ွ" if "w" in glide else "") + rest)
        if hangul is None:
            hangul = RHYME.get(rest, "아")
            if "w" in glide:
                c0, v0, j0 = decompose(hangul[0])
                if v0 in W_GLIDE:
                    hangul = compose("ㅇ", W_GLIDE[v0], j0) + hangul[1:]
    final = rest[-2] if rest.endswith(ASAT) and len(rest) >= 2 else ""
    if rest.endswith(ANUSVARA) or (final and final in "ငဉနမဏဥ"):
        syl.kind = "nasal"
    elif final and final in "ကစတပဒ":
        syl.kind = "stop"
    elif rest == "" and not glide and cho not in ("y", "w"):
        syl.kind = "bare"
    else:
        syl.kind = "open"
    syl.cho, syl.voiced, syl.glide, syl.rhyme = cho, voiced, glide, hangul
    return syl


def _number(d: str) -> str:
    """미얀마 숫자(연속) → 수사. 네 자리까지 자리값 읽기, 그 밖은 자릿수대로."""
    n = [ord(c) - 0x1040 for c in d]
    if len(n) == 1:
        return DIGITS[d]
    if len(n) > 4:
        return "".join(DIGITS[c] for c in d)
    units = ["", "세", "야", "타웅"]
    out = []
    for pos, v in enumerate(reversed(n)):
        if v == 0:
            continue
        ch = chr(0x1040 + v)
        out.append((DIGIT_RED[ch] if pos > 0 else DIGITS[ch]) + units[pos])
    return "".join(reversed(out))


def _peel(word: str):
    """어절 끝에서 조사를 떼어 (어간, [조사…]). 어간이 비면 어절 전체가 조사."""
    parts, w = [], word
    while w:
        for p in PARTICLES:
            if w.endswith(p):
                parts.insert(0, p)
                w = w[: -len(p)]
                break
        else:
            break
    return w, parts


def _read_word(word: str, has_prev: bool, reduce_last: bool = False):
    """어절 → (한글, 마지막 음절 종류). has_prev = 같은 문장 안 앞 어절이 있다. reduce_last = 바로 뒤 어절 때문에 တစ်/နှစ် 를 약화."""
    out = []
    prev_kind = "boundary"
    head = None
    for k in EXC_KEYS:
        if word.startswith(k) and (len(word) == len(k) or is_cons(word[len(k)]) or is_tone(word[len(k)])):
            head = k
            out.append(EXCEPTIONS[k])
            prev_kind = _parse(syllables(k)[-1]).kind
            word = word[len(k):].lstrip(DOT + VISARGA)
            break
    if not word:
        return "".join(out), prev_kind
    stem, parts = _peel(word)
    all_particle = head is None and stem == ""
    syls = [_parse(s) for s in syllables(word)]
    n_stem = len(syllables(stem))
    particle_at = {}  # 조사 시작 음절 번호 → (조사, 음절 수)
    pos = n_stem
    for p in parts:
        ln = len(syllables(p))
        particle_at[pos] = (p, ln)
        pos += ln
    in_particle = [False] * len(syls)
    for a, (_, ln) in particle_at.items():
        for j in range(a, min(a + ln, len(syls))):
            in_particle[j] = True
    for i, s in enumerate(syls):  # 약화 수사 တစ်/နှစ်
        key = s.src.rstrip(DOT + VISARGA)
        if s.fixed is None and key in REDUCED_NUM and ((i + 1 < n_stem) or (reduce_last and i == len(syls) - 1 and key == "တစ်")):
            s.fixed, s.kind = REDUCED_NUM[key], "bare"  # 약화 수사 뒤 무기음은 유성음화(တစ်ပုဒ် 떠봇·တစ်ကောင် 떠가웅)
    neg = head is None and len(syls) > 1 and syls[0].src in ("မ", "အ")  # 접두 မ(부정)·အ(명사화) 는 뒤를 유성음화시키지 않음
    i = 0
    while i < len(syls):
        s = syls[i]
        if i in particle_at and particle_at[i][0] in PARTICLE_FIXED and (i > 0 or head or has_prev):
            p, ln = particle_at[i]
            h = PARTICLE_FIXED[p]
            s_last = syls[min(i + ln, len(syls)) - 1]
            i += ln
        else:
            voice = False
            if s.voiced:
                if in_particle[i]:
                    voice = i > 0 or head is not None or (all_particle and has_prev)
                elif i > 0 or head is not None:
                    voice = prev_kind in ("open", "nasal") or (prev_kind == "bare" and not (neg and i == 1))
            h = s.hangul(voice)
            s_last = s
            i += 1
        if out and h and "가" <= h[0] <= "힣" and decompose(h[0])[0] == "ㄹ" and "가" <= out[-1][-1] <= "힣":  # ㄹ 이어쓰기
            c, v, j = decompose(out[-1][-1])
            if j == " " and v in "ㅏㅓㅗㅜㅣㅐㅔㅡ":
                out[-1] = out[-1][:-1] + compose(c, v, "ㄹ")
        out.append(h)
        prev_kind = s_last.kind
    return "".join(out), prev_kind


def read(text: str) -> str:
    """미얀마어 턴 → 한글 독음. 자리표시·문장부호 유지."""
    units = []  # (종류, 값): w 어절 · p 문장부호 · s 공백 · v 자리표시 · o 그 밖
    for tok in re.findall(r"\{[a-z_]+\}|[က-႟]+|\s+|.", text):
        if is_my(tok[0]):
            buf = ""
            for c in tok:
                if is_punct(c):
                    if buf:
                        units.append(("w", buf))
                        buf = ""
                    units.append(("p", PUNCT_MAP[c]))
                else:
                    buf += c
            if buf:
                units.append(("w", buf))
        elif tok.isspace():
            units.append(("s", " "))
        elif PLACEHOLDER.fullmatch(tok):
            units.append(("v", tok))
        else:
            units.append(("o" if tok in "-~'\"()·" else "p", tok))
    out, has_prev = [], False
    for idx, (kind, val) in enumerate(units):
        if kind == "w":
            nxt = next(((k, v) for k, v in units[idx + 1:] if k != "s"), None)
            reduce_last = nxt is not None and nxt[0] == "w" and val.rstrip(DOT + VISARGA) == "တစ်"
            h, _ = _read_word(val, has_prev, reduce_last)
            out.append(h)
            has_prev = True
        elif kind == "v":
            out.append(val)
            has_prev = True
        else:
            out.append(val)
            if kind == "p":
                has_prev = False
    s = "".join(out)
    s = re.sub(r"\s+([,.?!…])", r"\1", s)
    return re.sub(r" {2,}", " ", s).strip()


if __name__ == "__main__":
    for a in sys.argv[1:] or [sys.stdin.read()]:
        print(read(a))
