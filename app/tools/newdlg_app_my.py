#!/usr/bin/env python3
"""새 회화(검수 끝 saved/) → 앱 편 파일. 사용자 12-03 「지금 넣음(여자판도 만들어서)」.
  python3 tools/newdlg_app_my.py     # saved/<id>.json(알렉스판 gender m) · saved/<id>_f.json(스텔라판 gender f) → assets/data/dialogues/R<1|2>/<주제>/<id>.json
그 뒤: python3 tools/add_lemmas.py assets/data/dialogues/R1 assets/data/dialogues/R2 → tools/tts/make_plans.py → 음성 → script_publish.
앱은 프로필 성별에 맞는 판만 보여 준다(`Dialogue.gender`). 무료 = L1 앞 절반(n1_01~10), L2 는 이용권."""
import glob, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rd_my
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ND = os.path.dirname(APP) + '/data/review/newdlg'
NAME = {'စုစု': 'စုစု', '수수': 'စုစု', '메': 'မေ', '코코': 'ကိုကို', '조': 'ဇော်'}
EMO = [('!', 'cheerful'), ('ㅋ', 'cheerful'), ('하하', 'cheerful'), ('...', 'shy')]
n = 0
for f in sorted(glob.glob(f'{ND}/saved/n?_??*.json')):
    d = json.load(open(f, encoding='utf-8')); i = d['id']; fem = i.endswith('_f'); lv = d['level']
    m = re.search('(수수|메|코코|조)\\(', d['who']); b = NAME[m.group(1)]
    island = 'love' if lv == 'L2' and ('메(' in d['who'] and '친구' not in d['who'] or '코코(' in d['who'] and fem and '친구' not in d['who']) else 'friends'
    chat = bool(re.search('채팅|문자|메시지|톡|SNS|댓글|답장', d['situation']))   # 메신저 편만 말풍선
    turns = []
    for t in d['turns']:
        emo = next((e for k, e in EMO if k in t['ko']), 'neutral')
        turns.append(dict(num=t['num'], speaker=t['speaker'], my=t['my'], rd=rd_my.read(t['my']), ko=t['ko'], note=None, tags=[], new=[], **(dict(ui='bubble', at=f'{20 + (len(turns) // 60)}:{10 + len(turns):02d}') if chat else {}), emotion=emo))
    ep = dict(id=i, region='R' + lv[1], free=lv == 'L1' and int(i[3:5]) <= 10, island=island, kind='chat' if chat else ('short' if lv == 'L1' else 'long'), title=d['title'], emoji='💬',
              scene=d['situation'].replace('알렉스', '스텔라') if fem else d['situation'], speakers={'A': 'စတယ်လာ' if fem else 'အဲလက်စ်', 'B': b}, gender='f' if fem else 'm',
              register='casual' if any(x in ' '.join(t['my'] for t in d['turns']).split(' ') for x in ('ငါ', 'နင်', 'မင်း')) else 'polite', twist=None, twist_type='', flags=[],
              variant='my_MM', status='reviewed', turns=turns, purpose=[], domain=[island],
              expressions=[e['my'] for e in d['expr']], expr=[dict(my=e['my'], rd=rd_my.read(e['my']), ko=e['ko'], use=e.get('use', '')) for e in d['expr']], goal='')
    out = f"{APP}/assets/data/dialogues/R{lv[1]}/{island}/{i}.json"
    json.dump(ep, open(out, 'w', encoding='utf-8'), ensure_ascii=False, indent=1); n += 1
print('앱 편 파일', n)
