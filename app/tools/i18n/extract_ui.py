#!/usr/bin/env python3
"""화면 문구 뽑기 — lib/ 의 tr('…')·trf('…') 한국어 문구 → <git 루트>/data/i18n/ui_src.json {"s": [문구…]}(틀도 같은 목록, 자리표 {0} 포함).
  python3 tools/i18n/extract_ui.py
새 문구가 생기면: 이 도구 → 빠진 키만 번역해 data/i18n/tr/<코드>.json 에 더함 → tools/i18n/pack_ui.py → tools/script_publish.py --publish.
번역 지침 = data/i18n/TRANSLATE_BRIEF.md. 앱 안 사전(lib/core/l10n_dict.dart)의 en·ja 는 data/i18n/tr/ 의 밑감으로 한 번 옮겨 둔다(--seed)."""
import glob, json, re, sys
from pathlib import Path
APP = Path(__file__).resolve().parents[2]; GIT = APP.parent
LIT = r"""(?:'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)")"""
CALL = re.compile(r'\btrf?\(\s*' + LIT)
HAN = re.compile('[가-힣]')
def un(x): return x.replace("\\'", "'").replace('\\"', '"').replace('\\n', '\n').replace('\\$', '$').replace('\\\\', '\\')
keys = []
for f in sorted(glob.glob(str(APP / 'lib/**/*.dart'), recursive=True)):
    if f.endswith('l10n_dict.dart') or f.endswith('.g.dart'): continue
    for m in CALL.finditer(open(f, encoding='utf-8').read()):
        k = un(m.group(1) if m.group(1) is not None else m.group(2))
        if HAN.search(k) and '$' not in k and k not in keys: keys.append(k)
out = GIT / 'data/i18n'; out.mkdir(parents=True, exist_ok=True)
# 코드에서는 없어졌지만 이미 설치된 앱이 쓰는 문구 — 서버 묶음에서 빠지면 그 앱에 한국어로 보인다(12-27)
keys += [k for k in json.load(open(out / 'keep_keys.json', encoding='utf-8')) if k not in keys]
json.dump({'s': keys}, open(out / 'ui_src.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print('문구', len(keys), '틀', sum('{0}' in k for k in keys))
if '--seed' in sys.argv:   # 앱 안 사전 → 번역 원고 밑감(없는 파일만)
    src = open(APP / 'lib/core/l10n_dict.dart', encoding='utf-8').read()
    for name, code in (('kDictEn', 'en'), ('kDictJa', 'ja')):
        body = src[src.index(f'const Map<String, String> {name} = {{'):]; body = body[:body.index('\n};')]
        d = {un(a if a is not None else b): un(c if c is not None else e) for a, b, c, e in re.findall(LIT + r'\s*:\s*' + LIT, body)}
        p = out / 'tr' / f'{code}.json'
        if not p.exists():
            p.parent.mkdir(exist_ok=True); json.dump({'s': {k: d.get(k, '') for k in keys}}, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
            print(code, '밑감', sum(1 for k in keys if d.get(k)), '/', len(keys))
