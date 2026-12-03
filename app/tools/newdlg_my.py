#!/usr/bin/env python3
"""새 회화(L1 20편×8턴 짧은 채팅 · L2 30편×12턴 연애 위주). **남자판·여자판 두 벌**(사용자 12-02): Gemini 가 남자 학습자판(알렉스)을 쓰면 Claude 가 검수하고 여자판(스텔라 စတယ်လာ)으로 바꿔 `<id>_f.json` 으로 따로 둔다 — — Gemini 가 쓰고 Claude 가 검수(사용자 2026-12-02 「새 회화는 제미나이가 쓰도록 하고 니가 검수해」).
  python3 tools/newdlg_my.py prompts L1|L2 [all]   # 요청문(12-03 새로 씀 — 따라 말하기 연습용 구성). all = 받은 편·예비 편까지. 아직 통과하지 못한 편의 요청문을 <git>/data/review/newdlg/prompts/ 에 쓰고 목록(list_<레벨>.tsv)을 낸다
  python3 tools/newdlg_my.py check  L1|L2      # raw/<id>.md(Gemini 답)를 읽어 편 JSON(<git>/data/review/newdlg/<id>.json)으로 바꾸고 낱말 기준을 잰다
기준: 턴 수 · 남자판에 여자 말 없음 · 이름 자리표 없음. 낱말 폭(레벨 낱말 비율·밖 낱말)은 참고 값일 뿐 통과 조건이 아니다 — 자연스러움이 먼저(사용자 12-02). 자연스러움은 Claude 가 읽고 판단해 고칠 줄을 Gemini 에 다시 보낸다.
낱말 구간 = data/review/cliff/cliff_my_dict_20261201.json. 앱에는 아직 넣지 않는다(화면 변경은 uk 공지 뒤)."""
import json, os, re, sys, unicodedata
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rd_my, check_dialogues as CD
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = os.path.dirname(APP) + '/data/review'; ND = G + '/newdlg'
N = lambda s: unicodedata.normalize('NFC', s.strip()).replace('့်', '့်')
L = json.load(open(f'{G}/cliff/cliff_my_dict_20261201.json', encoding='utf-8')); W = L['words']; rank = {N(w[0]): i + 1 for i, w in enumerate(W)}
E = [e for _, e in L['ends']]; END = {'L1': E[2], 'L2': E[3]}; START = {'L1': E[1] + 1, 'L2': E[2] + 1}
NAMES = {N(x) for x in CD.NAMES} | {N('စတယ်လာ')}; KNOWN = set(rank); CD.NAMES = set()
TURNS = {'L1': 8, 'L2': 12}
PLAN = json.load(open(f'{ND}/plan.json', encoding='utf-8'))        # {L1:[{id,who,place,situation}], L2:[…]}


def toks(my):
    out = []
    for t in re.sub('[။၊…?!,."“”]', ' ', my).split():
        t = N(t)
        if t in NAMES: continue
        if t in rank: out.append((t, rank[t])); continue
        s = CD.segment(t, KNOWN)
        out += [(p, rank.get(p, 10 ** 9)) for p in s] if s else [(t, 10 ** 9)]
    return out


def load(i):
    p = f'{ND}/{i}.json'
    return json.load(open(p, encoding='utf-8')) if os.path.exists(p) else None


def met(level):
    """L0 문장 + 이미 통과한 새 회화(그 레벨까지)에서 만난 낱말 순위."""
    r = {rank.get(N(t), 0) for s in json.load(open(f'{G}/l0/l0_my_draft.json', encoding='utf-8'))['sentences'] for t, _ in s['toks']}
    for lv in ('L1', 'L2')[:('L1', 'L2').index(level) + 1]:
        for e in PLAN[lv]:
            d = load(e['id'])
            if d and d.get('pass'): r |= {k for t in d['turns'] for _, k in toks(t['my'])}
    return r


# 요청문 — 12-03 처음부터 새로 씀(사용자 지시, 전자책 세션 전달: 섀도잉 책의 구성·방식을 기준으로. 옛 요청문은 지움).
# 기준으로 삼은 구성: 하루 한 장면(작은 이야기가 있는 생활 대화) → 듣기 → 읽기(핵심 표현 풀이 + 자연스러운 번역) → 보고 따라 말하기 → 안 보고 따라 말하기 → 녹음.
# 그래서 요청문이 요구하는 것: ① 장면 하나에 작은 이야기 ② 한 숨에 따라 말할 수 있는 입말 ③ 통째로 외울 핵심 표현 ④ 뜻이 통하는 번역.
FORM = {
    'L1': dict(n=8, key=4, scene='짧은 채팅이나 짧은 만남(메신저·언어교류 앱·친구 문자·가게·길)', line='한 턴은 한 문장, 길어도 두 문장. 한 숨에 따라 말할 수 있는 길이'),
    'L2': dict(n=12, key=6, scene='연애·썸 위주의 채팅이나 만나서 하는 대화(수위 12세 이용가)', line='한 턴은 한두 문장. 긴 턴과 아주 짧은 맞장구가 섞이게'),
}
RULES = """[말투 규칙 — 미얀마어]
- 양곤 입말. 교과서체·문어체(သည်·၏)·번역투를 쓰지 않습니다.
- 이 편은 남자 학습자판입니다(여자판은 따로 만듭니다). A(알렉스)는 남자 화자의 말: 정중할 때 ကျွန်တော်·ခင်ဗျာ·ဗျ, 친구 사이면 ငါ·မင်း. B 는 자기 성별에 맞게(여자면 ကျွန်မ·ရှင်).
- 한 편 안에서 말 높이를 섞지 않습니다 — 처음 만난 사이면 끝까지 정중하게(ပါ), 친구면 끝까지 편하게. နင် 은 아주 친한 사이에만.
- 낱말 사이는 띄어 씁니다(조사·문말 표지도 띄움, 예: မ သိ ဘူး။ / ဘာ လုပ် နေ လဲ။). 문장 끝은 ။ , 묻는 말도 ။ 로 끝냅니다.
- 미얀마 글자만 씁니다(다른 나라 글자·로마자 섞지 않음).
[이름·배경]
- 학습자 이름은 항상 알렉스(အဲလက်စ်). 상대는 아래 적은 이름. 그 밖의 사람이 나오면 흔한 미얀마 이름을 직접 정합니다. 이름 자리표({name}·[이름]·○○)를 쓰지 않습니다.
- 학습자의 출신 나라를 정하지 않습니다(출신을 말하는 문장·한국 이름 없음).
- 모르는 사람과 만나는 곳은 언어교류 앱입니다(랜덤 채팅방·데이팅 앱 없음).
- 출처·작품·실존 상표 이름을 쓰지 않습니다."""


def prompt_of(level, e):
    f = FORM[level]; n = f['n']
    return f"""[my-{e["id"]}] 따라 말하기(섀도잉) 연습용 미얀마어 회화 한 편. 충분히 꼼꼼하게 써 주세요.
당신은 양곤에서 나고 자란 방송 작가입니다. 학습자는 이 대화를 ① 글 없이 듣고 ② 글과 뜻을 읽고 ③ 글을 보며 성우와 동시에 따라 말하고 ④ 글 없이 따라 말하고 ⑤ 자기 목소리를 녹음해 견줍니다. 그러니 **귀로 들어도 장면이 그려지고, 입으로 따라 하기 좋은 대화**여야 합니다.

[이 편]
- 레벨 {level}: {f['scene']}.
- 장면: {e["situation"]}
- 인물: A = 알렉스(အဲလက်စ်, 미얀마어를 배우는 외국인 남자), B = {e["who"]}. A 와 B 가 번갈아 말하고 정확히 {n}턴.

[쓰는 법]
1. **작은 이야기가 있어야 합니다.** 인사만 주고받다 끝나지 않게: 첫 두 턴 안에 무슨 일인지 드러나고, 가운데에서 한 번 어긋나거나 뜻밖의 말이 나오고, 마지막 턴은 웃음이나 여운으로 끝납니다. 두 사람의 성격이 말에서 보이게(예: 한쪽은 급하고 한쪽은 느긋함).
2. **입말 그대로.** 양곤 사람이 이 장면에서 실제로 하는 말이어야 합니다. 맞장구·감탄·말끝(နော်·လေ·ပေါ့·ကွာ 같은 것)을 살리고, 묻고 답하기만 되풀이하지 않습니다. 채팅 장면이어도 소리 내어 말할 수 있는 문장으로 씁니다.
3. **따라 말하기 좋은 길이.** {f['line']}. 설명하는 긴 문장, 나열하는 문장은 쓰지 않습니다.
4. **핵심 표현 {f['key']}개.** 미얀마 사람이 날마다 쓰는 굳은 표현(통째로 외워 두면 다른 자리에서도 그대로 쓰는 말)을 {f['key']}개 대화에 넣고, 대화 뒤에 따로 적습니다. 낱말 하나가 아니라 두 낱말 이상으로 된 말이어야 하고, 대화에 나온 꼴 그대로 적습니다.
5. **번역은 뜻이 통하는 한국어 입말로.** 낱말을 하나씩 옮기지 말고 한국 사람이 그 자리에서 할 말로. 말 높이(존댓말·반말)를 미얀마어와 맞춥니다.
6. 자연스러움이 가장 중요합니다. 낱말은 쉬운 일상 낱말로 — 어려운 낱말·드문 낱말·글에서만 쓰는 낱말은 피합니다.

{RULES}

답은 아래 형식 **그대로**(설명·머리말 없이, 굵은 글씨 표시 없이):
제목 | (한국어 제목 14자 이내)
1 | B | 미얀마어 | 한국어
2 | A | 미얀마어 | 한국어
… {n}번까지
표현 | 미얀마어 표현 | 한국어 뜻 | 언제 쓰는 말인지 한 줄(한국어)
… 표현 {f['key']}줄
"""


def prompts(level, *opt):
    """요청문을 <git>/data/review/newdlg/prompts/<id>.txt 에 쓴다(한 편에 한 요청문). 기본은 아직 통과하지 못한 편만, `all` 을 붙이면 이미 받은 편과 예비 편(L2_spare)까지 전부."""
    al = 'all' in opt
    eps = PLAN[level] + (PLAN.get(level + '_spare', []) if al else []); lst = []
    os.makedirs(f'{ND}/prompts', exist_ok=True)
    for e in eps:
        d = load(e['id'])
        if d and d.get('pass') and not al: continue
        open(f'{ND}/prompts/{e["id"]}.txt', 'w', encoding='utf-8').write(prompt_of(level, e))
        lst.append(f'../data/review/newdlg/prompts/{e["id"]}.txt\t../data/review/newdlg/raw/{e["id"]}.md')
    open(f'{ND}/list_{level}.tsv', 'w').write('\n'.join(lst) + ('\n' if lst else '')); print(level, '요청문', len(lst), '편')


def check(level):
    ok = 0
    for e in PLAN[level]:
        raw = f'{ND}/raw/{e["id"]}.md'
        if not os.path.exists(raw): continue
        old = load(e['id'])
        if old and old.get('pass') and os.path.getmtime(f'{ND}/{e["id"]}.json') >= os.path.getmtime(raw): ok += 1; continue
        title, turns, expr = '', [], []
        for l in open(raw, encoding='utf-8'):
            c = [x.strip() for x in l.strip().strip('|').split('|')]
            if len(c) >= 2 and c[0] == '제목': title = c[1]
            elif len(c) >= 3 and c[0] == '표현': expr.append(dict(my=N(c[1]), ko=c[2], use=c[3] if len(c) > 3 else ''))
            elif len(c) >= 4 and c[0].isdigit() and c[1] in ('A', 'B'): turns.append(dict(num=int(c[0]), speaker=c[1], my=N(c[2]), rd=rd_my.read(c[2]), ko=c[3]))
        T = [x for t in turns for x in toks(t['my'])]; why = []
        if len(turns) != TURNS[level]: why.append(f'턴 수가 {len(turns)}입니다({TURNS[level]}턴이어야 함).')
        cov = round(100 * sum(r <= END[level] for _, r in T) / max(len(T), 1), 1); out = sorted({w for w, r in T if r > END[level]})
        # 낱말 폭은 통과 조건이 아니다(사용자 12-02 「레벨별 낱말폭을 벗어나는건 괜찮아 자연스러움이 더 중요해」) — cov·out 은 참고 값으로만 남긴다
        if any(re.search(r'\{|\}|\[이름|○○|name', t['my'] + t['ko']) for t in turns): why.append('이름 자리표가 남아 있습니다 — 이름을 직접 정해 쓰세요.')
        for t in turns:   # 남자판: A 가 여자 말(ကျွန်မ·ရှင်)을 쓰면 안 된다
            if t['speaker'] == 'A' and re.search(r'ကျွန်မ|(^| )ရှင်( |။|$)', t['my']): why.append(f'{t["num"]}번 A(남자) 대사에 여자 화자의 말이 있습니다.'); break
        new = sorted({w for w, r in T if START[level] <= r <= END[level]})
        d = dict(id=e['id'], level=level, title=title, situation=e['situation'], speakers={'A': 'အဲလက်စ်', 'B': e['who']}, turns=turns, expr=expr, cov=cov, out=out, zone_words=new, **{'pass': not why}, why=' '.join(why), writer='Gemini', status='draft')
        json.dump(d, open(f'{ND}/{e["id"]}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        ok += not why; print(e['id'], '통과' if not why else '걸림', cov, len(out), len(new), title, '|', ' '.join(why)[:120])
    m = met(level); z = range(START[level], END[level] + 1)
    print(level, '통과', ok, '/', len(PLAN[level]), '· 그 레벨 낱말 만남', sum(k in m for k in z), '/', len(z))


F_TOK = {'ကျွန်တော်': 'ကျွန်မ', 'ကျနော်': 'ကျွန်မ', 'ကျွန်တော့်': 'ကျွန်မ', 'ကျနော့်': 'ကျွန်မ', 'ခင်ဗျာ': 'ရှင်', 'ခင်ဗျ': 'ရှင်', 'ဗျာ': 'ရှင်', 'ဗျ': 'ရှင်', 'ခင်ဗျား': 'ရှင်', 'ကွာ': 'နော်'}   # ကွာ(남자끼리 쓰는 끝말) → နော် — Claude 판단, 원어민 확인 전   # A(학습자)가 하는 말: 남자 화자 → 여자 화자
F_ADDR = {'အစ်ကို': 'အစ်မ', 'ကိုအဲလက်စ်': 'မစတယ်လာ', 'မောင်လေး': 'ညီမလေး', 'ညီလေး': 'ညီမလေး'}                # 남이 학습자를 부르는 말
F_WATCH = re.compile('အစ်ကို|ကို အဲလက်စ်|မောင်|ညီ|ယောက်ျား|ကောင်လေး|သား|အဖေ|ဦး|남자|오빠|형|아들|그는|남친')   # 사람이 봐야 하는 줄


# 여자판에서 손으로 바꾸는 곳(Claude 가 「살펴볼 줄」을 읽고 정함): {남자판 id: [(화자 또는 '*', 미얀마어 옛→새 또는 None, 한국어 옛→새 또는 None)]}
F_FIX = {
    'n1_13': [('*', None, ('우리 형', '우리 오빠')), ('*', None, ('아빠, 엄마, 형,', '아빠, 엄마, 오빠,')), ('*', None, ('큰형들은', '오빠들은'))],   # 학습자의 အစ်ကို = 여자에겐 오빠(미얀마어는 같은 낱말)
    'n1_16': [('B', ('ဟေ့ ရောင်', 'ဟေ့'), None)],                                                                       # ရောင် = 남자끼리 부르는 말
}


def female(level):
    """남자판(<id>.json, 통과·검수 끝난 편) → 여자판 <id>_f.json. 학습자 이름 스텔라(စတယ်လာ), A 의 남자 말을 여자 말로. 바뀐 줄·살펴볼 줄을 찍는다(Claude 가 읽고 확인)."""
    for e in PLAN[level]:
        d = load(e['id'])
        if not d or not d.get('pass'): continue
        f = json.loads(json.dumps(d)); f['id'] = e['id'] + '_f'; f['gender'] = 'f'; f['speakers']['A'] = 'စတယ်လာ'; f['writer'] = 'Gemini(남자판) → Claude(여자판)'
        for t, o in zip(f['turns'], d['turns']):
            w = t['my'].replace('အဲလက်စ်', 'စတယ်လာ').split(' ')
            w = [F_TOK.get(x, x) if t['speaker'] == 'A' else x for x in w]   # 남이 학습자를 부르는 말(အစ်ကို 등)은 자동으로 바꾸지 않는다 — 「내 오빠」 같은 제3자일 수 있어 Claude 가 읽고 고친다(F_ADDR 는 참고표)
            t['my'] = N(' '.join(w)); t['ko'] = t['ko'].replace('알렉스', '스텔라')
            for sp, m, k in F_FIX.get(e['id'], []):
                if sp in ('*', t['speaker']):
                    if m: t['my'] = t['my'].replace(*m)
                    if k: t['ko'] = t['ko'].replace(*k)
            t['rd'] = rd_my.read(t['my'])
            if t['my'] != o['my'].replace('အဲလက်စ်', 'စတယ်လာ'): print(f"{f['id']}#{t['num']}{t['speaker']} 바뀜: {o['my']} → {t['my']}")
            if F_WATCH.search(t['my'] + t['ko']): print(f"{f['id']}#{t['num']}{t['speaker']} 살펴볼 줄: {t['my']} | {t['ko']}")
        json.dump(f, open(f'{ND}/{f["id"]}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print(level, '여자판', sum(1 for e in PLAN[level] if os.path.exists(f'{ND}/{e["id"]}_f.json')))


def fix(level, notes_file):
    """Claude 검수 메모(<git>/data/review/newdlg/<notes_file> {id: 고칠 점})를 붙여 한 편씩 다시 쓰게 하는 요청문. 옛 답은 raw/<id>_v2.md 로."""
    notes = json.load(open(f'{ND}/{notes_file}', encoding='utf-8')); refine(level, *notes.keys(), _notes=notes)


def refine(level, *ids, _notes=None):
    """낱말을 묶어 둔 옛 요청문으로 받은 편을 「자연스럽게 다듬어 달라」고 다시 보낼 요청문(한 편씩). 옛 답은 raw/<id>_v1.md 로 남긴다."""
    lst = []
    for e in PLAN[level]:
        if ids and e['id'] not in ids: continue
        d = load(e['id']); raw = f'{ND}/raw/{e["id"]}.md'
        if not d: continue
        bak = raw.replace('.md', '_v2.md' if _notes else '_v1.md')
        if not os.path.exists(bak): os.rename(raw, bak)
        n = TURNS[level]; draft = '\n'.join(f'{t["num"]} | {t["speaker"]} | {t["my"]} | {t["ko"]}' for t in d['turns'])
        txt = f'''[my-{e["id"]}-다듬기] 한국인 학습자용 미얀마어 회화 한 편 다듬기 — 양곤 구어. 충분히 꼼꼼하게 봐 주세요.
당신은 양곤 토박이 작가입니다. 아래 초안은 쉬운 낱말만 쓰도록 묶어 놓고 쓴 것이라 어색한 곳이 있습니다. **양곤 사람이 실제로 주고받을 법한 자연스러운 대화로 다시 써 주세요.** 낱말 제한은 이제 없습니다(어렵고 드문 낱말만 피하세요). 이미 자연스러운 줄은 그대로 두어도 됩니다.
- 상황: {e["situation"]}
- 인물: A = 알렉스(အဲလက်စ်, 미얀마어를 배우는 외국인 **남자** 학습자), B = {e["who"]}. A 와 B 가 번갈아 정확히 {n}턴. {"짧은 채팅이라 한 턴은 1~2문장." if level == "L1" else "연애·썸 위주, 한 턴은 1~2문장, 설레는 한 줄이 한 번은 나오게(12세 이용가)."}
- 남자 학습자판입니다: A 는 남자 화자의 말(정중할 때 ကျွန်တော်·ခင်ဗျာ, 친구 사이면 ငါ·မင်း). B 는 자기 성별에 맞게. **한 편 안에서 말투를 섞지 마세요** — 처음 만난 사이면 끝까지 정중하게, 친구면 끝까지 편하게. 낮춤말 နင် 은 아주 친한 사이에만.
- 학습자의 출신 나라를 정하지 않습니다(「한국에서 왔어요」 같은 말 금지). 이름 자리표 금지 — 이름은 알렉스와 위에 적은 상대 이름.
- 「랜덤 채팅방」·데이팅 앱 금지(모르는 사람과 만나는 곳은 언어교류 앱). 출처·작품·실존 상표 이름 금지.
- 낱말 사이는 띄어 씁니다(조사·문말 표지도 띄움). 문장 끝은 ။ 교과서체·문어체·번역투 금지. 한국어 뜻은 미얀마어 말투와 같게(정중하면 존댓말, 친구면 반말).
답은 아래 형식 **그대로**(설명·머리말 없이):
제목 | (한국어 제목 14자 이내)
1 | B | 미얀마어 | 한국어
… {n}번까지

{('검수에서 나온 고칠 점(꼭 반영): ' + _notes[e['id']] + chr(10) + chr(10)) if _notes else ''}초안:
{draft}
'''
        open(f'{ND}/prompts/{e["id"]}_refine.txt', 'w', encoding='utf-8').write(txt); lst.append(f'../data/review/newdlg/prompts/{e["id"]}_refine.txt\t../data/review/newdlg/raw/{e["id"]}.md')
    open(f'{ND}/list_refine_{level}.tsv', 'w').write('\n'.join(lst) + '\n'); print(level, '다듬기 보낼 편', len(lst))


def merge(*_):
    """남자판·여자판을 편 id 아래 한 묶음으로 — <git>/data/review/newdlg/newdlg_all.json {편: [{id, level, title, situation, m:{speakers,turns}, f:{speakers,turns}, diff:[여자판에서 달라진 턴 번호]}]}. 앱에 넣을 때 이 파일에서 남·여 자산을 만든다."""
    out = []
    for lv in ('L1', 'L2'):
        for e in PLAN[lv]:
            m, f = load(e['id']), load(e['id'] + '_f')
            if not m or not f: continue
            pick = lambda d: {'speakers': d['speakers'], 'turns': [{k: t[k] for k in ('num', 'speaker', 'my', 'rd', 'ko')} for t in d['turns']]}
            out.append(dict(id=e['id'], level=lv, title=m['title'], situation=e['situation'], m=pick(m), f=pick(f),
                            diff=[a['num'] for a, b in zip(m['turns'], f['turns']) if a['my'].replace('အဲလက်စ်', 'စတယ်လာ') != b['my'] or a['ko'].replace('알렉스', '스텔라') != b['ko']]))
    json.dump({'_meta': '새 회화 남자판(알렉스)·여자판(스텔라) 묶음 — tools/newdlg_my.py merge', 'episodes': out}, open(f'{ND}/newdlg_all.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('묶음', len(out), '편 · 여자판에서 달라진 줄', sum(len(x['diff']) for x in out))


if __name__ == '__main__':
    {'prompts': prompts, 'check': check, 'female': female, 'refine': refine, 'fix': fix, 'merge': merge}[sys.argv[1]](*sys.argv[2:])
