#!/usr/bin/env python3
"""편 JSON → Grok 재작성 요청문(최소형, 2026-11-09 사용자 지시 "프롬프터 최소화").
고정 규칙은 Grok 프로젝트 「미얀마어 회화 재작성」 지시 사항(prompts/rewrite_rules_my.md, grok_project.py 가 넣음)에 한 번만 — 편마다는
  첫 줄 `전부 새로 쓰기(초안과 같은 어절 3개 이상 이어지면 다시) — <id> | <레벨> | <장면> | B=<인물·성격>` + 초안 `번호 화자: 미얀마어 / 한국어` 만 보낸다(독음·note·태그 없음).
  python3 tools/grok/rewrite_request.py <편.json> [...]   → <git 루트>/data/review/rewrite/<편id>_grok_prompt.md (경로 출력)
  --stdout 이면 파일 대신 표준 출력."""
import json, os, re, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
GIT = HERE.parents[2]  # my/
OUT = GIT / 'data/review/rewrite'
REG = {'casual': '친구·연인 사이 평서(ပါ 생략, 한국어는 반말)', 'chat': '바이버 채팅(평서·줄임말·이모지)',
       'polite': '처음 보는 사이·가게(정중 ပါ, 한국어는 존댓말)', 'mixed': '처음엔 정중(ပါ), 가까워지며 평서'}
LEVEL = {'R1': ('왕초보~초보(쉬운 단어 위주, 한 턴 1~2문장)', '9어절 이하(공백 덩어리 기준, 한 단어 단답은 반전·마지막 턴만)'),
         'R2': ('중급 입문(R1 보다 한 걸음 — 일상 단어 위주, 한 턴 1~2문장)', '12어절 이하'),
         'R3': ('고급(자연스러운 속도의 구어, 한 턴 1~3문장)', '길이 제한 없음(그래도 구어답게 짧게)')}
# 고정 인물(CHARACTERS.md) — B 성격 한 줄
CAST = {'အဲလက်စ်': '학습자 「알렉스」(အဲလက်စ် — 이름 고정, 국적·성별 비고정, 호기심 많음)',
        'စုစု': '수수(စုစု, 20대 초 여 — 다정하고 잘 웃는 찻집 단골, 친구 챙기기 담당)',
        'မေ': '메(မေ, 20대 중 여 — 빠르고 똑 부러지는 사무직, 휴대폰을 손에서 안 놓음, 농담에 바로 받아침, 연애에서 먼저 다가감)',
        'ကိုကို': '코코(ကိုကို, 20대 초 남 — 느긋한 먹보, 길거리 음식 박사, 말이 짧음)',
        'ဇော်': '조(ဇော်, 20대 중 남 — 솔직·직진, 시내 안내하는 듬직한 친구, 무심한 듯 다정)'}


# 편마다 보내는 인물 한 줄(규칙 본문에 고정 인물 설명이 있으므로 짧게)
SHORT = {'စုစု': '수수(다정·찻집 단골)', 'မေ': '메(똑 부러진 사무직, 먼저 다가감)', 'ကိုကို': '코코(느긋한 먹보, 말 짧음)', 'ဇော်': '조(직진·무심한 듯 다정)'}
REG_SHORT = {'polite': '정중', 'casual': '평서', 'chat': '채팅', 'mixed': '정중→평서'}


ROUND = int(__import__('os').environ.get('GROK_ROUND', '1'))  # 2 = Gemini 검수 반영(2026-11-19 사용자 지시 「1 2 3 진행」)
SUFFIX = '' if ROUND == 1 else f'{ROUND}'
REVIEW = GIT / 'data/review/dialogues'
CAT = {'①': '문법', '②': '안 쓰는 말', '③': '말투', '④': '뜻 안 맞음', '⑤': '오해 소지'}


def findings(eid):
    """Gemini 답에서 「몇 줄 · 무엇 → 무엇」만 — 괄호 속 한국어 설명·예문은 뺀다(uk 전달: Grok 이 한국어를 직역하지 않게)."""
    f = REVIEW / f'{eid}_gemini.md'
    if not f.exists():
        return []
    out, cat = [], ''
    for l in f.read_text(encoding='utf-8').splitlines():
        l = l.strip()
        m = re.match(r'^\**\s*([①②③④⑤])', l)
        if m:
            cat = CAT[m.group(1)]; continue
        if not cat or not re.search('[\u1000-\u109f]', l):
            continue
        # 괄호 속 미얀마어 고칠 말(→ ...)은 남기고 한국어 설명만 뺀다(11-23 Neon 답은 고칠 말이 괄호 안에 있음)
        l = re.sub(r'\s*\(([^)]*)\)', lambda m: (' → ' + ' / '.join(re.findall('[\u1000-\u109f][\u1000-\u109f ]*[\u1000-\u109f]|[\u1000-\u109f]', m.group(1)))) if re.search('[\u1000-\u109f]', m.group(1)) else '', l)
        l = re.sub(r"[‘'][^’']*[가-힣][^’']*[’']", '', l)
        l = re.sub(r'[가-힣][가-힣 ,.·~「」"]*', lambda x: x.group(0) if re.match(r'^\d*줄', x.group(0)) else '', l)
        l = re.sub(r"[‘’'\"()]", '', l).replace('→ /', '→ ').replace('/→', '→')
        l = re.sub(r'\s+', ' ', re.sub(r'^[-*\s]+', '', l)).strip(' :/→')
        if re.search('[\u1000-\u109f]', l):
            out.append(f'[{cat}] {l}')
    return out


SKELETON = True  # 2026-11-18 부터 뼈대만(옛 방식 = False)


def who(v):
    return SHORT.get(v, v + '(조연)')


OFFBEAT = GIT / 'data/review/write/offbeat_check_01.md'  # 일상과 동떨어진 편 표(| 편 id | 문제 | 고칠 방향 |) — 2026-11-09 사용자 지시 "일상이 먼저"


def fixes():
    d = {}
    if OFFBEAT.exists():
        for l in OFFBEAT.read_text(encoding='utf-8').splitlines():
            m = re.match(r'^\|\s*(r\d_[a-z]+_[a-z]\d+)\s*\|[^|]*\|\s*(.+?)\s*\|$', l)
            if m: d[m.group(1)] = m.group(2)
    return d


def build(e):
    fix = fixes().get(e['id'])
    others = ' '.join(f"{k}={who(v)}" for k, v in e['speakers'].items() if k != 'A')
    head = f"전부 새로 쓰기(초안과 같은 어절 3개 이상 이어지면 다시) — {e['id']} | {e.get('region', 'R1')} | {e['scene']} · 말투 {REG_SHORT.get(e.get('register'), e.get('register', ''))} · 반전 턴 {e.get('twist')}({e.get('twist_type')}) | {others}"
    if fix:
        head += '\n현실적으로 고칠 것: ' + fix
    if ROUND >= 2:
        head = head.split(' — ', 1)
        head = '검수 반영해 대사 다시 쓰기(지난 네 대사 + 원어민 검수 지적 — 지적 줄은 고치고 나머지도 더 자연스럽게, 턴 수·화자·반전 자리 그대로, 「초안과 다르게 쓴 이유」 칸은 고친 점) — ' + head[-1]
        if e.get('goal'):
            head += '\n목표: ' + e['goal']
        body = '\n'.join(f"{t['num']} {t['speaker']}: {t['my']}" + (' / 반전' if t['num'] == e.get('twist') else '') for t in e['turns'])
        fx = findings(e['id'])
        if os.environ.get('GROK_EXTRA'):
            head += '\n꼭 지킬 것: ' + os.environ['GROK_EXTRA']
        return head + '\n지난 대사:\n' + body + ('\n검수 지적:\n' + '\n'.join(fx) if fx else '')
    if SKELETON:
        # 2026-11-18 uk 전달·사용자 지시: Claude 는 초안(상황·인물·반전·단어 배치)까지 — 대사·뜻 칸은 비운 뼈대만 보낸다(대사째 주면 「빠른」 모드가 베낌)
        head = head.replace('전부 새로 쓰기(초안과 같은 어절 3개 이상 이어지면 다시)', '대사 새로 쓰기(초안 대사는 비움 — 「초안과 다르게 쓴 이유」 칸은 -)')
        if e.get('goal'):
            head += '\n목표: ' + e['goal']
        if e.get('expressions'):
            head += '\n넣을 표현: ' + '; '.join(e['expressions'])
        return head + '\n' + '\n'.join(
            f"{t['num']} {t['speaker']}: ___" + (f" / 넣을 낱말 {','.join(t['new'])}" if t.get('new') else '') + (' / 반전' if t['num'] == e.get('twist') else '')
            for t in e['turns'])
    return head + '\n' + '\n'.join(f"{t['num']} {t['speaker']}: {t['my']} / {t['ko']}" for t in e['turns'])


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    for p in args:
        e = json.load(open(p, encoding='utf-8'))
        txt = build(e)
        if '--stdout' in sys.argv:
            print(txt); continue
        OUT.mkdir(parents=True, exist_ok=True)
        out = OUT / f"{e['id']}_grok{SUFFIX}_prompt.md"
        out.write_text(txt, encoding='utf-8'); print(out)
