#!/usr/bin/env python3
"""새 회화 여자판(스텔라) — saved/<id>.json(남자판, 검수 끝) → final/<id>_f.md(검수 전 여자판). 사용자 12-03 「여자판도 만들어서」.
  python3 tools/newdlg_female_my.py        # 만들고, 사람이 읽어야 할 줄을 찍는다
학습자 A = 스텔라(စတယ်လာ), 여자 말(ကျွန်မ·ရှင်). 연애 상대 메(မေ)가 나오는 편은 상대를 남자 코코(ကိုကို)로 바꾸고 말(ကျွန်တော်·ခင်ဗျာ)도 뒤집는다.
그 밖의 편(친구 채팅)은 A 의 말만 바꾼다. 손으로 바꾸는 곳은 female_fix.txt: `<id> <줄|e표현> my|ko 옛 => 새`."""
import glob, json, os, re, sys
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ND = os.path.dirname(APP) + '/data/review/newdlg'
M2F = {'ကျွန်တော်': 'ကျွန်မ', 'ကျနော်': 'ကျွန်မ', 'ကျွန်တော့်': 'ကျွန်မ', 'ကျနော့်': 'ကျွန်မ', 'ခင်ဗျာ': 'ရှင်', 'ခင်ဗျ': 'ရှင်', 'ဗျာ': 'ရှင်', 'ဗျ': 'ရှင်', 'ကွာ': 'နော်'}
F2M = {'ကျွန်မ': 'ကျွန်တော်', 'ကျွန်မ့': 'ကျွန်တော့်', 'ရှင်': 'ခင်ဗျာ', 'ရှင့်': 'ခင်ဗျား'}
SWAP = {**M2F, **F2M}
WATCH = re.compile('အစ်ကို|အစ်မ|မောင်|ညီမ|ယောက်ျား|ကောင်မလေး|ကောင်လေး|မိန်းကလေး|သမီး|သား |ချော|လှ |ဆံပင်|ထဘီ|သနပ်ခါး|ရောင်|남자|여자|오빠|형|누나|언니|아들|딸|그녀|예쁘|예뻐|머리|치마|화장|신부|신랑|아가씨|사위|며느리|잘생')
FIX = {}
if os.path.exists(f'{ND}/female_fix.txt'):
    for l in open(f'{ND}/female_fix.txt', encoding='utf-8'):
        if l.strip() and not l.startswith('#'):
            i, n, k, rest = l.rstrip('\n').split(' ', 3); a, b = rest.split(' => '); FIX.setdefault((i, n), []).append((k, a, b))
ko_me = lambda s: re.sub(r'(?<![가-힣])메(?=(?:는|가|를|의|도|야|랑|하고|한테|에게|와|만|,|\.|\?|!|~| |$))', '코코', s)


def conv(i, n, sp, my, ko, romance):
    w = my.replace('အဲလက်စ်', 'စတယ်လာ').split(' ')
    NAME = {'မေ': 'ကိုကို', 'မေ့': 'ကိုကို့'}   # မေ့ = 이름의 소유·목적 꼴(이 묶음에 「잊다」 မေ့ 는 없음 — 확인함)
    if romance == 1:
        w = [NAME.get(SWAP.get(x, x), SWAP.get(x, x)) for x in w]; ko = ko_me(ko)
        if sp == 'B': w = ['ဟာ' if x == 'ဟယ်' else x for x in w]; ko = re.sub(r'^어머', '어', ko)   # ဟယ်(여자 감탄) → ဟာ
    else:
        if sp in ('A', '*A'): w = [M2F.get(x, x) for x in w]
        if romance == 2: w = [NAME.get(x, x) for x in w]; ko = ko_me(ko)
    my = ' '.join(w); ko = ko.replace('알렉스', '스텔라')
    for k, a, b in FIX.get((i, str(n)), []):
        if k == 'my': assert a in my, (i, n, a, my); my = my.replace(a, b)
        else: assert a in ko, (i, n, a, ko); ko = ko.replace(a, b)
    return my, ko


for f in sorted(glob.glob(f'{ND}/saved/n?_??.json')):
    d = json.load(open(f, encoding='utf-8')); i = d['id']
    romance = d['level'] == 'L2' and '메' in d['who']          # 연애 상대가 메 → 코코(남)로, 두 사람 말을 모두 뒤집는다
    named = d['level'] == 'L2' and not romance                # 친구와 메 이야기를 하는 편 → 이름만 코코로, A 의 말만 바꿈
    out = [f"제목 | {d['title']}"]
    for t in d['turns']:
        my, ko = conv(i, t['num'], t['speaker'], t['my'], t['ko'], 1 if romance else 2 if named else 0)
        out.append(f"{t['num']} | {t['speaker']} | {my} | {ko} | 여자판")
        if (WATCH.search(my + ' ' + ko) or (romance and re.search('메', ko))) and '-q' not in sys.argv: print(f"{i}_f {t['num']}{t['speaker']} | {my} | {ko}")
    for k, e in enumerate(d['expr'], 1):
        my, ko = conv(i, f'e{k}', '*A', e['my'], e['ko'], 1 if romance else 2 if named else 0)
        out.append(f"표현 | {my} | {ko} | {e.get('use', '')}")
        if (WATCH.search(my + ' ' + ko)) and '-q' not in sys.argv: print(f"{i}_f e{k} | {my} | {ko}")
    open(f'{ND}/final/{i}_f.md', 'w', encoding='utf-8').write('\n'.join(out) + '\n')
print('여자판', len(glob.glob(f'{ND}/final/*_f.md')), '편')
