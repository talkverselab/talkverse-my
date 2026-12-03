#!/usr/bin/env python3
"""uk 화면 문구 번역표 반영(12-04) — ~/talkverse/_shared/menu/shared → app/my 순서로 data/i18n/tr/<코드>.json 을 맞춘다.
값이 "" 인 것·표에 없는 문구·한 글자 낱말은 지금 번역 그대로. 자리표·한글·줄바꿈이 어긋나는 값은 넣지 않고 목록으로 찍는다(uk 에 알릴 것).
  python3 tools/i18n/apply_menu_table.py [--dry]"""
import json, re, sys
from pathlib import Path
GIT = Path(__file__).resolve().parents[3]; T = Path.home() / 'talkverse/_shared/menu'
HAN = re.compile('[가-힣]'); PH = re.compile(r'\{\d+\}')
S = json.load(open(GIT / 'data/i18n/ui_src.json', encoding='utf-8'))['s']
ONE = set('날 네 눈 달 자 저 제 차 해 회'.split())
bad = []
for p in sorted((GIT / 'data/i18n/tr').glob('*.json')):
    code = p.stem; d = json.load(open(p, encoding='utf-8')); table = {}
    for f in (T / 'shared' / p.name, T / 'app/my' / p.name):
        if f.exists(): table.update(json.load(open(f, encoding='utf-8')))
    n = same = empty = 0
    for k in S:
        if k in ONE or k not in table: continue
        v = table[k]
        if not v: empty += 1; continue
        why = '자리표' if sorted(PH.findall(k)) != sorted(PH.findall(v)) else '한글' if HAN.search(v) else '줄바꿈' if k.count('\n') != v.count('\n') else ''
        if why: bad.append((code, why, k, v)); continue
        if d['s'].get(k) == v: same += 1; continue
        d['s'][k] = v; n += 1
    miss = sum(k not in table for k in S)
    d['_by'] = 'uk-table 12-04 + fable'
    if '--dry' not in sys.argv: p.write_text(json.dumps(d, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'{code}: 바꿈 {n} · 같음 {same} · 표가 비움 {empty} · 표에 없음 {miss}')
print('넣지 않은 값', len(bad))
for b in bad[:40]: print(b[0], b[1], repr(b[2][:60]), '→', repr(b[3][:80]))
