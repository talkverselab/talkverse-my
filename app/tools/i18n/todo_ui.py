#!/usr/bin/env python3
"""번역 담당용 — 빈 항목만 번호 붙여 내고(out), 번역 배열을 받아 합친다(merge). 키는 원본에서 읽어 번호로 짝짓는다.
  python3 tools/i18n/todo_ui.py out <코드>            # → data/i18n/work/<코드>_todo.json  [[번호, 한국어], …]
  python3 tools/i18n/todo_ui.py merge <코드> <파일>   # 파일 = [[번호, 번역], …] — 자리표·한글 검사에 걸린 것은 넣지 않고 알린다"""
import json, re, sys
from pathlib import Path
D = Path(__file__).resolve().parents[3] / 'data/i18n'
S = json.load(open(D / 'ui_src.json', encoding='utf-8'))['s']
PH = re.compile(r'\{\d+\}'); HAN = re.compile('[가-힣]')
cmd, code = sys.argv[1], sys.argv[2]; p = D / 'tr' / f'{code}.json'
cur = json.load(open(p, encoding='utf-8'))['s'] if p.exists() else {}
if cmd == 'out':
    todo = [[i, k] for i, k in enumerate(S) if not cur.get(k)]
    (D / 'work').mkdir(exist_ok=True); json.dump(todo, open(D / 'work' / f'{code}_todo.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
    print(code, '남은', len(todo))
else:
    bad = []
    for i, v in json.load(open(sys.argv[3], encoding='utf-8')):
        k = S[i]
        if not v: continue
        if sorted(PH.findall(k)) != sorted(PH.findall(v)) or HAN.search(v): bad.append(i); continue
        cur[k] = v
    json.dump({'s': {k: cur.get(k, '') for k in S}}, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
    print(code, '채움', sum(1 for k in S if cur.get(k)), '/', len(S), '· 검사에 걸림', bad)
