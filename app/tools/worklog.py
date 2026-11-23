#!/usr/bin/env python3
"""회화 편 작업 기록(review 칸 — 어떤 도구·모델로 썼는지)은 앱 묶음·서버 공개 원고에 두지 않는다(심사 점검 uk 11-23: 출처 이름 공개 금지).
기록은 로컬 `data/review/worklog/<편id>.json` 에만. 편 JSON 에는 남기지 않는다.
  python3 tools/worklog.py --strip      # 모든 편 JSON 의 review 칸을 worklog 로 옮기고 지움
  python3 tools/worklog.py --check      # 앱 묶음 원고에 AI 이름이 남았는지(있으면 종료 1)
도구에서: import worklog; worklog.update(eid, {...}) / worklog.get(eid)"""
import glob, json, os, re, sys
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GIT = os.path.dirname(APP)
DIR = os.path.join(GIT, 'data/review/worklog')
AI = re.compile(r'Claude|claude|Grok|grok|Gemini|gemini|GPT|ChatGPT|Opus|Sonnet')


def path(eid): return os.path.join(DIR, f'{eid}.json')


def get(eid):
    try:
        return json.load(open(path(eid), encoding='utf-8'))
    except Exception:
        return {}


def update(eid, rv):
    os.makedirs(DIR, exist_ok=True)
    d = get(eid); d.update(rv)
    json.dump(d, open(path(eid), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


def strip():
    n = 0
    for f in glob.glob(os.path.join(APP, 'assets/data/dialogues/R*/*/*.json')):
        e = json.load(open(f, encoding='utf-8'))
        if 'review' in e:
            update(e['id'], e.pop('review'))
            json.dump(e, open(f, 'w', encoding='utf-8'), ensure_ascii=False, indent=1); n += 1
    print('옮김', n)


def check():
    bad = []
    for f in glob.glob(os.path.join(APP, 'assets/**/*.json'), recursive=True):
        s = open(f, encoding='utf-8').read()
        if AI.search(s):
            bad.append((os.path.relpath(f, APP), AI.search(s).group(0)))
    for b in bad: print('AI 이름', *b)
    print('검사', '문제 없음' if not bad else f'{len(bad)} 파일')
    return not bad


if __name__ == '__main__':
    if '--strip' in sys.argv: strip()
    if '--check' in sys.argv: sys.exit(0 if check() else 1)
