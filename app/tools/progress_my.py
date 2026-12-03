#!/usr/bin/env python3
"""「미얀마어 절벽구간과 진행률」 한 페이지 — 베트남어 페이지(~/talkverse/_shared/cliff_progress_sample_vi.html, vi tools/review/progress_vi.py)와 같은 구획·칸·그래프 모양(사용자 12-02 uk 창).
  python3 tools/progress_my.py <나갈 파일.html>
자료(모두 <git 루트>/data/review/): cliff/cliff_my_dict_20261201.json(구간·낱말·누적 곡선) · cliff/classify_my_20261202.csv(옛 회화 분류) ·
cliff/progress_my_20261202.json(레벨별 만나는 낱말) · l0/l0_my_draft.json(L0 문장). 모양(style)은 베트남어 사본에서 읽는다.
소수언어 계획(12-02): L3 까지, 새 회화 L1 20편×8턴 · L2 30편×12턴, L3 는 도메인별·턴 제한 없음. 출처·말뭉치 이름은 적지 않는다."""
import glob
import csv, datetime, html, json, os, re, sys
from collections import Counter
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); R = os.path.dirname(APP) + '/data/review'
L = json.load(open(f'{R}/cliff/cliff_my_dict_20261201.json', encoding='utf-8')); P = json.load(open(f'{R}/cliff/progress_my_20261202.json', encoding='utf-8'))
L0 = json.load(open(f'{R}/l0/l0_my_draft.json', encoding='utf-8'))
CL = list(csv.DictReader(open(f'{R}/cliff/classify_my_20261202.csv', encoding='utf-8-sig')))
W = L['words']; _raw = L['rows'][:5]; _m = dict(_raw[1], level='L0', frm=_raw[0]['frm'], words=_raw[0]['words'] + _raw[1]['words'], share=_raw[0]['share'] + _raw[1]['share']); _m['per100'] = _m['share'] / _m['words'] * 100; rows = [_m] + _raw[2:]   # L0 는 하나(12-03 사용자 지시로 옛 두 구간을 합침)
E = [e for _, e in L['ends']][:5]           # 37 45 187 666 909
S = open(os.path.expanduser('~/talkverse/_shared/cliff_progress_sample_vi.html'), encoding='utf-8').read()
style = S[S.index('<meta'):S.index('<main>')]
style = style.replace('family=Be+Vietnam+Pro:wght@400;600;800', 'family=Noto+Sans+Myanmar:wght@400;600').replace('"Be Vietnam Pro"', '"Noto Sans Myanmar"')
style = style.replace('.vi{font-family:var(--vi);font-weight:600;font-size:17px;line-height:1.3}', '.vi{font-family:var(--vi);font-weight:600;font-size:17px;line-height:1.75}')
col = {'L0': 'c0', 'L1': 'c2', 'L2': 'c3', 'L3': 'c5', '밖': 'c4'}
C = Counter(r['새 단계'] for r in CL); DOMS = ['여행', '생활', '연애', '친구·문화', '일·공부']; dom = Counter(r['도메인(임시)'] for r in CL if r['새 단계'] == 'L3')
GOAL = {'L0': ('화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', None), 'L1': ('챗으로 갈 수 있는 교두보', '짧은 채팅(8턴)', 20), 'L2': ('친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(12턴)', 30),   # 편 수 = 남긴 옛 회화를 포함한 합계(사용자 12-02 kk 창, uk 정정)
        'L3': ('일상 회화 가능', '주제별 장면 회화(턴 수 제한 없음)', None)}
ND = R + '/newdlg'; NP = json.load(open(f'{ND}/plan.json', encoding='utf-8')); RS = json.load(open(f'{ND}/review_state.json', encoding='utf-8')) if os.path.exists(f'{ND}/review_state.json') else {'ok': {}, 'notes': {}, 'at': '12-03 — 새 요청문으로 다시 받는 중, 리뷰 전'}   # 리뷰 상태 = 리뷰 아티팩트 db(reviews/newdlg_v1)를 읽어 적어 둔 것
REVIEW_URL = 'https://claude.ai/artifact/J2fVYU4N3AMahXnikJoh7C'


def nd(i):
    f = f'{ND}/{i}.json'
    return json.load(open(f, encoding='utf-8')) if os.path.exists(f) else None


def rrow(l):
    pre = {'L1': 'n1_', 'L2': 'n2_'}[l]; cnt = lambda d, ext: len(glob.glob(f'{ND}/{d}/{pre}*.{ext}')); n = cnt('draft', 'md')
    return (f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td>{n}편</td><td class="m">{meter(cnt("para", "json"), n, col[l])}</td><td class="m">{meter(cnt("final", "md"), n, col[l])}</td>'
            f'<td class="m">{meter(cnt("saved", "json"), n, col[l])}</td><td>0편</td><td>0편</td><td>0편</td></tr>')


def status():
    """지금 상태 한 표(uk 공지 12-03) — 회화·무료 범위·화면 언어·음성·그림·빌드·정할 것. 수치는 저장소에서 센다."""
    import glob as _g
    A = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    eps = [json.load(open(f, encoding='utf-8')) for f in _g.glob(f'{A}/assets/data/dialogues/**/*.json', recursive=True)]
    free = sum(1 for e in eps if e.get('free')); turns = sum(len(e.get('turns', [])) for e in eps)
    cat = json.load(open(f'{A}/tool/usage_catalog.json', encoding='utf-8')); pages = cat.get('pages', cat) if isinstance(cat, dict) else cat
    nf = sum(1 for x in pages if x.get('tier') == 'free')
    ui = json.load(open(f'{R}/../i18n/ui_src.json', encoding='utf-8'))['s']; langs = len(_g.glob(f'{A}/assets/data/i18n/[!c]*.json')) + len(_g.glob(f'{A}/assets/data/i18n/c[!o]*.json'))
    cen = len(json.load(open(f'{A}/assets/data/i18n/content_en.json', encoding='utf-8')))
    saved = len(_g.glob(f'{R}/newdlg/saved/*.json'))
    l0 = json.load(open(f'{A}/assets/data/l0_sentences.json', encoding='utf-8'))
    rows = [
        ('회화 — 앱에 든 것', f'{len(eps)}편 · {turns}턴 (L1~L3)'),
        ('회화 — 새로 쓴 것', '50편 확정(밑글 → 바꿔 말하기 → 고르기 → 외부 검수 끝). 남자·여자 학습자판 100편이 빌드 19에 들어감(프로필 성별에 맞는 판만 보임)'),
        ('L0 자주 쓰는 문장', f"{len(l0['sentences'])}문장 · {len(l0['units'])}묶음(새 단어 → 문법 한 장 → 문장 → 카드 → 말하기)"),
        ('무료 범위', f'L0 전부 · 회화 {free}편(L1 주제별 앞 절반 · L2·L3 다섯 편씩) · 화면 {len(pages)}개 가운데 무료 {nf} · 이용권 {len(pages) - nf}'),
        ('화면 언어 — 문구', f'{langs + 1}개 언어(한국어 + {langs}) · 문구 {len(ui)}개 모두 번역(검수 전)'),
        ('화면 언어 — 뜻풀이', f'영어 {cen}개 번역(검수 전) · 다른 언어는 아직 · 한글 독음 처리는 정하는 중'),
        ('음성', '녹음 있는 줄 4,456(L0 문장 422 · 성조연습 낱말 320 · 옛 회화 3,130 · 새 회화 31편 584) · 녹음이 없는 줄은 기기 음성 · 나머지 새 회화 69편(여자판 50 · 남자판 19)은 기기 음성, 녹음은 나중에 한 번에'),
        ('그림', '낱말 그림 없음 · L0 동네 지도 그림 없음'),
        ('마지막 빌드', '19 — 새 회화 50편(남녀판) · L0 묶음 과정 · 달성률 · 화면 언어 21개 · 회화 앞 새 단어 · 무료 범위·잠금'),
        ('정할 것', '동네 지도 그림을 어떻게 마련할지'),
    ]
    top = ('<section><p style="font-size:1.15em;margin:0 0 6px"><b>회화: 다 씀 50편</b> (L1 20 · L2 30, 남자·여자 학습자판 모두 검수 끝 — 앱 자료 100편)</p>'
           '<p style="font-size:1.15em;margin:0"><b>빌드: 19 끝</b> — <a href="https://apps.talkverse.uk/JoLGd/962">설치 주소</a> · 새 회화 포함 · iOS TestFlight 2612032054</p></section>')
    return top + '<section><h2>지금 상태</h2><div class="tw"><table><tbody>' + ''.join(f'<tr><th style="text-align:left;white-space:nowrap">{a}</th><td style="text-align:left">{b}</td></tr>' for a, b in rows) + '</tbody></table></div></section>'


def covrow():
    f = f'{ND}/cov_final.json'
    if not os.path.exists(f): return '', 0
    c = json.load(open(f, encoding='utf-8'))
    return ''.join(f'<tr><th><span class="dot {col[z]}"></span>{z}</th><td>{v["n"]}</td><td class="m">{meter(v["l0"], v["n"], col[z])}</td><td class="m">{meter(v["dlg"], v["n"], col[z])}</td><td class="m">{meter(v["both"], v["n"], col[z])}</td></tr>' for z, v in c['zones'].items()), c['eps']


PCT = 95; NL0 = L0['n']; LV = ['L0', 'L1', 'L2', 'L3']; pl = {p['level']: p for p in P['plan']}
meter = lambda a, b, c: f'<div class="mt"><span class="{c}" style="width:{(a / b * 100 if b else 0):.0f}%"></span></div><span class="mv">{a}/{b} · {(a / b * 100 if b else 0):.0f}%</span>'


def drow(l):
    g = GOAL[l]
    if l == 'L0': return f'<tr><th><span class="dot c0"></span>L0</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>문장 {NL0}개</td><td class="m">—</td><td class="tx">기기 음성(녹음은 만드는 중)</td></tr>'
    n = C.get(l, 0); goal = meter(sum(1 for e in NP.get(l, []) if nd(e['id'])), g[2] - n, col[l]) + '<span class="sub">Gemini 초안 받은 편 · 앱에는 아직 없음</span>' if g[2] else '—'
    extra = '<span class="sub">' + ' · '.join(f'{d} {dom[d]}' for d in DOMS) + '</span>' if l == 'L3' else f'<span class="sub">옛 {n} · 새 0</span>'
    return f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>{n}편{extra}</td><td class="m">{goal}</td><td class="tx">{"녹음 " + str(n) + "편" if n else "—"}</td></tr>'


def wrow(l):
    w = pl[l]; goal = round(w['words'] * PCT / 100); left = max(goal - w['met'], 0); g = GOAL[l][2]
    now = f'문장 {NL0}개' if l == 'L0' else f'{C.get(l, 0)}편'
    plan = now if l == 'L0' else (f'{g}편<span class="sub">옛 {C.get(l, 0)} + 새 {g - C.get(l, 0)}</span>' if g else f'{C.get(l, 0)}편<span class="sub">그대로</span>')
    return (f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td>{now}</td><td>{plan}</td><td>{w["words"]:,}</td><td>0</td><td>{goal:,}</td>'
            f'<td class="m">{meter(w["met"], goal, col[l])}</td><td>{left:,}</td><td class="m">{meter(w["anywhere"], w["words"], col[l])}</td></tr>')


def chart(x0, curve, cuts, cols, lab, XM=3000):
    cum = lambda k: curve[k - x0 - 1]                                              # k = 순위(1부터), 값 = x0 뒤 낱말을 100% 로 놓은 누적 %
    Wd, H, l, r, t, b = 720, 300, 44, 14, 16, 34; pw = Wd - l - r; ph = H - t - b
    X = lambda rk: l + (rk - x0) / (XM - x0) * pw; Y = lambda p: t + ph - p / 100 * ph
    o = f'<svg viewBox="0 0 {Wd} {H}" role="img" aria-label="{lab}">'
    for p in (0, 20, 40, 60, 80, 100): o += f'<line x1="{l}" x2="{Wd - r}" y1="{Y(p):.1f}" y2="{Y(p):.1f}" class="g"/><text x="{l - 6}" y="{Y(p) + 4:.1f}" class="ax" text-anchor="end">{p}%</text>'
    prev = x0; lbl = ''
    for i, c in enumerate(cuts + [XM]):
        pts = [(X(prev), Y(0))] + [(X(k), Y(cum(k) if k > x0 else 0)) for k in range(prev, c + 1, 2)] + [(X(c), Y(cum(c))), (X(c), Y(0))]
        o += f'<polygon points="{" ".join(f"{a:.1f},{q:.1f}" for a, q in pts)}" fill="var(--{cols[i]})" opacity=".8"/>'
        if i < len(cuts):
            up = 26 + 14 * (i % 2 if len(cuts) > 1 and cuts[-1] - cuts[0] < 120 else 0)   # 붙어 있는 두 선은 글자를 엇갈리게
            lbl += f'<line x1="{X(c):.1f}" x2="{X(c):.1f}" y1="{Y(cum(c)) - up + 4:.1f}" y2="{Y(0):.1f}" class="cut"/><text x="{X(c) + 8 if X(c) < l + 90 else X(c):.1f}" y="{(Y(cum(c)) + 44 + 16 * (len(cuts) - 1 - i)) if X(c) < l + 90 else Y(cum(c)) - up:.1f}" class="ax" style="fill:var(--fg)" text-anchor="{'start' if X(c) < l + 90 else 'middle'}">{c:,}위 · {cum(c):.0f}%</text>'
        prev = c
    o += f'<polyline points="{" ".join(f"{X(k):.1f},{Y(cum(k)):.1f}" for k in range(x0 + 1, XM + 1, 3))}" fill="none" stroke="var(--fg)" stroke-width="1.6"/>'
    o += lbl                                                                       # 선·글자는 색 면 위에
    for xt in (x0 + 1, 1000, 2000, XM):
        if xt > x0: o += f'<text x="{X(xt):.1f}" y="{H - 12}" class="ax" text-anchor="{"end" if xt == XM else "middle"}">{xt:,}위</text>'
    return o + '</svg>'


KNOWN = [44.6, 64.1, 83.8, 86.2]                                              # 회화 150편에서 그 구간까지 아는 낱말(누적) — 12-01 계산
trow = ''.join(f'<tr><th><span class="dot {col[r["level"]]}"></span>{r["level"]}</th><td>{r["frm"]:,}~{r["to"]:,}위</td><td>{r["words"]}</td><td>{r["share"]:.1f}%p</td><td>{r["cum"]:.1f}%</td><td>{r["per100"]:.1f}</td><td class="grp">{k}%</td></tr>' for r, k in zip(rows, KNOWN))
bar1 = ''.join(f'<span class="{col[r["level"]]}" style="flex:{r["words"]}" title="{r["level"]}"></span>' for r in rows)
bar2 = ''.join(f'<span class="{col[r["level"]]}" style="flex:{r["share"]:.1f}" title="{r["level"]}"><b>{r["level"]}</b></span>' for r in rows) + f'<span class="rest" style="flex:{100 - rows[-1]["cum"]:.1f}"></span>'
FEAT = [  # 구간별 특징(2026-12-02) — 설명은 낱말 목록을 보고 적은 것
    ('L0', 'c0', '말의 뼈대', '조사와 문말 표지, 부정, 「나·너·그」, 가다·하다·있다 같은 가장 흔한 동사, 「~의」, 해 주다·해 두다·할 수 있다 같은 보조 동사. 거의 다 한 음절이고 절반이 문법 요소입니다. 「자주 쓰는 문장」으로 배우는 범위입니다.', 'ကို · က · တယ် · ပါ · မ · ဘူး · လား · သွား · ဘာ · ရှိ · ရဲ့ · ပေး · နိုင် · ထား · သိ'),
    ('L1', 'c2', '기본 동사·대명사·의문사', '조건·이유를 잇는 말, 의문사, 가족, 보다·만나다·먹다 같은 기본 동사, 좋다·크다 같은 형용사. 두 음절 낱말이 나오기 시작합니다.', 'ဒါ · ရင် · ချင် · ကောင်း · ဘယ်လို · အခု · အိမ် · အလုပ် · ချစ်'),
    ('L2', 'c3', '생활 낱말', '몸·음식·시간·장소·사람 사이를 말하는 낱말과 감정 표현. 여러 음절 낱말이 많아집니다.', 'ကျေးဇူး · မင်္ဂလာ · ပိုက်ဆံ · ဈေး · သူငယ်ချင်း · စား · အိပ် · ဆရာ · ရေ · ထမင်း · မနက် · လမ်း · ကား · ဖုန်း · ပျော်'),
    ('L3', 'c5', '장면 낱말', '직업·물건·상태를 말하는 낱말. 장면이 정해져야 나오는 말이라 한 편에 한두 번만 보입니다.', 'ဆရာဝန် · ကျောင်းသား · လေဆိပ် · ဓာတ်ပုံ · အန္တရာယ် · ဆေးရုံ · ရုံး · ကော်ဖီ · တက္ကသိုလ် · ခရီး · စာအုပ် · လက်မှတ် · ဈေးဝယ်'),
]
_Z = {r['level']: (r['frm'], r['to']) for r in rows}; _RK = {v[0]: k + 1 for k, v in enumerate(W)}
FEAT = [(n, c, t, d, ' · '.join(w for w in x.split(' · ') if _Z[n][0] <= _RK.get(w, 0) <= _Z[n][1])) for n, c, t, d, x in FEAT]   # 그 구간에 실제로 든 낱말만 보기로
frow = ''.join(f'<tr><th><span class="dot {c}"></span>{n}</th><td class="tx"><b>{t}</b></td><td class="tx">{d}</td><td class="tx" lang="my" style="font-family:var(--vi);line-height:1.9">{x}</td></tr>' for n, c, t, d, x in FEAT)
esc = html.escape


def tiles(a, b, x=''):
    return '<ul class="tiles">' + ''.join(f'<li{x}><span class="rk">{k + 1}</span><span class="vi" lang="my">{esc(W[k][0])}</span><span class="rd">{esc(W[k][1])}</span><span class="ko">{esc(W[k][2])}</span></li>' for k in range(a - 1, b)) + '</ul>'


lists = ''.join(f'<details class="lv"><summary><span class="dot {col[r["level"]]}"></span><b>{r["level"]}</b><span class="sm">{r["frm"]:,}~{r["to"]:,}위 · 학습 {r["words"]}개</span></summary>{tiles(r["frm"], r["to"])}</details>' for r in rows)
lists += f'<details class="lv"><summary><span class="dot c4"></span><b>학습범위 밖</b><span class="sm">{E[4] + 1:,}~{len(W):,}위 · {len(W) - E[4]}개(그 뒤는 싣지 않음)</span></summary>{tiles(E[4] + 1, len(W), " class=\"x\"")}</details>'
nogloss = sum(1 for w in W[:E[4]] if not w[2])
l0list = ''
for g in dict.fromkeys(s['group'] for s in L0['sentences']):
    it = [s for s in L0['sentences'] if s['group'] == g]
    l0list += f'<details class="lv"><summary><b>{g}</b><span class="sm">{len(it)}문장</span></summary><ul class="tiles" style="grid-template-columns:repeat(auto-fill,minmax(220px,1fr))">' + ''.join(
        f'<li><span class="rk">{s["n"]}</span><span class="vi" lang="my">{esc(s["my"])}</span><span class="rd">{esc(s["rd"])}</span><span class="ko">{esc(s["ko"])}</span></li>' for s in it) + '</ul></details>'
c0, c1, c2 = L['c0'], L['c1'], L['c2']
now = datetime.datetime.now().strftime('%Y년 %-m월 %-d일 %H:%M'); tot = len(CL)
page = '<title>미얀마어 절벽구간과 진행률</title>\n' + re.sub(r'<title>.*?</title>', '', style) + f'''<main>
<header><h1>미얀마어 절벽구간과 진행률</h1>
<p class="mut">{now} 기준입니다. 절벽구간 네 단계(L0 1~{E[1]}위 · L1 ~{E[2]} · L2 ~{E[3]} · L3 ~{E[4]}위, 낱말 단위)로 회화와 낱말이 어디까지 됐는지 정리했고, 아래쪽에 구간을 끊은 방법과 그래프, 낱말 목록, L0 문장을 붙였습니다. 미얀마어는 소수 언어라 L3까지만 만듭니다. 회화는 {tot}편입니다.</p></header>
<section><h2>레벨의 뜻과 회화 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">뜻</th><th style="text-align:left">형식</th><th>지금 있는 것</th><th style="text-align:left">새로 쓰는 회화 / 목표</th><th style="text-align:left">음성</th></tr></thead><tbody>{''.join(drow(l) for l in LV)}</tbody></table></div>
<p class="mut" style="margin-top:10px">옛 회화 {tot}편은 장면을 먼저 정하고 쓴 것이라 대부분 L3에 두고 주제별로 나눴습니다. 그중 쓸 만한 편만 L1·L2에 남겼습니다. 그 레벨까지의 낱말을 90% 이상 알고 레벨 밖 낱말이 4종류 이하인 편입니다. L1에 남는 편은 없고 L2에 {C.get("L2", 0)}편이 남습니다. L1·L2의 나머지는 절벽구간 낱말에 맞춰 새로 씁니다. 목표 편 수(L1 20편 · L2 30편)는 남긴 옛 회화를 포함한 합계라, 새로 쓸 회화는 L1 20편 · L2 {30 - C.get("L2", 0)}편입니다. 새 회화는 Gemini가 쓰고 Claude가 검수합니다(아래 「새 회화 리뷰 진행」). L3의 주제 묶음(여행·생활·연애·친구·문화·일·공부)은 임시 이름입니다.</p></section>
{status()}
<section><h2>새 회화 진행</h2>
<p class="mut">새 회화는 Claude가 밑글을 쓰고, 다른 모델이 줄마다 바꿔 말한 변형 가운데 자연스러운 것을 Claude가 고르거나 고쳐서 확정한 뒤, Gemini 검수를 거쳐 저장합니다. 지금은 남자 학습자판(알렉스)만 있고 앱·음성에는 아직 넣지 않았습니다. 사용자 리뷰 뒤에 여자판(스텔라)을 만들어 앱에 넣습니다.</p>
<div class="tw" style="margin-top:10px"><table><thead><tr><th>레벨</th><th>밑글</th><th style="text-align:left">바꿔 말하기 받음</th><th style="text-align:left">고르기 끝</th><th style="text-align:left">Gemini 검수·저장</th><th>사용자 리뷰</th><th>여자판</th><th>앱에 넣음</th></tr></thead><tbody>{rrow('L1')}{rrow('L2')}</tbody></table></div>
<h2 style="margin-top:22px">구간별 커버률 — 고르기 끝난 {covrow()[1]}편 기준</h2>
<div class="tw"><table><thead><tr><th>구간</th><th>낱말 수</th><th style="text-align:left">L0 문장에 나옴</th><th style="text-align:left">새 회화에 나옴</th><th style="text-align:left">둘을 합쳐</th></tr></thead><tbody>{covrow()[0]}</tbody></table></div>
<p class="mut" style="margin-top:10px">그 구간 낱말 가운데 L0 문장이나 새 회화에 한 번이라도 나온 낱말의 비율입니다. 옛 회화 {tot}편은 넣지 않고 셌습니다. L2 · L3는 새 회화 L2 편이 들어오면서 올라갑니다.</p></section>
<section><h2>레벨별 낱말 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수(지금)</th><th>회화 편 수(예정)</th><th>학습 낱말</th><th>제외</th><th>목표(95%)</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말 / 목표</th><th>더 넣을 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>{''.join(wrow(l) for l in LV)}</tbody></table></div>
<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은 이런 뜻입니다. 예를 들어 L1 줄은, L0 문장과 L1 회화를 모두 공부한 사람이 L1 낱말 {pl["L1"]["words"]}개 가운데 실제로 한 번이라도 본 낱말 수입니다. 지금은 L1 회화가 없어 L0 문장에서 만난 낱말뿐입니다. 목표 칸은 다른 언어와 같은 95%로 계산해 두었지만, 미얀마어에도 95%를 목표로 둘지는 아직 정해지지 않았습니다. 오른쪽 칸은 레벨과 상관없이 앱의 어느 회화에든 나오는 낱말 수입니다. 가르치지 않을 낱말을 고르는 일(제외)은 아직 하지 않았습니다.</p></section>
<h1 style="margin-top:14px">절벽구간</h1>
<section><h2>구간 — L0 · L1 · L2 · L3</h2>
<div class="bars" style="margin-top:6px"><span class="lab">낱말 수</span><div class="bar">{bar1}</div><span class="lab">덮는 몫</span><div class="bar">{bar2}</div></div>
<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>덮는 몫</th><th>전체 누적</th><th>낱말 100개당 %p</th><th class="grp">지금 회화 {tot}편에서 아는 낱말(누적)</th></tr></thead><tbody>{trow}</tbody></table></div>
<p class="mut" style="margin-top:10px">학습 범위는 1~{E[4]}위이고, 그 뒤는 학습범위 밖입니다.</p>
<p class="mut" style="margin-top:6px">끊는 법: L0는 전체의 60%. L1은 L0를 뺀 나머지의 55%. L2 · L3는 L0 · L1을 뺀 나머지의 60 · 70%. 세는 단위는 낱말이고, 빈도표의 낱말 꼴 가운데 사전에 실린 것만 셌습니다(조사가 붙은 꼴은 떼어 합침). 사전에 없는 꼴(조각·오타·사람 이름)은 뺐고 뺀 몫은 전체 낱말의 {L["excl"]}%입니다. 남은 낱말은 {L["types"]:,}개입니다.</p>
<h2 style="margin-top:22px">구간별 특징</h2><div class="tw"><table><thead><tr><th>구간</th><th style="text-align:left">성격</th><th style="text-align:left">어떤 낱말인가</th><th style="text-align:left">보기</th></tr></thead><tbody>{frow}</tbody></table></div></section>
<section><h2>그래프 1 — L0 포함, 전체 낱말로</h2><div class="fig">{chart(0, c0, [E[1]], ['c0', 'c4'], 'L0 포함')}<div class="leg"><span><span class="dot c0"></span>L0</span><span><span class="dot c4"></span>그 뒤</span></div></div>
<p class="mut" style="margin-top:8px">세로는 전체 말에서 차지하는 누적 몫입니다. 낱말 {E[1]}개가 {rows[0]["cum"]:.0f}%를 덮습니다.</p></section>
<section><h2>그래프 2 — L0 제외, {E[1] + 1}위부터 남은 낱말로</h2><div class="fig">{chart(E[1], c1, [E[2]], ['c2', 'c4'], 'L0 제외')}<div class="leg"><span><span class="dot c2"></span>L1</span><span><span class="dot c4"></span>그 뒤</span></div></div>
<p class="mut" style="margin-top:8px">L0가 덮는 {rows[0]["cum"]:.0f}%를 빼고 남은 {100 - rows[0]["cum"]:.0f}%를 100%로 놓았습니다. 그 55%에 닿는 {E[2]}위가 L1의 끝입니다.</p></section>
<section><h2>그래프 3 — L0 · L1 제외, {E[2] + 1}위부터 남은 낱말로</h2><div class="fig">{chart(E[2], c2, E[3:5], ['c3', 'c5', 'c4'], 'L0·L1 제외')}<div class="leg"><span><span class="dot c3"></span>L2</span><span><span class="dot c5"></span>L3</span><span><span class="dot c4"></span>학습범위 밖</span></div></div>
<p class="mut" style="margin-top:8px">L0 · L1이 덮는 {rows[1]["cum"]:.0f}%를 빼고 남은 {100 - rows[1]["cum"]:.0f}%를 100%로 놓았습니다. 60%와 70%에서 끊어 L2 · L3가 됩니다.</p></section>
<section><h2>낱말 목록 — {E[4]}위가 기준</h2>
<p class="mut">{E[4] + 1}위부터는 「학습범위 밖」으로 두었습니다. 학습 범위 안에서 가르치지 않을 낱말을 고르는 일은 아직 하지 않아 「제외」 표시가 없습니다. 뜻과 읽기가 비어 있는 낱말 {nogloss}개는 앱 단어장에 아직 없는 낱말입니다.</p>
<div style="margin-top:14px">{lists}</div></section>
<section><h2>L0 자주 쓰는 문장 — {NL0}문장</h2>
<p class="mut">미얀마 사람이 가장 많이 쓰는 문장입니다. L0 낱말 {L0["l0_total"]}개 가운데 {L0["l0_used"]}개가 문장에 나오고, 문장 속 낱말의 {L0["l0_tok_pct"]}%가 L0 낱말입니다. 원어민 검수 없이 앱에 넣은 초안입니다.</p>
<div style="margin-top:14px">{l0list}</div></section>
</main>'''
open(sys.argv[1], 'w', encoding='utf-8').write(page)
print(len(page), dict(C), {l: (pl[l]['words'], pl[l]['met'], pl[l]['anywhere']) for l in LV}, '뜻 없는 낱말', nogloss)
