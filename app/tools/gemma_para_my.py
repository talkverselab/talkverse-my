#!/usr/bin/env python3
"""새 회화 밑글(Claude) → GB10 젬마 바꿔 말하기(uk 공지 12-03: Claude 밑글 → 젬마 → Claude 검토 → Gemini 검수 → 저장. 본문은 젬마 문장).
  python3 tools/gemma_para_my.py <id> [<id>…]   # <git>/data/review/newdlg/draft/<id>.md → para/<id>.json {id, title, lines:[{n, sp, src, ko, v:[변형 2개]}], expr}
한 번에 한 편만, 제한 시간 30분, 실패하면 5분 뒤 다시(세 번까지). 서버 설정·모델은 건드리지 않는다(다른 서비스 것)."""
import json, os, re, sys, time, urllib.request
ND = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/data/review/newdlg'
URL = 'http://100.84.94.23:11434/api/chat'; MODEL = 'gemma4:31b-it-qat'
SYS = '''You are a native Burmese (Yangon colloquial) dialogue editor. For each numbered line of the dialogue, write 2 paraphrases in Burmese: same meaning, same speaker, same politeness level and gendered forms (keep ကျွန်တော်/ခင်ဗျာ/ဗျ, ကျွန်မ/ရှင်, ငါ/မင်း exactly as the source uses them), natural spoken Yangon Burmese, about the same length, a sentence a real person would say aloud. Burmese script only (no Latin, no other scripts). Put a space between words and particles like the source (e.g. မ သိ ဘူး ။). End sentences with ။ . Do not paraphrase names. Reply with JSON only: [{"n":1,"v":["…","…"]}, …] — one object per line, no commentary.'''


def parse(i):
    title, lines, expr = '', [], []
    for l in open(f'{ND}/draft/{i}.md', encoding='utf-8'):
        c = [x.strip() for x in l.strip().split('|')]
        if c[0] == '제목': title = c[1]
        elif c[0] == '표현': expr.append(dict(my=c[1], ko=c[2], use=c[3] if len(c) > 3 else ''))
        elif c[0].isdigit(): lines.append(dict(n=int(c[0]), sp=c[1], src=c[2], ko=c[3]))
    return title, lines, expr


def ask(lines):
    body = dict(model=MODEL, stream=False, think=False, options=dict(temperature=0.7, num_ctx=4096),
                messages=[dict(role='system', content=SYS), dict(role='user', content='\n'.join(f"{x['n']}. {x['sp']}: {x['src']}  (meaning: {x['ko']})" for x in lines))])
    r = urllib.request.urlopen(urllib.request.Request(URL, json.dumps(body).encode(), {'Content-Type': 'application/json'}), timeout=1800)
    t = json.load(r)['message']['content']
    try:
        return json.loads(re.search(r'\[.*\]', t, re.S).group(0))
    except Exception:   # 배열이 줄마다 따로 오거나 뒤에 군말이 붙은 답 — 줄 객체만 하나씩 건진다(12-03)
        out = [json.loads(m) for m in re.findall(r'\{\s*"n"\s*:\s*\d+\s*,\s*"v"\s*:\s*\[[^\]]*\]\s*\}', t)]
        if not out: raise
        return out


for i in sys.argv[1:]:
    title, lines, expr = parse(i); t0 = time.time()
    for k in range(3):
        try:
            v = {int(x['n']): [s.strip() for s in x['v']][:2] for x in ask(lines)}; break
        except Exception as e:
            print(i, '실패', str(e)[:100], flush=True); v = None
            if k < 2: time.sleep(300)
    if v is None: continue
    for x in lines: x['v'] = v.get(x['n'], [])
    json.dump(dict(id=i, title=title, lines=lines, expr=expr), open(f'{ND}/para/{i}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print(i, 'OK', len(lines), '줄', sum(len(x['v']) for x in lines), '변형', int(time.time() - t0), '초', flush=True)
