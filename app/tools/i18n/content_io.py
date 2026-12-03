#!/usr/bin/env python3
"""뜻풀이 번역 담당용 — 번호로 읽고 번호로 합친다(키를 타이핑하지 않는다).
  python3 tools/i18n/content_io.py show <입력 json> <시작> <끝>          # 번호<TAB>한국어<TAB>미얀마어(있으면), 번호 0부터, 끝 포함
  python3 tools/i18n/content_io.py merge <코드> <입력 json> <번역 txt>…   # 줄 = 번호<TAB>번역(줄바꿈은 \\n, 번역하지 않을 것은 번호<TAB> 로 비움)
merge 는 빠진 번호·자리표·한글·미얀마 글자를 검사해 어긋난 번호를 찍고, 통과한 것만 data/i18n/content_tr/<코드>/<입력 이름>.json 에 쓴다(다시 돌리면 덮어씀)."""
import json, re, sys
from pathlib import Path
GIT = Path(__file__).resolve().parents[3]
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]'); PH = re.compile(r'\{[^}]*\}'); MY = re.compile('[က-႟]+')
cmd = sys.argv[1]
if cmd == 'show':
    src = json.load(open(sys.argv[2], encoding='utf-8'))
    for i in range(int(sys.argv[3]), min(int(sys.argv[4]) + 1, len(src))):
        x = src[i]; print('\t'.join([str(i), x['ko'].replace('\n', '\\n')] + ([x['my'].replace('\n', ' ')] if x.get('my') else [])))
    if int(sys.argv[3]) == 0: print(f'# 전체 {len(src)}개(번호 0~{len(src)-1})')
else:
    code, inp = sys.argv[2], Path(sys.argv[3]); src = json.load(open(inp, encoding='utf-8')); tr = {}
    for f in sys.argv[4:]:
        for l in open(f, encoding='utf-8'):
            n, tab, v = l.rstrip('\n').partition('\t')
            if tab and n.strip().isdigit(): tr[int(n)] = v.split('\t')[0].strip().replace('\\n', '\n')
    out = {}; miss = []; bad = []
    for i, x in enumerate(src):
        k = x['ko']
        if i not in tr: miss.append(i); continue
        v = tr[i]
        if v:
            why = '한글' if HAN.search(v) else '자리표' if sorted(PH.findall(k)) != sorted(PH.findall(v)) else '미얀마 글자' if sorted(MY.findall(k)) != sorted(MY.findall(v)) else ''
            if why: bad.append(f'{i}:{why}'); continue
        out[k] = v
    d = GIT / 'data/i18n/content_tr' / code; d.mkdir(parents=True, exist_ok=True)
    (d / inp.name).write_text(json.dumps(out, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
    print(f'{code} {inp.name}: {len(out)}/{len(src)} · 빈 값 {sum(not v for v in out.values())} · 빠진 번호 {len(miss)} {miss[:20]} · 어긋남 {len(bad)} {bad[:30]}')
