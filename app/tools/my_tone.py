#!/usr/bin/env python3
"""미얀마 글자 → 음절·성조(l 낮은 · h 높은 · c 삐걱 · s 막힌). 성조연습 자료(build_tone_drill.py)용.
앱의 lib/services/my_script.dart 음절 나누기와 같은 규칙. 판정 못 하는 음절(겹자음 ္·독립 모음·기호·모음 부호 없는 맨 자음)은 None —
맨 자음은 삐걱 성조(က 까)일 수도, 약하게 줄여 읽는 음절(စကား 의 စ)일 수도 있어 본보기로 쓰지 않는다."""
ASAT, VIRAMA, DOT, VIS, ANU = '်', '္', '့', 'း', 'ံ'
STOPS = set('ကစတပ')


def is_cons(c): return 'က' <= c <= 'အ' or c == 'ဿ'


def syllables(text):
    r = [c for c in text if 'က' <= c <= '႟' and c not in '၊။']
    out, cur = [], ''
    for i, c in enumerate(r):
        start = False
        if is_cons(c):
            j = i + 1
            while j < len(r) and r[j] == DOT: j += 1
            closes = j < len(r) and r[j] in (ASAT, VIRAMA)
            start = not closes and not (i > 0 and r[i - 1] == VIRAMA)
        elif 'ဣ' <= c <= 'ဪ' or '၀' <= c <= '၉' or '၌' <= c <= '၏':
            start = True
        if start and cur:
            out.append(cur); cur = ''
        cur += c
    if cur: out.append(cur)
    return out


def tone(s):
    if VIRAMA in s or not is_cons(s[0]) or s[0] == 'ဿ': return None
    if any('ဣ' <= c <= 'ဪ' or '၀' <= c <= '၉' or '၌' <= c <= '၏' for c in s): return None
    body = s[1:]
    i = body.find(ASAT)
    final = body[i - 1] if i > 0 else ''
    if final == DOT and i > 1: final = body[i - 2]
    if final in STOPS: return 's'
    if DOT in s: return 'c'
    if VIS in s: return 'h'
    if final or ANU in s: return 'l'          # 비음 받침·ယ်·ည်·ော်(ာ 뒤 ်)
    v = {c for c in body if 'ါ' <= c <= 'ဲ'}
    if not v: return None                      # 맨 자음
    if v <= {'ိ'} or v <= {'ု'}: return 'c'      # ိ · ု
    if 'ဲ' in v: return 'h'               # ဲ
    if 'ေ' in v and v & {'ါ', 'ာ'}: return 'h'   # ော · ေါ
    return 'l'                                 # ာ ါ ီ ူ ေ ို


def tones(word):
    return [tone(s) for s in syllables(word)]
