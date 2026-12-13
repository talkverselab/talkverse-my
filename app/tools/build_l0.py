#!/usr/bin/env python3
"""L0 「자주 쓰는 문장」 자료 → assets/data/l0_sentences.json (사용자 12-02 — NOTICES 「L0 쓰는 법」·「리뷰 없이 바로 게시」).
  python3 tools/build_l0.py
원고 = <git 루트>/data/review/l0/l0_my_src.txt (한 줄 「묶음|미얀마어|한국어」, # 는 주석). 문장을 고칠 땐 원고를 고치고 다시 돌린다.
- 번호 n(1부터, 묶음 순서대로) = 서버 녹음의 턴 번호(편 `l0`). 문장을 빼거나 순서를 바꾸면 n 이 밀리니 녹음을 다시 올린다 — 새 문장은 묶음 끝에 붙이는 것도 n 이 밀린다(전체를 다시).
- 독음 = tools/rd_my.py. L0 낱말 = 절벽구간 분석(data/review/cliff/cliff_my_dict_20261201.json)의 L0(1~45위).
- 계산본(낱말별 구간·L0 낱말 횟수) = <git 루트>/data/review/l0/l0_my_draft.json"""
import json, os, re, sys, unicodedata
from collections import Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rd_my
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); GIT = os.path.dirname(APP)
ORD = ['대답·맞장구', '알다·모르다', '되다·안 되다', '있다·없다', '가다·오다', '묻기', '하다·끝나다', '부탁', '인사', '고마움·미안함', '좋다·싫다·느낌', '가게·식당']


def N(s):
    return unicodedata.normalize('NFC', s.strip()).replace('့်', '့်')


L = json.load(open(f'{GIT}/data/review/cliff/cliff_my_dict_20261201.json', encoding='utf-8'))
W = L['words']; rank = {N(w[0]): i + 1 for i, w in enumerate(W)}; E = [e for _, e in L['ends']]
lv = lambda r: 'L0' if r <= E[1] else 'L1' if r <= E[2] else 'L2' if r <= E[3] else 'L3' if r <= E[4] else '밖'
rows = [l.rstrip('\n').split('|') for l in open(f'{GIT}/data/review/l0/l0_my_src.txt', encoding='utf-8') if l.strip() and not l.startswith('#')]
assert all(len(r) == 3 for r in rows) and len({r[1] for r in rows}) == len(rows), '칸 수·겹친 문장'
rows.sort(key=lambda r: ORD.index(r[0]))
S, use, alltok, l0tok = [], Counter(), 0, 0
for i, (g, my, ko) in enumerate(rows, 1):
    toks = [N(t) for t in re.sub('[။၊]', ' ', my).split()]; lvs = [lv(rank.get(t, 10 ** 9)) for t in toks]
    top = 'L0' if all(x == 'L0' for x in lvs) else next(x for x in ('밖', 'L3', 'L2', 'L1') if x in lvs)
    for t, x in zip(toks, lvs):
        alltok += 1
        if x == 'L0': use[t] += 1; l0tok += 1
    S.append(dict(n=i, id=f's{i:03d}', group=g, my=N(my), rd=rd_my.read(my), ko=ko, level=top, toks=[[t, x] for t, x in zip(toks, lvs)]))
l0 = [N(w[0]) for w in W[:E[1]]]
# ── 묶음(12문장 이하) · 묶음별 새 단어 · 문법 한 장(사용자 12-03 「지금 바로」 — 베트남어 방식: 새 단어 → 문법 한 장 → 문장 → 카드 → 말하기) ──
# 문법 사항: [열쇠, 꼴, 제목, 설명, 걸리는 낱말]. 설명은 Claude 가 쓴 것(원어민 검수 전). 묶음마다 그 묶음 문장에 나오고 앞 묶음에서 아직 안 다룬 것 3개까지.
POINTS = [
    ['te', 'တယ်', '문장을 끝내는 말', '「~해요 · ~했어요」처럼 평서문을 끝냅니다. 현재와 과거를 가리지 않고 씁니다.', ['တယ်']],
    ['ma_bu', 'မ … ဘူး', '아니라고 말하기', '동사 앞에 မ, 뒤에 ဘူး 를 붙이면 「안 ~해요」가 됩니다. 둘이 짝으로 다닙니다.', ['ဘူး']],
    ['la', 'လား', '네·아니오로 묻기', '문장 끝에 붙여 「~해요?」 하고 묻습니다. 대답은 「네」나 「아니오」입니다.', ['လား']],
    ['le', 'လဲ', '무엇·어디를 묻기', '「뭐 · 어디 · 언제」 같은 묻는 말이 들어간 문장은 လား 가 아니라 လဲ 로 끝냅니다.', ['လဲ']],
    ['pa', 'ပါ', '공손하게', '문장에 넣으면 말이 부드럽고 공손해집니다. 뜻은 바뀌지 않습니다.', ['ပါ']],
    ['me', 'မယ်', '앞으로 할 일', '「~할게요 · ~할 거예요」. 아직 일어나지 않은 일이나 하려는 일을 말합니다.', ['မယ်']],
    ['pi', 'ပြီ', '이제 됐다', '「이미 ~했어요 · 이제 ~해요」. 상태가 바뀌었거나 일이 끝났음을 알립니다.', ['ပြီ']],
    ['ne', 'နေ', '지금 하는 중', '동사 뒤에 붙어 「~하고 있어요」가 됩니다. 혼자 쓰면 「지내다 · 머물다」입니다.', ['နေ']],
    ['chin', 'ချင်', '하고 싶다', '동사 뒤에 붙여 「~하고 싶어요」. 안 하고 싶을 때는 မ … ချင် ဘူး.', ['ချင်']],
    ['ya', 'ရ', '되다 · 해야 하다', '혼자 쓰면 「돼요 · 괜찮아요」, 동사 뒤에 붙으면 「~해야 해요 · ~하게 됐어요」입니다.', ['ရ']],
    ['ne_proh', 'မ … နဲ့', '하지 마세요', '동사 앞에 မ, 뒤에 နဲ့ 를 붙이면 「~하지 마세요」입니다. 명사 뒤의 နဲ့ 는 「~와 · ~로」입니다.', ['နဲ့']],
    ['pe', 'ပေး', '해 주다', '동사 뒤에 붙여 「~해 주세요」. 부탁할 때 가장 많이 씁니다. 혼자 쓰면 「주다」입니다.', ['ပေး']],
    ['ka', 'က', '누가 · 어디에서', '주어 뒤에 붙어 「~이/가」를 또렷이 하거나, 출발하는 곳 「~에서」를 나타냅니다. 자주 빼고 말합니다.', ['က']],
    ['ko', 'ကို', '누구를 · 어디로', '「~을/를 · ~에게 · ~로」. 구어에서는 자주 빼고 말합니다.', ['ကို']],
    ['hma', 'မှာ', '어디에', '장소 뒤에 붙어 「~에 · ~에서」. 있는 곳이나 일이 일어나는 곳을 말합니다.', ['မှာ']],
    ['lo', 'လို့', '~해서 · ~라고', '이유 「~해서」를 말하거나, 들은 말·생각을 옮길 때 「~라고」로 씁니다.', ['လို့']],
    ['naw', 'နော်', '그렇죠?', '문장 끝에 붙여 다정하게 확인하거나 당부합니다. 「~요, 알았죠?」 느낌입니다.', ['နော်']],
    ['thay', 'သေး', '아직', '부정문에 넣어 「아직 안 ~했어요」, 긍정문에서는 「아직 ~해요」.', ['သေး']],
    ['oo', 'ဦး', '좀 더 · 우선', '「더 · 또 · 일단」. 부탁이나 인사에 붙어 말을 부드럽게 합니다.', ['ဦး']],
    ['taw', 'တော့', '이제 · ~는', '「이제 ~해요 · 더는 안 ~해요」처럼 달라진 상황을 말하거나, 앞말을 가볍게 집어 줍니다.', ['တော့']],
    ['laik', 'လိုက်', '얼른 해 버리다', '동사 뒤에 붙어 「(바로) ~해요 · ~해 버려요」. 혼자 쓰면 「따라가다」입니다.', ['လိုက်']],
    ['yin', 'ရင်', '~하면', '앞 문장을 조건으로 만듭니다. 「~하면 ~해요」.', ['ရင်']],
    ['thwa', 'သွား', '가다 · ~해 버리다', '혼자 쓰면 「가다」, 동사 뒤에 붙으면 「~해 버렸어요 · ~하게 됐어요」입니다.', ['သွား']],
    ['hta', 'ထား', '해 두다', '동사 뒤에 붙어 「~해 놓다」. 미리 해 둔 상태가 이어짐을 말합니다.', ['ထား']],
    ['naing', 'နိုင်', '할 수 있다', '동사 뒤에 붙여 「~할 수 있어요」. 못 할 때는 မ … နိုင် ဘူး.', ['နိုင်']],
]
MAXU = 12; units = []; seen_w, seen_p = set(), set()
import itertools
for g, it in itertools.groupby(S, key=lambda s: s['group']):
    it = list(it); k = -(-len(it) // MAXU); size = -(-len(it) // k)
    for j in range(k):
        part = it[j * size:(j + 1) * size]
        if not part: continue
        words = []
        for s in part:
            for t, _ in s['toks']:
                if t in seen_w: continue
                seen_w.add(t); r = rank.get(t)
                words.append({'my': t, 'rd': rd_my.read(t), 'ko': W[r - 1][2] if r else ''})
        gram = []
        for key, form, title, note, toks in POINTS:
            if key in seen_p or len(gram) >= 3: continue
            ex = [s['id'] for s in part if any(t in toks for t, _ in s['toks'])]
            if key == 'ne_proh': ex = [s['id'] for s in part if any(t == 'မ' for t, _ in s['toks']) and any(t == 'နဲ့' for t, _ in s['toks'])]
            if ex: seen_p.add(key); gram.append({'key': key, 'ex': ex[:2]})
        units.append({'n': len(units) + 1, 'title': g + (f' {j + 1}' if k > 1 else ''), 'group': g, 'ids': [s['id'] for s in part], 'words': [w for w in words if w['ko']], 'grammar': gram})
# 동네 지도 장소(ko map_places.json 의 id — 핀 자리는 모든 나라 지도가 같다, 12-13 L0_MAP_GUIDE). 묶음 제목 → 장소
PLACE = {'대답·맞장구 1': 'cafe', '대답·맞장구 2': 'cafe', '알다·모르다 1': 'school', '알다·모르다 2': 'school', '되다·안 되다': 'office', '있다·없다 1': 'home', '있다·없다 2': 'home', '가다·오다 1': 'bus', '가다·오다 2': 'subway', '가다·오다 3': 'bus', '묻기 1': 'school', '묻기 2': 'office', '묻기 3': 'hospital', '하다·끝나다 1': 'office', '하다·끝나다 2': 'office', '부탁 1': 'store', '부탁 2': 'hospital', '인사': 'home', '고마움·미안함': 'park', '좋다·싫다·느낌 1': 'park', '좋다·싫다·느낌 2': 'cafe', '가게·식당 1': 'store', '가게·식당 2': 'restaurant'}
for u in units: u['place'] = PLACE.get(u['title'], '')
assert sum(len(u['ids']) for u in units) == len(S)
print('묶음', len(units), [len(u['ids']) for u in units], '새 단어', sum(len(u['words']) for u in units), '문법', len(seen_p), '/', len(POINTS), '안 쓰인 문법', [p[0] for p in POINTS if p[0] not in seen_p])
json.dump({'_meta': 'L0 자주 쓰는 문장 — tools/build_l0.py 가 만든다(손으로 고치지 말 것). n = 서버 녹음(편 l0)의 턴 번호. units = 12문장 이하 묶음(새 단어·문법 한 장), perDay 는 옛 빌드용.', 'perDay': 20,
           'units': units, 'points': {p[0]: {'form': p[1], 'title': p[2], 'note': p[3]} for p in POINTS if p[0] in seen_p},
           'sentences': [{k: s[k] for k in ('n', 'id', 'group', 'my', 'rd', 'ko')} for s in S]},
          open(f'{APP}/assets/data/l0_sentences.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
json.dump({'_meta': '계산본 — tools/build_l0.py', 'n': len(S), 'l0_total': len(l0), 'l0_used': sum(w in use for w in l0), 'l0_tok_pct': round(l0tok / alltok * 100, 1),
           'l0_words': [[N(w[0]), w[1], w[2], use.get(N(w[0]), 0)] for w in W[:E[1]]], 'sentences': S},
          open(f'{GIT}/data/review/l0/l0_my_draft.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print('문장', len(S), 'L0 낱말', sum(w in use for w in l0), '/', len(l0), 'L0 토큰 %', round(l0tok / alltok * 100, 1))
