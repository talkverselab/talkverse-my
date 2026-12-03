#!/usr/bin/env python3
"""글쓴이 표시(uk 공지 da7bf34e, 사용자 12-03) — 편 파일 `written_by`: c = Claude 밑글 그대로 · cg = Claude 밑글 + 바꿔쓰기 모델 · x = 다른 모델이 쓴 옛 회화 · h = 사람 · ? = 모름.
  python3 tools/written_by_my.py   → 편 파일에 칸을 넣고 ~/talkverse/train/written_by/my.tsv(편 id·구간·줄 수·written_by·앱에 들었는지)
학습자 화면에는 보이지 않는다(앱은 이 칸을 읽지 않음). 새 회화(n*)는 줄 출처(saved 의 src)로: 전부 밑글이면 c, 바꿔쓰기 변형이 한 줄이라도 있으면 cg. 스텔라판(_f)은 알렉스판을 따른다.
옛 150편(r*) = 다른 모델이 쓴 것(x). L0 문장 = Claude(c). 언어감각 예문 = 옛 회화에서 가져온 것(x). 맞춤 회화는 서버에서 만들어져 여기 없음."""
import glob, json, os
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ND = os.path.dirname(APP) + '/data/review/newdlg'
rows = []; cnt = {}
for f in sorted(glob.glob(f'{APP}/assets/data/dialogues/R*/*/*.json')):
    d = json.load(open(f, encoding='utf-8')); i = d['id']
    if i.startswith('n'):
        s = json.load(open(f'{ND}/saved/{i[:5]}.json', encoding='utf-8'))
        w = 'c' if all(t.get('src') == '밑글' for t in s['turns']) else 'cg'
    else:
        w = 'x'
    if d.get('written_by') != w:
        d = {**{k: v for k, v in d.items() if k != 'turns'}, 'written_by': w, 'turns': d['turns']} if 'written_by' not in d else {**d, 'written_by': w}
        open(f, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False, indent=1) + '\n')
    rows.append((i, 'L' + d['region'][1:], len(d['turns']), w, 'y')); cnt[w] = cnt.get(w, 0) + 1
l0 = json.load(open(f'{APP}/assets/data/l0_sentences.json', encoding='utf-8'))
rows.append(('l0', 'L0', len(l0['sentences']), 'c', 'y'))
sc = json.load(open(f'{APP}/assets/data/grammar/sense_course.json', encoding='utf-8'))
rows.append(('sense_course', '-', sum(len(ls.get('lines', ls.get('turns', []))) for lv in sc.get('levels', []) for ls in lv.get('lessons', [])), 'x', 'y'))
out = os.path.expanduser('~/talkverse/train/written_by'); os.makedirs(out, exist_ok=True)
open(f'{out}/my.tsv', 'w', encoding='utf-8').write('id\tlevel\tlines\twritten_by\tin_app\n' + '\n'.join('\t'.join(map(str, r)) for r in rows) + '\n')
print('글쓴이 표시 —', ' · '.join(f'{k} {v}편' for k, v in sorted(cnt.items())), '· L0 문장 c · 언어감각 예문 x')
