#!/usr/bin/env python3
"""학습 자료 뜻풀이 뽑기 — assets/data/**.json 의 한국어 값(뜻·설명) → <git 루트>/data/i18n/content_chunks/c<n>.json
  [{"ko": 한국어, "my": 미얀마어(같은 항목에 있을 때)}, …]  (묶음마다 400개쯤, 회화 → L0 → 문법 → 그 밖 차례)
  python3 tools/i18n/extract_content.py
번역 지침 = data/i18n/TRANSLATE_CONTENT_BRIEF.md, 번역 원고 = data/i18n/content_tr/<코드>/c<n>.json {"한국어": "번역"}, 묶기 = pack_content.py."""
import glob, json, re
from pathlib import Path
APP = Path(__file__).resolve().parents[2]; GIT = APP.parent
HAN = re.compile('[가-힣]'); N = 400
SKIP = ('/i18n/', 'script_rev.json', 'version.json', 'audio_manifest.json')
seen, items = set(), []
def walk(o, my=None):
    if isinstance(o, str):
        if HAN.search(o) and o not in seen:
            seen.add(o); items.append({'ko': o, 'my': my} if my else {'ko': o})
    elif isinstance(o, list):
        for x in o: walk(x, my)
    elif isinstance(o, dict):
        m = next((o[k] for k in ('my', 'text', 'word', 'w') if isinstance(o.get(k), str) and not HAN.search(o[k]) and o[k].strip()), None)
        for k, v in o.items():
            if k in ('rd', 'reading', 'rdm', 'rdf', 'tags') or k.startswith('_'): continue   # 독음 · 작가용 태그(expr:·form:…) · 개발 메모(_note) — 화면 글이 아니다   # 한글 독음 — 뜻풀이가 아니다(화면 언어가 한국어가 아닐 때 어떻게 보일지는 따로 정함)
            walk(v, m if k in ('ko', 'meaning', 'gloss') else None)
def order(f): return (0 if '/dialogues/' in f else 1 if 'l0_' in f else 2 if '/grammar/' in f else 3, f)
for f in sorted(glob.glob(str(APP / 'assets/data/**/*.json'), recursive=True), key=order):
    if any(s in f for s in SKIP): continue
    try: walk(json.load(open(f, encoding='utf-8')))
    except Exception as e: print('못 읽음', f, e)
# 커리큘럼 단계 설명·제목(assets/curriculum_my.json, 서버 판과 같은 꼴) — 커리큘럼 화면에 나온다(NOTICES 12-10 10:55)
for st in json.load(open(APP / 'assets/curriculum_my.json', encoding='utf-8')).get('stages', []):
    for k in ('title', 'desc'):
        v = st.get(k)
        if isinstance(v, str) and HAN.search(v) and not re.fullmatch(r'\d+단계', v) and v not in seen:
            seen.add(v); items.append({'ko': v})
RD = set()
def _rd(o):
    if isinstance(o, dict):
        for k, v in o.items():
            if k in ('rd', 'reading', 'rdm', 'rdf') and isinstance(v, str): RD.add(v)
            elif k == 'lemmas': RD.update(x[2] for x in (v or []) if isinstance(x, list) and len(x) > 2)
            else: _rd(v)
    elif isinstance(o, list):
        for x in o: _rd(x)
def _all(o):
    if isinstance(o, str): RD.add(o)
    elif isinstance(o, dict): [_all(v) for v in o.values()]
    elif isinstance(o, list): [_all(v) for v in o]
for f in glob.glob(str(APP / 'assets/data/**/*.json'), recursive=True):
    if '/i18n/' in f: continue
    j = json.load(open(f, encoding='utf-8'))
    if f.endswith('word_readings_my.json'): _all(j)
    elif f.endswith('/data/words_my.json'): RD.update(w[1] for w in j['words'])
    else: _rd(j)
items = [x for x in items if x['ko'] not in RD and 'tools/' not in x['ko'] and not re.fullmatch(r'\S*_\S*', x['ko'])]
out = GIT / 'data/i18n/content_chunks'; out.mkdir(parents=True, exist_ok=True)
for p in out.glob('c*.json'): p.unlink()
for i in range(0, len(items), N):
    json.dump(items[i:i + N], open(out / f'c{i // N + 1:02d}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print('뜻풀이', len(items), '· 묶음', (len(items) + N - 1) // N, '· 글자', sum(len(x['ko']) for x in items), '· 미얀마어 짝', sum(1 for x in items if 'my' in x))
