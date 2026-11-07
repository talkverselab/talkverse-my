#!/usr/bin/env python3
"""편 내용을 짧게 보여 준다(감정 계획 확인용). python3 tools/tts/show_ep.py <편id>...  — 계획이 있으면 턴마다 조각 감정도 함께."""
import json, sys, os
import ttslib as L
for ep in sys.argv[1:]:
    d = json.load(open(L.EP[ep], encoding='utf-8'))
    pf = f'{L.R}/data/tts/plan/{ep}.json'; P = json.load(open(pf, encoding='utf-8')) if os.path.exists(pf) else None
    print(f"\n## {ep} | {d['title']} | {d['scene']} | {d['speakers']} | {d.get('register')} | kind={d.get('kind')} | twist={d.get('twist')} {d.get('twist_type')}" + (f" | cast={P['cast']}" if P else ' | 계획 없음'))
    for t in d['turns']:
        emo = ' '.join(f"[{s[0]}]{s[1]}" for s in P['turns'][str(t['num'])]['segs']) if P and str(t['num']) in P['turns'] else t['my']
        print(t['num'], t['speaker'], emo, '||', t['rd'], '||', t['ko'])
