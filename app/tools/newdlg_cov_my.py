#!/usr/bin/env python3
"""새 회화의 절벽구간 커버률(uk 공지 12-03): 구간 낱말 중 L0 문장 + 새 회화(밑글 draft/ 또는 고른 본문 final/)에 나온 수 ÷ 구간 낱말 수.
  python3 tools/newdlg_cov_my.py [draft|final] [-v]   # -v = 구간별 아직 안 나온 낱말"""
import glob, json, os, sys
sys.argv, av = sys.argv[:1] + ['prompts'], sys.argv[1:]
import importlib.util
sp = importlib.util.spec_from_file_location('nd', os.path.dirname(os.path.abspath(__file__)) + '/newdlg_my.py'); nd = importlib.util.module_from_spec(sp)
src = open(sp.origin, encoding='utf-8').read().split("if __name__")[0]; exec(compile(src, sp.origin, 'exec'), nd.__dict__)
kind = next((a for a in av if not a.startswith('-')), 'draft'); E = [0] + nd.E[:4]; Z = ['L0A', 'L0B', 'L1', 'L2']   # 끝 37·45·187·666 — L3(909)는 옛 회화 몫
def ranks(text): return {k for _, k in nd.toks(text)}
l0 = set()
for s in json.load(open(f'{nd.G}/l0/l0_my_draft.json', encoding='utf-8'))['sentences']: l0 |= {nd.rank.get(nd.N(t), 0) for t, _ in s['toks']}
dl = {}
for f in sorted(glob.glob(f'{nd.ND}/{kind}/*.md')):
    i = os.path.basename(f)[:-3]; dl[i] = set()
    for l in open(f, encoding='utf-8'):
        c = [x.strip() for x in l.split('|')]
        if c[0].isdigit(): dl[i] |= ranks(c[2])
allr = set().union(*dl.values()) if dl else set(); out = {}
print(kind, len(dl), '편')
for z, (a, b) in zip(Z + ['L3'], zip(E + [nd.E[3]], nd.E[:5])):
    R = range(a + 1, b + 1); n = len(R); c0 = sum(k in l0 for k in R); c1 = sum(k in allr for k in R); c2 = sum(k in (l0 | allr) for k in R)
    out[z] = dict(n=n, l0=c0, dlg=c1, both=c2); print(f'{z:4} 낱말 {n:4} · L0 문장 {c0:4} · 새 회화 {c1:4} ({100*c1/n:.0f}%) · 합 {c2:4} ({100*c2/n:.0f}%)')
    if '-v' in av: print('   안 나온 낱말:', ' '.join(nd.W[k - 1][0] for k in R if k not in (l0 | allr))[:1500])
json.dump(dict(kind=kind, eps=len(dl), zones=out), open(f'{nd.ND}/cov_{kind}.json', 'w'), ensure_ascii=False, indent=1)
