#!/usr/bin/env python3
"""뜻풀이 번역 묶음 만들기 — <git 루트>/data/i18n/content_tr/<코드>/c*.json → assets/data/i18n/content_<코드>.json {한국어: 번역}
  python3 tools/i18n/pack_content.py
원본(data/i18n/content_chunks)에 없는 키·빈 값·한글이 남은 값·{…} 자리표가 어긋난 값·미얀마 글자가 원문과 다른 값은 뺀다(앱에서는 한국어로 나온다)."""
import glob, json, re
from pathlib import Path
APP = Path(__file__).resolve().parents[2]; GIT = APP.parent
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]'); PH = re.compile(r'\{[^}]*\}'); MY = re.compile('[က-႟]+')
SRC = {x['ko'] for f in glob.glob(str(GIT / 'data/i18n/content_chunks/c*.json')) for x in json.load(open(f, encoding='utf-8'))}
for d in sorted(glob.glob(str(GIT / 'data/i18n/content_tr/*/'))):
    code = Path(d).name; ok = {}; bad = {'한글': 0, '자리표': 0, '미얀마 글자': 0}
    for f in sorted(glob.glob(d + '/c*.json')):
        for k, v in json.load(open(f, encoding='utf-8')).items():
            if k not in SRC or not v or v == k: continue
            if HAN.search(v): bad['한글'] += 1; continue
            if sorted(PH.findall(k)) != sorted(PH.findall(v)): bad['자리표'] += 1; continue
            if sorted(MY.findall(k)) != sorted(MY.findall(v)): bad['미얀마 글자'] += 1; continue
            ok[k] = v
    (APP / 'assets/data/i18n' / f'content_{code}.json').write_text(json.dumps(ok, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
    print(f'{code}: {len(ok)}/{len(SRC)} · 뺌 {bad}')
