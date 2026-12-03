#!/usr/bin/env python3
"""새 회화 Gemini 검수(소수언어는 저장 전에 반드시 — uk 공지 12-03).
  python3 tools/newdlg_grev_my.py prompts   # final/<id>.md 중 아직 검수 답(graw/<id>.md)이 없는 편 → gprompts/<id>.txt + list_grev.tsv
  python3 tools/newdlg_grev_my.py apply     # graw/<id>.md 의 「고침」을 반영 → saved/<id>.json {id, level, title, who, turns:[{num, speaker, my, ko, src, gfix}], expr, gemini:[지적]}
보내기: GEMINI_FREEFORM=1 GEMINI_MINLINES=1 GEMINI_CDP_PORT=9245 /usr/bin/python3 tools/grok/gemini_batch.py ../data/review/newdlg/list_grev.tsv -j 1 --gap 60"""
import glob, json, os, sys
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ND = os.path.dirname(APP) + '/data/review/newdlg'
PLAN = {e['id']: (lv[:2], e) for lv, es in json.load(open(f'{ND}/plan.json', encoding='utf-8')).items() for e in es}
T = open(f'{APP}/tools/prompts/newdlg_gemini_review.md', encoding='utf-8').read()


def who(i):
    """상대 소개 — 여자판(_f)의 L2 연애 편은 상대가 코코(남)"""
    w = PLAN[i[:5]][1]['who']
    return (w.replace('메(မေ, 20대 여)', '코코(ကိုကို, 20대 남 — ကျွန်တော်·ခင်ဗျာ 를 씀)').replace('메(မေ)', '코코(ကိုကို, 20대 남 — ကျွန်တော်·ခင်ဗျာ 를 씀)') if i.endswith('_f') and i.startswith('n2') else w)


def final(i):
    title, turns, expr = '', [], []
    for l in open(f'{ND}/final/{i}.md', encoding='utf-8'):
        c = [x.strip() for x in l.strip().split('|')]
        if c[0] == '제목': title = c[1]
        elif c[0] == '표현': expr.append(dict(my=c[1], ko=c[2], use=c[3]))
        elif c[0].isdigit(): turns.append(dict(num=int(c[0]), speaker=c[1], my=c[2], ko=c[3], src=c[4]))
    return title, turns, expr


ids = sorted(os.path.basename(f)[:-3] for f in glob.glob(f'{ND}/final/*.md'))
if sys.argv[1] == 'prompts':
    os.makedirs(f'{ND}/gprompts', exist_ok=True); os.makedirs(f'{ND}/graw', exist_ok=True); lst = []
    for i in ids:
        if os.path.exists(f'{ND}/graw/{i}.md'): continue
        title, turns, expr = final(i)
        body = '\n'.join(f"{t['num']} | {t['speaker']} | {t['my']} | {t['ko']}" for t in turns) + '\n' + '\n'.join(f"표현 {k + 1} | {e['my']} | {e['ko']}" for k, e in enumerate(expr))
        open(f'{ND}/gprompts/{i}.txt', 'w', encoding='utf-8').write((T.replace('A = 알렉스(미얀마어를 배우는 외국인 남자)', 'A = 스텔라(미얀마어를 배우는 외국인 여자 — ကျွန်မ·ရှင် 을 씀)') if i.endswith('_f') else T).replace('__ID__', i).replace('__WHO__', who(i)).replace('__BODY__', body))
        lst.append(f'../data/review/newdlg/gprompts/{i}.txt\t../data/review/newdlg/graw/{i}.md')
    open(f'{ND}/list_grev.tsv', 'w').write('\n'.join(lst) + ('\n' if lst else '')); print('검수 보낼 편', len(lst))
else:
    os.makedirs(f'{ND}/saved', exist_ok=True); n = fx = same = rej = 0; tag = {}
    REJ = {tuple(l.split()[:2]) for l in open(f'{ND}/greject.txt', encoding='utf-8') if l.strip() and not l.startswith('#')} if os.path.exists(f'{ND}/greject.txt') else set()   # Claude 가 받아들이지 않은 지적: `<id> <줄 번호|e표현 번호> 까닭`
    for i in ids:
        if not os.path.exists(f'{ND}/graw/{i}.md'): continue
        title, turns, expr = final(i); notes = []; by = {t['num']: t for t in turns}; ok = False
        for l in open(f'{ND}/graw/{i}.md', encoding='utf-8'):
            c = [x.strip() for x in l.strip().strip('|').split('|')]
            if c[0] == '문제없음': ok = True
            elif c[0] == '고침' and len(c) >= 4 and c[1].isdigit() and int(c[1]) in by:
                t = by[int(c[1])]
                if c[2] == t['my']: same += 1; notes.append(dict(num=t['num'], why=c[3], applied=False, note='고친 문장이 원문과 같음')); continue
                if (i, c[1]) in REJ: rej += 1; notes.append(dict(num=t['num'], new=c[2], why=c[3], applied=False, note='Claude 가 받아들이지 않음')); continue
                notes.append(dict(num=t['num'], old=t['my'], new=c[2], why=c[3], applied=True)); t['my'] = c[2]; t['gfix'] = c[3]
            elif c[0] == '표현고침' and len(c) >= 4 and c[1].replace('표현', '').strip().isdigit() and 0 < int(c[1].replace('표현', '')) <= len(expr):
                k = int(c[1].replace('표현', '')); e = expr[k - 1]
                if c[2] == e['my'] or (i, f'e{k}') in REJ: same += 1; notes.append(dict(expr=k, new=c[2], why=c[3], applied=False)); continue
                notes.append(dict(expr=k, old=e['my'], new=c[2], why=c[3], applied=True)); e['my'] = c[2]
        if not ok and not notes: print(i, '답을 읽지 못함 — graw 확인'); continue
        lv, e = PLAN[i[:5]]; e = dict(e, who=who(i))
        json.dump(dict(id=i, level=lv, title=title, situation=e['situation'], who=e['who'], turns=turns, expr=expr, gemini=notes, status='saved'),
                  open(f'{ND}/saved/{i}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        n += 1; fx += sum(x['applied'] for x in notes)
        for t in turns: tag[t['src']] = tag.get(t['src'], 0) + 1
    print('저장', n, '편 · Gemini 지적 반영', fx, '· 고친 문장이 같아 넘김', same, '· 받아들이지 않음', rej, '· 줄 출처', tag)
