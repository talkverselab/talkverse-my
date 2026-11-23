#!/usr/bin/env python3
"""Grok 대사를 편 JSON 본문에 **그대로** 붙여 넣는다(2026-11-18 회화 원칙 — uk 전달 사용자 지시 「클로드 지문 없애기」).
  python3 tools/grok/apply_paste.py <편id> [...]
- 답 = <git 루트>/data/review/rewrite/<편id>_grok.md (grok_run.py, 뼈대 첨부·「빠른」 모드).
- 턴마다 my·ko·emotion = Grok 답 그대로. Claude 가 손대는 것은 형식뿐: rd = tools/rd_my.py(결정론 독음), note 비움(초안 메모라 새 대사와 안 맞음),
  new = 새 대사에 실제로 든 낱말만, expressions = Grok 「추천 표현」의 미얀마어 칸. lemmas 는 뒤에 tools/add_lemmas.py 로.
- 턴 수·화자 순서가 뼈대와 다르면 그 편은 건너뜀(Grok 에게 다시 쓰게 할 것)."""
import glob, json, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
APP = HERE.parents[1]; GIT = APP.parent
sys.path.insert(0, str(HERE)); sys.path.insert(0, str(APP / 'tools'))
from apply_rewrite import parse  # noqa: E402
import rewrite_request as RQ
import worklog as WL  # noqa: E402 — 작업 기록은 로컬에만  # noqa: E402  GROK_ROUND=2 → <편id>_grok2.md
from rd_my import read  # noqa: E402


def main():
    bad = 0
    for eid in sys.argv[1:]:
        p = glob.glob(f'{APP}/assets/data/dialogues/R*/*/{eid}.json')[0]
        src = GIT / f'data/review/rewrite/{eid}_grok{RQ.SUFFIX}.md'
        e = json.load(open(p, encoding='utf-8'))
        turns, expr = parse(src.read_text(encoding='utf-8'))
        if [t['speaker'] for t in turns] != [t['speaker'] for t in e['turns']] or any(not t['my'] or not t['emotion'] for t in turns):
            print('SKIP', eid, '턴 수·화자·감정이 뼈대와 다름', len(turns), '/', len(e['turns'])); bad += 1; continue
        for t, g in zip(e['turns'], turns):
            t['my'], t['ko'], t['emotion'] = g['my'], g['ko'], g['emotion']
            t['rd'] = read(g['my'])
            t['note'] = ''
            t['new'] = [w for w in t.get('new', []) if w in g['my']]
            t.pop('segs', None); t.pop('lemmas', None)
        ex = [x.split(' / ')[0].strip() for x in ';'.join(expr).split(';') if x.strip()]
        if ex:
            e['expressions'] = ex
        rv = {}
        rv.update({'grok_rewrite': str(src.relative_to(GIT)), 'final': '2026-11-18 Grok 「빠른」 대사 그대로(뼈대 첨부, Claude 문장 없음)' if 'grok.md' in src.name else ('2026-11-19 Grok 「빠른」 2차(Gemini 3.1 Pro 검수 반영) 대사 그대로' if 'grok2.md' in src.name else f'2026-11-23 Grok 「빠른」 {RQ.ROUND}차(Gemini 심층 분석 검수 반영) 대사 그대로')})
        WL.update(e['id'], rv)  # 작업 기록은 로컬 worklog 에만(앱·서버 원고에 AI 이름 금지, 11-23)
        e.pop('review', None)
        json.dump(e, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        print('OK', eid, len(turns), '턴')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
