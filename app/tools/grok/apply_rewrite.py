#!/usr/bin/env python3
"""Grok 재작성 답(data/review/rewrite/<편id>_grok.md)을 편 JSON 에 **후보로만** 넣는다(2026-11-09).
  python3 tools/grok/apply_rewrite.py <편id> [...]
- 줄 형식: `번호 화자: 미얀마어 / 한글 독음 / 한국어 / 바꾼 이유 / 감정:<감정>` (+ 끝 `추천 표현:`)
- 결과: 편 JSON `review.grok_rewrite` = 답 파일 경로, `review.grok_rewrite_turns` = [{num, speaker, my, rd, ko, why, emotion}],
  `review.grok_expressions` = 추천 표현 줄. 본문 turns(my/rd/ko)는 **건드리지 않는다** — Claude 가 GROK_PROMPT_GUIDE §2 대로 리뷰해 확정.
- 턴 수·화자 순서가 초안과 다르면 경고만 출력."""
import glob, json, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1])); import worklog as WL  # noqa: E402 — 작업 기록은 로컬에만

HERE = Path(__file__).resolve().parent
APP = HERE.parents[1]; GIT = APP.parent
ALIAS = {'curious': 'neutral'}  # 감정 표에 없는 Grok 감정 → 가까운 표 값(2026-11-19, 형식 맞춤)
EMO = set('neutral polite stiff cheerful amused teasing excited surprised shout tsukkomi annoyed sad worried flustered shy gentle'.split())
LINE = re.compile(r'^\s*\**\s*(\d+)\s*\**\s*([ABC])\s*\**\s*[:：]\s*(.+)$')


def parse(txt):
    turns, expr, in_expr = [], [], False
    for raw in txt.splitlines():
        l = raw.strip().strip('`')
        if not l or l.startswith('<!--'):
            continue
        if re.match(r'^\**\s*추천 표현', l):
            in_expr = True
            rest = re.sub(r'^\**\s*추천 표현\s*\**\s*[:：]?\s*', '', l)
            if rest: expr.append(rest)
            continue
        m = LINE.match(l)
        if m and not in_expr:
            parts = [x.strip() for x in m.group(3).split(' / ')]
            emo = None
            if parts and re.match(r'^(감정|emotion)\s*[:：]', parts[-1], re.I):
                emo = re.sub(r'^(감정|emotion)\s*[:：]\s*', '', parts.pop(), flags=re.I).strip().lower()
                emo = ALIAS.get(emo, emo)
            elif parts and parts[-1].lower() in EMO:
                emo = parts.pop().lower()
            while len(parts) < 4: parts.append('')
            turns.append({'num': int(m.group(1)), 'speaker': m.group(2), 'my': parts[0], 'rd': parts[1], 'ko': parts[2],
                          'why': ' / '.join(parts[3:]), 'emotion': emo if emo in EMO else None})
        elif in_expr:
            expr.append(re.sub(r'^[-*\d.)\s]+', '', l))
    return turns, expr


def main():
    for eid in sys.argv[1:]:
        p = glob.glob(f'{APP}/assets/data/dialogues/R*/*/{eid}.json')[0]
        src = GIT / f'data/review/rewrite/{eid}_grok.md'
        e = json.load(open(p, encoding='utf-8'))
        turns, expr = parse(src.read_text(encoding='utf-8'))
        rv = {}
        rv.update({'grok_rewrite': str(src.relative_to(GIT)), 'grok_rewrite_turns': turns, 'grok_expressions': expr})
        WL.update(e['id'], rv)  # 작업 기록은 로컬 worklog 에만(앱·서버 원고에 AI 이름 금지, 11-23)
        e.pop('review', None)
        json.dump(e, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        warn = []
        if len(turns) != len(e['turns']): warn.append(f'턴 수 {len(turns)} ≠ 초안 {len(e["turns"])}')
        if [t['speaker'] for t in turns] != [t['speaker'] for t in e['turns']][:len(turns)]: warn.append('화자 순서 다름')
        if any(not t['emotion'] for t in turns): warn.append('감정 없는 턴 %d' % sum(not t['emotion'] for t in turns))
        print(eid, len(turns), '턴 후보', '·'.join(warn) or 'ok')


if __name__ == '__main__':
    main()
