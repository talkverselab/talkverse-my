#!/usr/bin/env python3
"""성조연습 자료 → assets/data/tone_drill.json (중국어앱 b46bba1 의 미얀마어판, 2026-11-25 사용자 지시 — ~/talkverse/TONE_DRILL_PORT.md).
  python3 tools/build_tone_drill.py
- 성조 4: l 낮은 · h 높은 · c 삐걱(짧게 조임) · s 막힌(받침 က စ တ ပ). 글자에서 규칙으로 읽는다(tools/my_tone.py).
- 메뉴 = 성조 조합 4 × 4 = 16칸. 칸마다 2음절 낱말 최대 12개 = 묶음(낱말 4 + 문장 1) 최대 3개. 낱말이 모자란 칸은 묶음이 1~2개.
- 낱말: 절벽 단어(lang_es_top.csv) + 회화 단어(conv_words_my.json) + 손으로 더한 것(EXTRA — 삐걱+삐걱 칸이 모자라서). 회화에 나오는 낱말 먼저·순위 높은 것부터.
  뺌: 맨 자음 음절이 든 낱말(삐걱인지 약하게 줄인 음절인지 글자로 못 가름), 겹자음·독립 모음, 첫 음절을 약하게 줄여 읽는 낱말(SKIP).
- 문장: R1 회화에서 3~10음절 턴 중 음성 조각이 하나(남녀 공용 `_0_c`)인 줄 — 그 wav 에서 기준 곡선(talkverse_pitch:contour 50).
- 낱말마다 n(1부터) — 낱말 본보기 음성을 서버에 올릴 때 편 `tone_drill` 의 턴 번호로 쓴다."""
import csv, glob, json, os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from my_tone import syllables, tones

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WAV = os.path.expanduser('~/tts_work/my_az/wav')
PITCH = os.path.join(ROOT, 'packages', 'talkverse_pitch')
# 첫 음절을 약한 「어」로 줄여 읽거나(ဘုရား 파야) 철자와 소리가 다른 낱말 — 「앞 성조-뒤 성조」 본보기로 쓰지 않는다
SKIP = set('ဘုရား ပုလင်း ဘုရင် ပုလွေ ဖိနပ် တံဆိပ် တံခါး အစ်ကို အစ်မ တစ်သက် တစ်ခု တစ်ခါ တစ်ယောက် နှစ်ယောက် ယောကျ်ား ကုလား ပုဆိုး နားရွက် ခုနစ် သူငယ် ပုခုံး ဘီလူး'.split())
# 낱말이 아니라 말끝 조각인 것(빈도 목록에 섞여 있음)·소리가 흔들리는 외래어
DROP = set('တာလဲ ချင်ဘူး ပါတယ် နေပါ လိုလား ပါ့မယ် ဖူးတယ် အဲ့တာ မစ်ရှင် အေးဂျင့်'.split())
EXTRA = {'ခွင့်ပြု': '허락하다', 'စောင့်ကြည့်': '지켜보다', 'လှည့်ကြည့်': '돌아보다', 'ချို့တဲ့': '부족하다 · 모자라다', 'သင့်တင့်': '알맞다 · 적당하다'}
ORDER = [f'{a}-{b}' for a in 'lhcs' for b in 'lhcs']
PER = 12
MY = re.compile(r'[က-႟]')


def words():
    W = {}
    for r in csv.DictReader(open(f'{ROOT}/assets/data/freq/lang_es_top.csv', encoding='utf-8')):
        W.setdefault(r['word'], (r['ko'], int(r['rank'])))
    for x in json.load(open(f'{ROOT}/assets/data/freq/conv_words_my.json', encoding='utf-8'))['words']:
        W.setdefault(x['word'], (x['ko'], 5000))
    for w, ko in EXTRA.items():
        W.setdefault(w, (ko, 9000))
    rd = json.load(open(f'{ROOT}/assets/data/freq/word_readings_my.json', encoding='utf-8'))
    out = []
    for w, (ko, rank) in W.items():
        t = tones(w)
        if w in SKIP or w in DROP or len(t) != 2 or not all(t) or not all(MY.match(c) for c in w): continue
        out.append({'my': w, 'rd': rd.get(w, ''), 'ko': ko, 't': t, 'cell': f'{t[0]}-{t[1]}', 'rank': rank})
    return out


def contour(wav):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', wav, '-f', 's16le', '-ar', '16000', '-ac', '1', '-'], capture_output=True).stdout
    r = subprocess.run(['dart', 'run', 'talkverse_pitch:contour', '50'], input=raw, capture_output=True, cwd=PITCH)
    s = r.stdout.decode().strip().splitlines()[-1] if r.stdout.strip() else 'null'
    try:
        return json.loads(s)
    except ValueError:
        return None


def candidates():
    out = []
    for p in sorted(glob.glob(f'{ROOT}/assets/data/dialogues/R1/*/*.json')):
        e = json.load(open(p, encoding='utf-8')); ep = e['id']
        for t in e['turns']:
            my = t['my']; n = len(syllables(my))
            if '{' in my or '…' in my or '—' in my or re.search(r'[0-9A-Za-z၀-၉]', my) or not 3 <= n <= 10: continue
            segs = glob.glob(f'{WAV}/{ep}/{t["num"]:02d}_*.wav')
            if len(segs) != 1 or not segs[0].endswith('_0_c.wav'): continue
            out.append({'ep': ep, 'turn': t['num'], 'my': my, 'n': n, 'rd': t.get('rd', ''), 'ko': t['ko'], 'wav': segs[0]})
    return out


def pick_sentence(ws, cell, cands, used):
    """그 묶음 낱말이 든 줄 → 같은 칸 낱말이 든 줄 → 아무 줄(짧은 것부터)."""
    for pool in ([w['my'] for w in ws], [w['my'] for w in cell], ['']):
        for c in sorted(cands, key=lambda c: c['n']):
            if (c['ep'], c['turn']) in used or not any(z in c['my'] for z in pool): continue
            r = contour(c['wav'])
            if r and r['dur'] >= 0.5: return c, r


def main():
    ws = words(); cands = candidates(); text = ' '.join(c['my'] for c in cands)
    cells = {}
    for w in sorted(ws, key=lambda w: (w['my'] not in text, w['rank'])):
        cells.setdefault(w['cell'], []).append(w)
    used, combos, n = set(), [], 0
    for k in ORDER:
        pool = cells.get(k, []); take = pool[:min(PER, len(pool) // 4 * 4)]; rounds = []
        for j in range(0, len(take), 4):
            g = []
            for w in take[j:j + 4]:
                n += 1; g.append({'n': n, 'my': w['my'], 'rd': w['rd'], 'ko': w['ko'], 't': w['t']})
            c, r = pick_sentence(g, pool, cands, used); used.add((c['ep'], c['turn']))
            rounds.append({'words': g, 'sentence': {'ep': c['ep'], 'turn': c['turn'], 'my': c['my'], 'rd': c['rd'], 'ko': c['ko'], 'ref': {'dur': r['dur'], 'st': r['st']}}})
        combos.append({'cell': k, 'rounds': rounds})
    out = {'_meta': '성조연습 자료 — tools/build_tone_drill.py 가 만든다(손으로 고치지 말 것)', 'combos': combos}
    json.dump(out, open(f'{ROOT}/assets/data/tone_drill.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
    print('낱말 후보', len(ws), '| 쓴 낱말', n, '| 문장 후보', len(cands))
    for cb in combos:
        print(cb['cell'], len(cells.get(cb['cell'], [])), ' / '.join(' '.join(w['my'] for w in r['words']) + ' | ' + r['sentence']['my'] for r in cb['rounds']))


if __name__ == '__main__':
    main()
