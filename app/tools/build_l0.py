#!/usr/bin/env python3
"""L0 「자주 쓰는 문장」 자료 → assets/data/l0_sentences.json (사용자 12-02 — NOTICES 「L0 쓰는 법」·「리뷰 없이 바로 게시」).
  python3 tools/build_l0.py
원고 = <git 루트>/data/review/l0/l0_my_src.txt (한 줄 「묶음|미얀마어|한국어」, # 는 주석). 문장을 고칠 땐 원고를 고치고 다시 돌린다.
- 번호 n(1부터, 묶음 순서대로) = 서버 녹음의 턴 번호(편 `l0`). 문장을 빼거나 순서를 바꾸면 n 이 밀리니 녹음을 다시 올린다 — 새 문장은 묶음 끝에 붙이는 것도 n 이 밀린다(전체를 다시).
- 독음 = tools/rd_my.py. L0 낱말 = 절벽구간 분석(data/review/cliff/cliff_my_dict_20261201.json)의 L0(1~45위).
- 계산본(낱말별 구간·L0 낱말 횟수) = <git 루트>/data/review/l0/l0_my_draft.json"""
import json, os, re, sys, unicodedata
from collections import Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rd_my
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); GIT = os.path.dirname(APP)
ORD = ['대답·맞장구', '알다·모르다', '되다·안 되다', '있다·없다', '가다·오다', '묻기', '하다·끝나다', '부탁', '인사', '고마움·미안함', '좋다·싫다·느낌', '가게·식당']


def N(s):
    return unicodedata.normalize('NFC', s.strip()).replace('့်', '့်')


L = json.load(open(f'{GIT}/data/review/cliff/cliff_my_dict_20261201.json', encoding='utf-8'))
W = L['words']; rank = {N(w[0]): i + 1 for i, w in enumerate(W)}; E = [e for _, e in L['ends']]
lv = lambda r: 'L0' if r <= E[1] else 'L1' if r <= E[2] else 'L2' if r <= E[3] else 'L3' if r <= E[4] else '밖'
rows = [l.rstrip('\n').split('|') for l in open(f'{GIT}/data/review/l0/l0_my_src.txt', encoding='utf-8') if l.strip() and not l.startswith('#')]
assert all(len(r) == 3 for r in rows) and len({r[1] for r in rows}) == len(rows), '칸 수·겹친 문장'
rows.sort(key=lambda r: ORD.index(r[0]))
S, use, alltok, l0tok = [], Counter(), 0, 0
for i, (g, my, ko) in enumerate(rows, 1):
    toks = [N(t) for t in re.sub('[။၊]', ' ', my).split()]; lvs = [lv(rank.get(t, 10 ** 9)) for t in toks]
    top = 'L0' if all(x == 'L0' for x in lvs) else next(x for x in ('밖', 'L3', 'L2', 'L1') if x in lvs)
    for t, x in zip(toks, lvs):
        alltok += 1
        if x == 'L0': use[t] += 1; l0tok += 1
    S.append(dict(n=i, id=f's{i:03d}', group=g, my=N(my), rd=rd_my.read(my), ko=ko, level=top, toks=[[t, x] for t, x in zip(toks, lvs)]))
l0 = [N(w[0]) for w in W[:E[1]]]
json.dump({'_meta': 'L0 자주 쓰는 문장 — tools/build_l0.py 가 만든다(손으로 고치지 말 것). n = 서버 녹음(편 l0)의 턴 번호.', 'perDay': 20,
           'sentences': [{k: s[k] for k in ('n', 'id', 'group', 'my', 'rd', 'ko')} for s in S]},
          open(f'{APP}/assets/data/l0_sentences.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
json.dump({'_meta': '계산본 — tools/build_l0.py', 'n': len(S), 'l0_total': len(l0), 'l0_used': sum(w in use for w in l0), 'l0_tok_pct': round(l0tok / alltok * 100, 1),
           'l0_words': [[N(w[0]), w[1], w[2], use.get(N(w[0]), 0)] for w in W[:E[1]]], 'sentences': S},
          open(f'{GIT}/data/review/l0/l0_my_draft.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print('문장', len(S), 'L0 낱말', sum(w in use for w in l0), '/', len(l0), 'L0 토큰 %', round(l0tok / alltok * 100, 1))
