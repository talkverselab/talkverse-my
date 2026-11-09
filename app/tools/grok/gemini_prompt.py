#!/usr/bin/env python3
"""확정본 편 JSON → Gemini 검수 요청문(tools/grok/prompts/review_gemini_my.md, 2026-11-09).
  python3 tools/grok/gemini_prompt.py <편id> [...]      → data/review/dialogues/<편id>_gemini_prompt.md (경로 출력)
  python3 tools/grok/gemini_prompt.py --list <편id> ... → 위 파일을 만들고 gemini_batch.py 목록 줄(<프롬프트>\t<저장>)을 표준 출력
이미 <편id>_gemini.md 가 있으면 --list 에서 뺀다."""
import glob, json, re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
import rewrite_request as RQ

APP = HERE.parents[1]; GIT = APP.parent
OUT = GIT / 'data/review/dialogues'
TPL = re.search(r'```\n(.*?)```', (HERE / 'prompts/review_gemini_my.md').read_text(encoding='utf-8'), re.S).group(1)
TW = {'chaos': '일이 걷잡을 수 없이 커짐', 'slip': '말실수·오해', 'reveal': '의외의 사실', 'emotion': '심쿵', 'ignore': '읽씹'}


def build(e):
    roles = ' / '.join(f"{k} = {RQ.CAST.get(v, v)}" for k, v in e['speakers'].items())
    lines = '\n'.join(f"{t['num']} {t['speaker']}: {t['my']} / {t['ko']}" for t in e['turns'])
    rep = {'{id}': e['id'], '{roles}': roles, '{scene}': e['scene'], '{register}': RQ.REG.get(e.get('register'), e.get('register', '')),
           '{level}': RQ.LEVEL.get(e.get('region'), RQ.LEVEL['R1'])[0], '{twist}': str(e.get('twist')),
           '{twist_type}': TW.get(e.get('twist_type'), e.get('twist_type', '')), '{lines}': lines}
    s = TPL
    for k, v in rep.items():
        s = s.replace(k, v)
    return s


if __name__ == '__main__':
    lst = '--list' in sys.argv
    OUT.mkdir(parents=True, exist_ok=True)
    for eid in [x for x in sys.argv[1:] if not x.startswith('--')]:
        e = json.load(open(glob.glob(f'{APP}/assets/data/dialogues/R*/*/{eid}.json')[0], encoding='utf-8'))
        p = OUT / f'{eid}_gemini_prompt.md'; p.write_text(build(e), encoding='utf-8')
        dst = OUT / f'{eid}_gemini.md'
        if lst:
            if not dst.exists(): print(f'{p}\t{dst}')
        else:
            print(p)
