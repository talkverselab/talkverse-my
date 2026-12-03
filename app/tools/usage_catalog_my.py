#!/usr/bin/env python3
"""화면 열람 기록의 화면 목록 → tool/usage_catalog.json (USAGE_LOG.md §앱 5, 베트남어 기준 b333a09 · 2026-11-29).
  python3 tools/usage_catalog_my.py [빌드 번호]
화면 ID·tier 는 앱과 같은 기준 — lib/services/usage.dart(ID) · lib/data/entitlement.dart(잠금).
  회화: conv/<편 id>. 무료 = 편 파일에 free 가 붙은 편(L1 절반 · L2·L3 다섯 편씩, 12-03).
  언어감각: sense/<회 id>. 무료 = 내용 있는 급 순서로 freeSenseLevels(curriculum_my.json) 까지.
  자주 쓰는 문장: l0/day<묶음 번호>(12문장 이하 묶음, 12-03). 무료.
  문법: grammar/<스텝 번호>(내용 파일이 있는 스텝만). 무료 = freeSteps 까지.
회화·언어감각이 늘거나 잠금 범위가 바뀌면 다시 내보내고 uk 세션에 알린다(올리기는 uk)."""
import glob, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = f'{R}/assets'
J = lambda p: json.load(open(f'{A}/{p}', encoding='utf-8'))
cur = J('curriculum_my.json')
free_stage = {i for s in cur.get('stages', []) if s.get('free', s['n'] == 1) for i in s['dialogueIds']}
pages = []
add = lambda page, tier, title: pages.append({'page': page, 'tier': tier, 'title': title})
for f in sorted(glob.glob(f'{A}/data/dialogues/R*/*/*.json')):
    e = json.load(open(f, encoding='utf-8'))
    add(f"conv/{e['id']}", 'free' if e.get('free') else 'pro', f"L{e['region'][1:]} {e.get('title', '')}".strip())
fs = cur.get('freeSenseLevels', 1)
levels = [l for l in J('data/grammar/sense_course.json')['levels'] if l.get('lessons')]
for i, lv in enumerate(levels):
    for ls in lv['lessons']:
        add(f"sense/{ls['id']}", 'free' if i < fs else 'pro', f"S{lv['id'][1:]} {ls.get('title', '')}".strip())
for st in J('data/grammar/steps.json')['steps']:
    if os.path.exists(f"{A}/data/{st['file']}"):
        add(f"grammar/{st['step']}", 'free' if st['step'] <= cur.get('freeSteps', 2) else 'pro', st.get('title', ''))
l0 = J('data/l0_sentences.json')
for u in l0['units']:   # 12-03 부터 화면 = 묶음(12문장 이하). ID 는 옛 꼴 l0/day<n> 그대로 — n 이 묶음 번호
    add(f"l0/day{u['n']}", 'free', f"자주 쓰는 문장 {u['n']} {u['title']}")
ok = re.compile(r'^[\w./:#-]{1,120}$', re.A)
bad = [p['page'] for p in pages if not ok.match(p['page'])]
assert not bad, bad
assert len({p['page'] for p in pages}) == len(pages), '겹치는 화면 ID'
out = {'pages': pages}
if len(sys.argv) > 1:
    out = {'build': int(sys.argv[1]), **out}
os.makedirs(f'{R}/tool', exist_ok=True)
json.dump(out, open(f'{R}/tool/usage_catalog.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('화면', len(pages), {t: sum(p['tier'] == t for p in pages) for t in ('free', 'pro')})
