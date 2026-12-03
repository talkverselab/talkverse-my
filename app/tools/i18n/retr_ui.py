#!/usr/bin/env python3
"""화면 문구를 전부 다시 옮긴 것을 넣는다(사용자 12-03 「메뉴전부다시」 — Fable 이 직접 옮김).
  python3 tools/i18n/retr_ui.py <코드> <파일>…   # 파일 = 줄마다 `<번호>\t<번역>`(줄바꿈은 \\n). 번호 = ui_src.json 순서
자리표({0}…)·한글 남김·번호 빠짐을 검사한다. 걸리면 넣지 않고 멈춘다. 다 맞으면 data/i18n/tr/<코드>.json 을 통째로 바꾸고 `_by` 에 표시."""
import json, re, sys
from pathlib import Path
D = Path(__file__).resolve().parents[3] / 'data/i18n'
S = list(json.load(open(D / 'ui_src.json', encoding='utf-8'))['s'])
PH = re.compile(r'\{\d+\}'); HAN = re.compile('[가-힣]'); EMPTY_OK = {'한'}   # 「한」 = 한글 독음 단추(번역 화면에서는 숨김)
code = sys.argv[1]; tr = {}; bad = []
for f in sys.argv[2:]:
    for l in open(f, encoding='utf-8'):
        if not l.strip(): continue
        n, v = l.rstrip('\n').split('\t', 1); tr[int(n)] = v.replace('\\n', '\n')
for i, k in enumerate(S):
    if k in EMPTY_OK: continue
    v = tr.get(i)
    if not v: bad.append((i, '빠짐')); continue
    if sorted(PH.findall(k)) != sorted(PH.findall(v)): bad.append((i, '자리표'))
    if HAN.search(v): bad.append((i, '한글'))
    if k.count('\n') != v.count('\n'): bad.append((i, '줄바꿈'))
if bad: sys.exit(f'{code} 검사에 걸림 {bad[:20]}')
json.dump({'_by': 'fable', 's': {k: tr.get(i, '') for i, k in enumerate(S)}}, open(D / 'tr' / f'{code}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print(code, '다시 옮김', len([1 for i, k in enumerate(S) if tr.get(i)]), '/', len(S))
