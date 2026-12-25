#!/usr/bin/env python3
"""토크버스 필수 회화 10편(tv_01~10) — 미얀마어판(12-14 uk 전달 사용자 지시, READY/TV_ESSENTIAL_ROLLOUT_20261214.md).
원고 = data/newdlg/TV/tv_0N.json(작가 원본) → 앱 편 파일 assets/data/dialogues/R1/<주제>/tv_0N.json(rd 는 rd_my.read, lemmas 는 add_lemmas.py).
  python3 tools/tv_essential_my.py && python3 tools/add_lemmas.py assets/data/dialogues/R1/life assets/data/dialogues/R1/love …"""
import json, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
from rd_my import read

SRC = ROOT.parent / 'data/newdlg/TV'
for f in sorted(SRC.glob('tv_[01][0-9].json')):
    d = json.loads(f.read_text())
    for k in ('written_by', 'reviewed', 'why'): d.pop(k, None)  # 작업용 칸 — 공개 원고에 싣지 않는다
    for t in d['turns']:
        t['rd'] = read(t['my'])
        t.setdefault('note', None); t.setdefault('tags', []); t.setdefault('new', []); t.setdefault('emotion', 'neutral')
    out = ROOT / 'assets/data/dialogues/R1' / d['island'] / f.name
    old = json.loads(out.read_text()) if out.exists() else {}
    if old.get('turns'):  # 이미 있는 lemmas 는 살린다(본문이 같을 때)
        for t, o in zip(d['turns'], old['turns']):
            if o.get('my') == t['my'] and 'lemmas' in o: t['lemmas'] = o['lemmas']
    out.write_text(json.dumps(d, ensure_ascii=False, indent=1) + '\n')
    print(out.relative_to(ROOT), len(d['turns']))
