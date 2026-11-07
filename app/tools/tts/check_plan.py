#!/usr/bin/env python3
"""감정 계획 검사(미얀마어). python3 tools/tts/check_plan.py [편id...]  (없으면 편 파일이 있는 전부 — 계획이 없는 편은 '없음'으로 셈) — 문제 있는 편만 출력하고 끝에 합계.
검사: 화자(B·C)마다 cast 목소리 · 턴마다 segs · 조각을 이어 붙이면 턴의 my 와 같음(공백·…·문장부호·괄호 지문 무시) · 감정 이름 · 자리 채움 · 너무 짧은 조각(여러 조각 중 1음절) · m/f 판은 my·rd·ko·segs 전부."""
import json, sys, os, re
import ttslib as L
V, EP = L.V, L.EP
norm = lambda s: re.sub(r'[\s…။၊!?.,~♪「」\'"]|（[^）]*）|\([^)]*\)|[\U0001F000-\U0001FAFF☀-➿️]', '', s)
ids = sys.argv[1:] or sorted(EP)
bad = miss = 0; segs_n = 0; emo_n = {}
for ep in ids:
    f = f'{L.R}/data/tts/plan/{ep}.json'
    if not os.path.exists(f):
        miss += 1; print('없음', ep); continue
    errs = []
    try:
        P = json.load(open(f, encoding='utf-8'))
    except Exception as e:
        bad += 1; print(ep, 'JSON 오류', e); continue
    d = json.load(open(EP[ep], encoding='utf-8'))
    for k in d['speakers']:
        if k != 'A' and P.get('cast', {}).get(k) not in V['voices']:
            errs.append(f'cast {k}={P.get("cast", {}).get(k)}')
    used = set(); all_emo = set()
    for t in d['turns']:
        T = P.get('turns', {}).get(str(t['num']))
        if not T or not T.get('segs'):
            errs.append(f"턴 {t['num']} 없음"); continue
        for g in ('base', 'm', 'f'):
            X = T if g == 'base' else T.get(g)
            if not X:
                continue
            if g != 'base':
                miss_k = [k for k in ('my', 'rd', 'ko', 'segs') if not X.get(k)]
                if miss_k:
                    errs.append(f"턴 {t['num']} {g} 빠짐 {miss_k}"); continue
            want = t['my'] if g == 'base' else X['my']
            got = ''.join(s[1] for s in X['segs'])
            if norm(got) != norm(want):
                errs.append(f"턴 {t['num']} {g} 본문 다름: {got} / {want}")
            for s in X['segs']:
                if s[0] not in V['emotions']:
                    errs.append(f"턴 {t['num']} 감정 {s[0]}")
                if L.syllables(s[-1]) < 2 and len(X['segs']) > 1 and L.MY.search(s[-1]):
                    errs.append(f"턴 {t['num']} 너무 짧은 조각 {s[-1]!r}")
                used |= set(re.findall(r'\{\w+\}', s[-1])); all_emo.add(s[0])
                if g == 'base':
                    segs_n += 1; emo_n[s[0]] = emo_n.get(s[0], 0) + 1
    for ph in used - set(V['fill']) - set(P.get('fill', {})):
        errs.append('자리 채움 없음 ' + ph)
    if all_emo and all_emo <= {'neutral'}:
        errs.append('전부 neutral')
    if errs:
        bad += 1; print(ep, *errs[:8], sep='\n  ')
print('검사', len(ids), '문제', bad, '없음', miss, '조각', segs_n)
if emo_n:
    print('감정 분포', ' '.join(f'{k}={v}' for k, v in sorted(emo_n.items(), key=lambda x: -x[1])))
