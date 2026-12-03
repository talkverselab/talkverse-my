#!/usr/bin/env python3
"""화면 문구 번역 묶음 만들기 — <git 루트>/data/i18n/tr/<코드>.json(번역 원고) → assets/data/i18n/<코드>.json(앱·서버 원고).
  python3 tools/i18n/pack_ui.py
검사: 원본(data/i18n/ui_src.json)에 없는 키는 버리고, 자리표가 원문과 다른 것·한글이 남은 번역·빈 값은 뺀다(앱에서는 앱 안 사전이나 한국어로 나온다).
묶음 형식 {"s": {한국어: 번역}}. 올리기 = tools/script_publish.py --publish(대상에 i18n/*.json 포함)."""
import glob, json, re
from pathlib import Path
APP = Path(__file__).resolve().parents[2]; GIT = APP.parent
HAN = re.compile('[가-힣]'); PH = re.compile(r'\{\d+\}')
S = json.load(open(GIT / 'data/i18n/ui_src.json', encoding='utf-8'))['s']; SS = set(S)
out = APP / 'assets/data/i18n'; out.mkdir(parents=True, exist_ok=True)
for p in sorted(glob.glob(str(GIT / 'data/i18n/tr/*.json'))):
    code = Path(p).stem; d = json.load(open(p, encoding='utf-8')).get('s', {})
    ok, badph, han = {}, 0, 0
    for k, v in d.items():
        if k not in SS or not v or v == k: continue
        if sorted(PH.findall(k)) != sorted(PH.findall(v)): badph += 1; continue
        if HAN.search(v): han += 1; continue
        ok[k] = v
    (out / f'{code}.json').write_text(json.dumps({'s': ok}, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
    print(f'{code}: {len(ok)}/{len(S)} · 자리표 어긋나 뺌 {badph} · 한글 남아 뺌 {han}')
