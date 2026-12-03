#!/usr/bin/env python3
"""젬마 변형 고르기(Claude 검토 결과 적기) → <git>/data/review/newdlg/final/<id>.md
고른 것은 picks/<id>.txt 에 줄마다: `<줄 번호> <a|b|g|gc|s> [미얀마어 [| 한국어]]`
  a·b = 젬마 변형 그대로 · g = 젬마 문장(띄어쓰기만 맞춤, 글 적음) · gc = 젬마 문장을 Claude 가 고침(글 적음) · s = 밑글(쓸 변형 없음)
  표현 줄을 바꿀 때: `표현 <번호> 미얀마어 | 뜻 | 쓰임`
final 형식: `번호 | 화자 | 미얀마어 | 한국어 | 출처(젬마·젬마+고침·밑글)` — Gemini 검수 전 단계.
  python3 tools/newdlg_pick_my.py [<id>…]   # 없으면 picks 가 있는 편 전부"""
import glob, json, os, sys
ND = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/data/review/newdlg'
TAG = {'a': '젬마', 'b': '젬마', 'g': '젬마', 'gc': '젬마+고침', 's': '밑글'}
os.makedirs(f'{ND}/final', exist_ok=True); tot = {}
for i in sys.argv[1:] or sorted(os.path.basename(f)[:-4] for f in glob.glob(f'{ND}/picks/*.txt')):
    d = json.load(open(f'{ND}/para/{i}.json', encoding='utf-8')); L = {x['n']: x for x in d['lines']}; P = {}; expr = [dict(e) for e in d['expr']]
    for l in open(f'{ND}/picks/{i}.txt', encoding='utf-8'):
        l = l.strip()
        if not l: continue
        if l.startswith('표현'):
            k, rest = l.split(None, 2)[1:]; c = [x.strip() for x in rest.split('|')]; expr[int(k) - 1] = dict(my=c[0], ko=c[1], use=c[2]); continue
        p = l.split(None, 2); n, t = int(p[0]), p[1]; x = L[n]
        if t in 'ab': my, ko = x['v']['ab'.index(t)], x['ko']
        elif t == 's': my, ko = x['src'], x['ko']
        else: c = [y.strip() for y in p[2].split('|')]; my, ko = c[0], (c[1] if len(c) > 1 else x['ko'])
        if len(p) > 2 and t in 'ab' and '|' in p[2]: ko = p[2].split('|')[1].strip()
        P[n] = (x['sp'], my, ko, TAG[t]); tot[TAG[t]] = tot.get(TAG[t], 0) + 1
    assert sorted(P) == sorted(L), (i, sorted(set(L) - set(P)))
    with open(f'{ND}/final/{i}.md', 'w', encoding='utf-8') as f:
        f.write(f"제목 | {d['title']}\n" + ''.join(f'{n} | {P[n][0]} | {P[n][1]} | {P[n][2]} | {P[n][3]}\n' for n in sorted(P)) + ''.join(f"표현 | {e['my']} | {e['ko']} | {e['use']}\n" for e in expr))
print(len(glob.glob(f'{ND}/final/*.md')), '편', tot)
