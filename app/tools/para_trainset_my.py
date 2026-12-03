#!/usr/bin/env python3
"""젬마 바꿔쓰기 학습셋(사용자 12-03, uk 공지 172447bd) — 한 줄 = 회화 한 턴.
  python3 tools/para_trainset_my.py   → <git 루트>/data/train/paraphrase/my.jsonl + PROMPT_my.md, ~/talkverse/train/paraphrase/ 로 복사
원본: data/review/newdlg/ 의 para(밑글·뜻·젬마 변형) · picks(Claude 가 고른 것) · final(검수 전 문장) · saved(검수 뒤 확정).
source: g = 젬마 변형 그대로 · gc = 젬마 변형을 Claude 가 고침 · d = 밑글 그대로. review = Gemini 검수로 바뀌기 전 문장(바뀐 줄만)."""
import glob, json, os, re, shutil, sys, datetime
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); GIT = os.path.dirname(APP); ND = f'{GIT}/data/review/newdlg'
import gemma_para_my as G
SRC = {'젬마': 'g', '젬마+고침': 'gc', '밑글': 'd'}
OK = re.compile(r'^[က-႟\s။၊.,!?…\-0-9]+$')
sq = lambda s: re.sub(r'\s+', '', s or '')
rows, cnt = [], dict(g=0, gc=0, d=0, dropped=0)
for f in sorted(glob.glob(f'{ND}/saved/*.json')):
    S = json.load(open(f, encoding='utf-8')); i = S['id']
    P = {x['n']: x for x in json.load(open(f'{ND}/para/{i}.json', encoding='utf-8'))['lines']} if os.path.exists(f'{ND}/para/{i}.json') else {}
    pre = {}
    if os.path.exists(f'{ND}/final/{i}.md'):
        for l in open(f'{ND}/final/{i}.md', encoding='utf-8'):
            c = [x.strip() for x in l.split('|')]
            if c[0].isdigit(): pre[int(c[0])] = c[2]
    pick = {}
    if os.path.exists(f'{ND}/picks/{i}.txt'):
        for l in open(f'{ND}/picks/{i}.txt', encoding='utf-8'):
            m = re.match(r'(\d+)\s+(\S+)', l)
            if m: pick[int(m.group(1))] = m.group(2)
    date = datetime.date.fromtimestamp(os.path.getmtime(f'{ND}/para/{i}.json')).isoformat() if P else None
    for t in S['turns']:
        n = t['num']; p = P.get(n); src = SRC.get(t.get('src'), 'd'); before = pre.get(n)
        dropped = []
        if p:
            ch = pick.get(n)
            for k, v in enumerate(p['v']):
                if ch in ('a', 'b') and 'ab'[k:k + 1] == ch: continue
                if before and sq(v) == sq(before): continue
                why = '밑글과 같음' if sq(v) == sq(p['src']) else '다른 글자(한자·라틴 등)가 섞임' if not OK.match(v) else 'Claude 가 고쳐 씀(다른 변형)' if src == 'gc' else '고르지 않음'
                dropped.append(dict(text=v, why=why))
        cnt[src] += 1; cnt['dropped'] += len(dropped)
        rows.append(dict(lang='my', dialogue=i, turn=n, level=S.get('level'), speaker=t['speaker'], base=p['src'] if p else None, ko=t['ko'],
                         variants=p['v'] if p else None, final=t['my'], source=src, dropped=dropped,
                         review=before if before and sq(before) != sq(t['my']) else None, model=G.MODEL if p else None, date=date))
out = f'{GIT}/data/train/paraphrase'; os.makedirs(out, exist_ok=True)
with open(f'{out}/my.jsonl', 'w', encoding='utf-8') as w:
    for r in rows: w.write(json.dumps(r, ensure_ascii=False) + '\n')
open(f'{out}/PROMPT_my.md', 'w', encoding='utf-8').write(f'# 젬마 바꿔쓰기 지시문 — 미얀마어\n\n모델 `{G.MODEL}` · temperature 0.7 · 편 하나를 한 번에 보냄.\n\n## system\n\n```\n{G.SYS}\n```\n\n## user (편마다)\n\n줄마다 `<번호>. <화자>: <밑글 문장>  (meaning: <한국어 뜻>)`\n')
dst = os.path.expanduser('~/talkverse/train/paraphrase'); os.makedirs(dst, exist_ok=True)
for n in ('my.jsonl', 'PROMPT_my.md'): shutil.copy(f'{out}/{n}', f'{dst}/{n}')
print(f"바꿔쓰기 학습셋 — {len(rows)}줄(g {cnt['g']} · gc {cnt['gc']} · d {cnt['d']} · 버린 변형 {cnt['dropped']}) · {len({r['dialogue'] for r in rows})}편")
