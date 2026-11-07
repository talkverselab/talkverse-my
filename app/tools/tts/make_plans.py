#!/usr/bin/env python3
"""편 JSON → 감정 계획 `data/tts/plan/<편id>.json` 을 규칙으로 자동 생성(미얀마어). 150편을 손으로 쓰지 않기 위한 초안 — 손으로 고친 계획은 `"auto": false` 로 바꿔 두면 다시 덮지 않는다.
  python3 tools/tts/make_plans.py [편id...] [--force]     (없으면 편 파일이 있는 전부; --force 는 auto:false 도 덮어쓴다)
규칙
- 조각 = 문장(။ ? ! 로 나눔). 미얀마어 글자가 없거나 1음절뿐인 조각은 이웃 문장에 합친다. 같은 감정이 이어지면 한 조각.
- 감정(우선순위 순): 반전 턴 → twist_type(chaos: A 는 flustered·그 밖 shout / slip flustered / reveal surprised / emotion: A shy·그 밖 gentle / ignore annoyed)
  → 슬픔 말(ဝမ်းနည်း·နာတယ်·လွမ်း·ငို) sad → 걱정 말(ကြောက်·စိတ်ပူ·စိုးရိမ်) worried → 부끄러움(ရှက်) shy → 웃음(ဟား) amused
  → ဟင်·အိုး 로 시작 또는 ! → surprised → ဟာ 로 시작 annoyed → ကဲ·ဟေ့ 로 시작, သွားမယ်·ကောင်းတယ်·ကောင်းပြီ·ပျော် cheerful
  → 반전 바로 다음 턴(반응): chaos·slip tsukkomi / reveal surprised / emotion shy / ignore annoyed
  → 사랑 편의 B(메) 턴: 물음이면 teasing, 아니면 gentle·teasing 번갈아 → 역할 화자(직원·기사·상인·스님…) polite
  → … 가 든 문장(말 흐림·머뭇거림): 사랑 편 shy, 그 밖 flustered → 마지막 턴이 neutral 이면 펀치라인으로(chaos·slip·reveal amused / emotion flustered / ignore annoyed) → neutral.
- cast: စုစု susu · မေ may · ကိုကို koko · ဇော် zaw · 역할명은 성별·나이로(어머니·아주머니·이모 woman_m, 할머니 woman_o, 언니·누나·신부·딸 woman_y, 할아버지 man_o, 아버지·아저씨 man_m,
  스님 monk, 연인·학생·아이·손님(젊) man_y, 그 밖 man_m; 그 화자의 대사에 ကျွန်မ 가 있으면 여성판, ကျွန်တော် 가 있으면 남성판으로 뒤집음).
- m/f 판: 학습자 대사가 남녀 공용이라 만들지 않는다. 학습자(A) 대사에 성별 말(ကျွန်တော်·ကျွန်မ·ဗျ·ရှင်·ခင်ဗျ)이 있으면 보고서에만 적는다(`data/tts/plan_report.txt`).
- 읽기(세 번째 칸): 괄호 지문·이모지를 뺀 글이 본문과 다를 때만 넣는다(VoxCPM2 는 표기를 그대로 읽는다)."""
import json, os, re, sys
import ttslib as L
PLAN = f'{L.R}/data/tts/plan'; os.makedirs(PLAN, exist_ok=True)
NAME_VOICE = {'စုစု': 'susu', 'မေ': 'may', 'ကိုကို': 'koko', 'ဇော်': 'zaw'}
ROLE_RULES = [('스님', 'monk'), ('할머니', 'woman_o'), ('할아버지', 'man_o'), ('어머니', 'woman_m'), ('아주머니', 'woman_m'), ('이모', 'woman_m'), ('부인', 'woman_m'), ('아내', 'woman_m'),
              ('언니', 'woman_y'), ('누나', 'woman_y'), ('신부', 'woman_y'), ('딸', 'woman_y'), ('여학생', 'woman_y'), ('여', 'woman_m'),
              ('아버지', 'man_m'), ('아저씨', 'man_m'), ('연인', 'man_y'), ('학생', 'man_y'), ('아이', 'man_y'), ('꼬마', 'man_y'), ('동생', 'man_y'), ('손님', 'man_y')]
POLITE_ROLE = re.compile(r'직원|기사|상인|스님|약사|접수|차장|배달|수리|은행|점원|경찰|안내|의사|간호|주인|아저씨|아주머니|관객|행인|이웃|손님|신부')
CLEAN = re.compile(r'\([^)]*\)|（[^）]*）|[\U0001F000-\U0001FAFF☀-➿️]')
SAD = re.compile(r'ဝမ်းနည်း|နာတယ်|လွမ်း|ငို'); WORRY = re.compile(r'ကြောက်|စိတ်ပူ|စိုးရိမ်'); SHY = re.compile(r'ရှက်'); LAUGH = re.compile(r'ဟားဟား|ဟား၊|^ဟား')
SURP = re.compile(r'^(ဟင်|အိုး)(?![က-ဿ])|!'); ANNOY = re.compile(r'^ဟာ(?![က-ဿ])'); CHEER = re.compile(r'^(ကဲ|ဟေ့)(?![က-ဿ])|သွားမယ်|ကောင်းတယ်|ကောင်းပြီ|ပျော်')
QUESTION = re.compile(r'(လား|လဲ)\s*[။?]?\s*$|\?$')
GENDERED = re.compile(r'ကျွန်တော်|ကျွန်မ|(^|\s)(ဗျ|ရှင်|ခင်ဗျ)(\s|။|၊|$)')
TWIST = {'chaos': ('flustered', 'shout'), 'slip': ('flustered', 'flustered'), 'reveal': ('surprised', 'surprised'), 'emotion': ('shy', 'gentle'), 'ignore': ('annoyed', 'annoyed')}
REACT = {'chaos': 'tsukkomi', 'slip': 'tsukkomi', 'reveal': 'surprised', 'emotion': 'shy', 'ignore': 'annoyed'}
PUNCH = {'chaos': 'amused', 'slip': 'amused', 'reveal': 'amused', 'emotion': 'flustered', 'ignore': 'annoyed'}


def voice_for(label, lines):
    if label in NAME_VOICE:
        return NAME_VOICE[label]
    v = next((vv for k, vv in ROLE_RULES if k in label), 'man_m')
    txt = ' '.join(lines)
    if 'ကျွန်မ' in txt and v.startswith('man'):
        v = 'woman_' + v.split('_')[1]
    elif 'ကျွန်တော်' in txt and v.startswith('woman'):
        v = 'man_' + v.split('_')[1]
    return v


def sentences(s):
    """문장 나누기 + 소리 없는·1음절 조각 합치기."""
    parts = [p.strip() for p in re.split(r'(?<=[။!?])', s) if p.strip()]
    out = []
    for p in parts:
        if out and (not L.MY.search(p) or L.syllables(p) < 2):
            out[-1] += ' ' + p
        else:
            out.append(p)
    while len(out) > 1 and (not L.MY.search(out[0]) or L.syllables(out[0]) < 2):   # 첫 조각이 소리 없음·1음절이면 다음에 붙임
        out[1] = out[0] + ' ' + out[1]; out.pop(0)
    return out or [s]


def emotion(sent, sp, d, t, ctx):
    tw = d.get('twist_type') or 'chaos'
    if t['num'] == d.get('twist') or 'twist' in (t.get('tags') or []):
        return TWIST.get(tw, TWIST['chaos'])[0 if sp == 'A' else 1]
    if SAD.search(sent):
        return 'sad'
    if WORRY.search(sent):
        return 'worried'
    if SHY.search(sent):
        return 'shy'
    if LAUGH.search(sent):
        return 'amused'
    if SURP.search(sent):
        return 'surprised'
    if ANNOY.search(sent):
        return 'annoyed'
    if CHEER.search(sent):
        return 'cheerful'
    if ctx['after_twist']:
        return REACT.get(tw, 'surprised')
    if d.get('island') == 'love' and sp != 'A' and sp == ctx['main_b']:
        if QUESTION.search(sent):
            return 'teasing'
        return 'gentle' if ctx['b_count'] % 2 else 'teasing'
    if sp != 'A' and sp not in NAME_VOICE.values() and POLITE_ROLE.search(ctx['label'].get(sp, '')):
        return 'polite'
    if '…' in sent:                                           # 말 흐림·머뭇거림
        return 'shy' if d.get('island') == 'love' else 'flustered'
    if ctx['last'] and sp == 'A':
        return PUNCH.get(tw, 'amused')
    return 'neutral'


def plan(ep, d, report):
    lines = {}
    for t in d['turns']:
        lines.setdefault(t['speaker'], []).append(t['my'])
    label = {k: v for k, v in d['speakers'].items() if k != 'A'}
    cast = {k: voice_for(v, lines.get(k, [])) for k, v in label.items()}
    turns = {}; b_count = 0; twist = d.get('twist'); twist_sp = next((t['speaker'] for t in d['turns'] if t['num'] == twist), None)
    for i, t in enumerate(d['turns']):
        sp = t['speaker']
        if sp != 'A' and d.get('island') == 'love':
            b_count += 1
        ctx = {'after_twist': twist is not None and t['num'] == twist + 1 and sp != twist_sp, 'main_b': 'B', 'b_count': b_count, 'label': label, 'last': i == len(d['turns']) - 1}
        segs = []
        if t.get('segs'):                                      # 회화 파일의 감정 조각(사용자 지시 2026-11-07) 우선
            segs = [[x[0], x[1]] for x in t['segs']]
        elif t.get('emotion'):                                 # 턴 단위 감정 하나
            segs = [[t['emotion'], t['my']]]
        else:                                                  # 둘 다 없으면 규칙으로 추정
            for s in sentences(t['my']):
                e = emotion(s, sp, d, t, ctx)
                if segs and segs[-1][0] == e:
                    segs[-1][1] += ' ' + s
                else:
                    segs.append([e, s])
        out = []
        for e, s in segs:
            r = CLEAN.sub('', s).strip()
            out.append([e, s] if r == s else [e, s, r])
        turns[str(t['num'])] = {'segs': out}
        if sp == 'A' and GENDERED.search(t['my']):
            report.append(f"{ep} 턴 {t['num']} 학습자 성별 말: {t['my']}")
    emos = {s[0] for T in turns.values() for s in T['segs']}
    if emos <= {'neutral'}:                                   # 전부 neutral 이면 첫 턴 cheerful·마지막 턴 amused
        first, last = turns[str(d['turns'][0]['num'])], turns[str(d['turns'][-1]['num'])]
        first['segs'][0][0] = 'cheerful'; last['segs'][-1][0] = 'amused'
    return {'ep': ep, 'auto': True, 'cast': cast, 'turns': turns}


def main():
    a = sys.argv[1:]; force = '--force' in a; ids = [x for x in a if x != '--force'] or sorted(L.EP)
    report = []; made = kept = 0; emo_n = {}; segs = 0
    for ep in ids:
        f = f'{PLAN}/{ep}.json'
        if os.path.exists(f) and not force:
            try:
                if json.load(open(f, encoding='utf-8')).get('auto') is False:
                    kept += 1; continue
            except Exception:
                pass
        d = json.load(open(L.EP[ep], encoding='utf-8'))
        P = plan(ep, d, report)
        json.dump(P, open(f, 'w', encoding='utf-8'), ensure_ascii=False, indent=1); made += 1
        for T in P['turns'].values():
            for s in T['segs']:
                segs += 1; emo_n[s[0]] = emo_n.get(s[0], 0) + 1
    dist = ' '.join(f'{k}={v}' for k, v in sorted(emo_n.items(), key=lambda x: -x[1]))
    head = f'계획 생성 {made}편(손으로 고친 것 유지 {kept}) · 조각 {segs} · 감정 {dist}'
    print(head); print(*report, sep='\n') if report else print('학습자 성별 말 없음')
    open(f'{L.R}/data/tts/plan_report.txt', 'w', encoding='utf-8').write(head + '\n' + ('\n'.join(report) + '\n' if report else '학습자 성별 말 없음\n'))


if __name__ == '__main__':
    main()
