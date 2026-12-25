#!/usr/bin/env python3
"""뜻풀이 번역 묶음 만들기 — <git 루트>/data/i18n/content_tr/<코드>/c*.json → assets/data/i18n/content_<코드>.json {한국어: 번역}
  python3 tools/i18n/pack_content.py
원본(data/i18n/content_chunks)에 없는 키·빈 값·한글이 남은 값·{…} 자리표가 어긋난 값·미얀마 글자가 원문과 다른 값은 뺀다(앱에서는 한국어로 나온다)."""
import glob, json, re
from pathlib import Path
APP = Path(__file__).resolve().parents[2]; GIT = APP.parent
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]'); PH = re.compile(r'\{[^}]*\}'); MY = re.compile('[က-႟]+')
SRC = {x['ko'] for f in glob.glob(str(GIT / 'data/i18n/content_chunks/c*.json')) for x in json.load(open(f, encoding='utf-8'))}
# 한글 독음으로 쓰이는 문자열(턴 lemmas 의 셋째 칸·rd·reading·낱말 독음표)은 뜻풀이가 아니다 — 번역이 와도 넣지 않는다
RD = set()
def _all(o):
    if isinstance(o, str): RD.add(o)
    elif isinstance(o, dict): [_all(v) for v in o.values()]
    elif isinstance(o, list): [_all(v) for v in o]
def _rd(o, key=''):
    if isinstance(o, dict):
        for k, v in o.items():
            if k in ('rd', 'reading', 'rdm', 'rdf') and isinstance(v, str): RD.add(v)
            elif k == 'tags' or k.startswith('_'): _all(v)   # 작가용 태그·개발 메모 — 화면 글이 아니다(uk 판정 12-08)
            elif k == 'lemmas': RD.update(x[2] for t in [v] for x in (t or []) if isinstance(x, list) and len(x) > 2)
            else: _rd(v, k)
    elif isinstance(o, list):
        for x in o: _rd(x, key)
for f in glob.glob(str(APP / 'assets/data/**/*.json'), recursive=True):
    if '/i18n/' in f: continue
    j = json.load(open(f, encoding='utf-8'))
    if f.endswith('word_readings_my.json'):
        _all(j)
    elif f.endswith('/data/words_my.json'): RD.update(w[1] for w in j['words'])
    else: _rd(j)
SRC -= RD
import csv
WORDS = list(dict.fromkeys(r['ko'] for r in csv.DictReader((APP / 'assets/data/freq/lang_es_top.csv').open(encoding='utf-8')) if r['ko']))
WORDS += [w[2] for w in json.load(open(APP / 'assets/data/words_my.json', encoding='utf-8'))['words'] if w[2] and w[2] not in WORDS]
# 단어표에서 바꾸거나 뺀 옛 뜻(12-26) — 단어표는 앱 안에만 있고 번역은 서버로 가므로, 옛 앱(빌드 39 까지)에서 한국어로 보이지 않게 번역을 남긴다
WORDS += [k for k in json.load(open(GIT / 'data/i18n/old_word_glosses.json', encoding='utf-8')) if k not in WORDS]
# 회화 낱말 칩의 「이 문장에서의 뜻」(lemmas 넷째 칸)
WORDS += [k for k in dict.fromkeys(v[2] for r in json.load(open(APP / 'tools/lemma_sense_my.json', encoding='utf-8')).values() for v in r if v[2]) if k not in WORDS]
for d in sorted(glob.glob(str(GIT / 'data/i18n/content_tr/*/'))):
    code = Path(d).name; ok = {}; bad = {'한글': 0, '자리표': 0, '미얀마 글자': 0}
    for f in sorted(glob.glob(d + '/c*.json') + glob.glob(d + '/n*.json')):
        for k, v in json.load(open(f, encoding='utf-8')).items():
            if k not in SRC or not v or v == k: continue
            if 'tools/' in k or re.fullmatch(r'\S*_\S*', k): continue   # 도구 메모·식별자(「회화_survival」) — 화면 글이 아니다
            if HAN.search(v): bad['한글'] += 1; continue
            if sorted(PH.findall(k)) != sorted(PH.findall(v)): bad['자리표'] += 1; continue
            if sorted(MY.findall(k)) != sorted(MY.findall(v)): bad['미얀마 글자'] += 1; continue
            ok[k] = v
    # 낱말 뜻(절벽 단어 목록 csv) — 독음과 글자가 같은 뜻(「때」「신」)도 있어 `__w` 칸에 따로 싣는다. 앱은 trw() 로 이 칸을 먼저 본다
    alltr = {}
    for f in sorted(glob.glob(d + '/*.json')):
        alltr.update({k: v for k, v in json.load(open(f, encoding='utf-8')).items() if isinstance(v, str)})
    w = {}
    for k in WORDS:
        v = alltr.get(k)
        if k in ok or not v or v == k or HAN.search(v) or sorted(MY.findall(k)) != sorted(MY.findall(v)): continue
        w[k] = v
    out = dict(ok)
    if w: out['__w'] = w
    (APP / 'assets/data/i18n' / f'content_{code}.json').write_text(json.dumps(out, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
    nw = sum(1 for k in WORDS if k in ok or k in w)
    print(f'{code}: {len(ok)}/{len(SRC)} · 낱말 뜻 {nw}/{len(WORDS)} · 뺌 {bad} · 독음이라 뺀 원문 {len(RD)}개 가운데 해당분은 원본에서 제외')
