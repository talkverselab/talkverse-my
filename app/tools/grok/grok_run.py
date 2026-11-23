#!/usr/bin/python3
"""미얀마어 회화 Grok(전문가) 재작성 — 편마다 새 대화방 하나(GROK_PROMPT_GUIDE §0, 2026-11-09).
  GROK_CDP_PORT=9245 /usr/bin/python3 tools/grok/grok_run.py <편id> [...] [--room <grok 주소>] [--wait 600]
- Chrome = M4 ~/chrome-grok-my(9245). M6 에서는 먼저 터널: ssh -fN -L 9245:127.0.0.1:9245 macmini4
- 방 = Grok 프로젝트 「미얀마어 회화 재작성」(prompts/grok_project_my.txt, 지시 사항 = prompts/rewrite_rules_my.md — grok_project.py) 안의 새 대화.
- 모델: 새 대화를 열 때 「전문가」로 맞추고, 보내기 직전에 다시 확인 — 아니면 보내지 않고 FAIL(2026-11-09 사용자 지시).
- 편마다: 최소 요청문(tools/grok/rewrite_request.py) → 새 탭(백그라운드로 열고 모델 고를 때만 그 탭을 활성화) → 모델 「전문가」 →
  전송 → 답 대기 → 30초 뒤 다시 받기(새 대화에선 답 = 마지막 .response-content-markdown) → data/review/rewrite/<편id>_grok.md → 탭 닫기.
- 저장 파일이 이미 있으면 건너뜀. 한도 문구면 그 시각 +5분까지 기다렸다 같은 편을 다시(시각을 못 읽으면 30분).
- 그림·계정 주소(https://…)는 저장하지 않는다.
출력: 편마다 `OK <id> <턴줄수>/<요청 턴수> <초>` · `LIMIT …` · `FAIL <id> <이유>`. 마지막 FAIL 이 있으면 종료 코드 1."""
import datetime as dt, glob, json, os, re, sys, time, urllib.request
import websocket
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import grok_cdp as g
import rewrite_request as RQ

APP = os.path.dirname(os.path.dirname(HERE))
OUT = RQ.OUT
a = sys.argv[1:]
opt = {}
for k in ('--room', '--wait'):
    if k in a:
        i = a.index(k); opt[k] = a[i + 1]; del a[i:i + 2]
ROOM = opt.get('--room') or open(os.path.join(HERE, 'prompts/grok_project_my.txt')).read().strip()  # 프로젝트 「미얀마어 회화 재작성」(지시 사항 = 고정 규칙) 안의 새 대화
WAIT = int(opt.get('--wait', 180))  # 사용자 지시 2026-11-10 "그록 3분만, 넘어가면 대화방 중지 — 토큰 낭비": 보낸 뒤 3분 넘으면 생성 중지·FAIL
MODEL = '빠른'  # 사용자 지시 2026-11-18(uk 전달): 「빠른」 모드 — 11-09 「전문가」 지시를 바꿈
LIMIT_RE = re.compile(r'한도에 도달|한도|limit reached|Rate limit|사용량', re.I)
TIME_RE = re.compile(r'(\d{1,2}):(\d{2})')
ANS = "[...document.querySelectorAll('.response-content-markdown')].map(e=>e.innerText)"
BUSY = "!![...document.querySelectorAll('button')].find(e=>/응답 중지|Stop/.test(e.getAttribute('aria-label')||''))"


def browser(method, **params):
    v = json.load(urllib.request.urlopen(g.BASE + '/json/version'))['webSocketDebuggerUrl']
    ws = websocket.create_connection(re.sub(r'ws://[^/]+/', 'ws://127.0.0.1:%s/' % g.PORT, v), timeout=30, suppress_origin=True)
    ws.send(json.dumps({'id': 1, 'method': method, 'params': params}))
    while True:
        m = json.loads(ws.recv())
        if m.get('id') == 1:
            ws.close(); return m.get('result', m)


def mouse(c, x, y):
    c.call('Input.dispatchMouseEvent', type='mouseMoved', x=x, y=y)
    for t in ('mousePressed', 'mouseReleased'):
        c.call('Input.dispatchMouseEvent', type=t, x=x, y=y, button='left', clickCount=1, buttons=1)


def ensure_model(c, tid):
    """창이 뒤에 있으면 메뉴가 안 열린다 → 포커스 에뮬레이션 + 이 탭 활성화(스페인어앱 2026-11-09 방식)."""
    lab = lambda: c.ev("(document.getElementById('model-select-trigger')||{getAttribute:()=>''}).getAttribute('aria-label')") or ''
    for _ in range(3):
        if MODEL in lab():
            return lab()
        c.call('Emulation.setFocusEmulationEnabled', enabled=True)
        try:
            urllib.request.urlopen(g.BASE + '/json/activate/' + tid, timeout=5)
        except Exception:
            pass
        r = json.loads(c.ev("JSON.stringify(document.getElementById('model-select-trigger').getBoundingClientRect())"))
        mouse(c, r['x'] + r['width'] / 2, r['y'] + r['height'] / 2); time.sleep(2)
        pos = c.ev("(()=>{const e=[...document.querySelectorAll('[role=menuitem],[role=menuitemradio],[role=menuitemcheckbox],[role=option]')].find(e=>e.innerText.trim().startsWith('%s'));if(!e)return null;const b=e.getBoundingClientRect();return JSON.stringify({x:b.x+b.width/2,y:b.y+b.height/2})})()" % MODEL)
        if pos:
            p = json.loads(pos); mouse(c, p['x'], p['y']); time.sleep(2)
    return lab()


def clean(txt):
    return re.sub(r'https?://\S+', '', txt).strip() + '\n'


def one(eid):
    path = glob.glob(f'{APP}/assets/data/dialogues/R*/*/{eid}.json')
    if not path:
        return 'FAIL %s 편 파일 없음' % eid
    e = json.load(open(path[0], encoding='utf-8'))
    dst = OUT / f'{eid}_grok{RQ.SUFFIX}.md'
    if dst.exists() and dst.stat().st_size > 200:
        return 'SKIP %s' % eid
    OUT.mkdir(parents=True, exist_ok=True)
    text = RQ.build(e).strip()
    t0 = time.time()
    tid = browser('Target.createTarget', url=ROOM, background=True)['targetId']
    try:
        c = g.CDP({'webSocketDebuggerUrl': f'ws://127.0.0.1:{g.PORT}/devtools/page/{tid}'})
        for _ in range(40):
            time.sleep(1)
            if c.ev("!!document.querySelector('.ProseMirror')") and c.ev("!!document.getElementById('model-select-trigger')"):
                break
        else:
            return 'FAIL %s 입력창 없음 %s' % (eid, c.ev('location.href'))
        m = ensure_model(c, tid)
        if MODEL not in m:
            return 'FAIL %s 모델 선택 실패(%s)' % (eid, m)
        # 보내기 직전에 한 번 더 확인(사용자 지시 2026-11-09 "전문가 모드인지 확인하고 아니면 전문가모드로")
        m = c.ev("(document.getElementById('model-select-trigger')||{getAttribute:()=>''}).getAttribute('aria-label')") or ''
        if MODEL not in m:
            m = ensure_model(c, tid)
            if MODEL not in m:
                return 'FAIL %s 보내기 직전 모델이 %s' % (eid, m)
        print('  model', eid, m, flush=True)
        c.ev("document.querySelector('.ProseMirror').focus()")
        c.call('Input.insertText', text=text); time.sleep(1)
        c.ev("(()=>{const b=[...document.querySelectorAll('button')].find(e=>/^(제출|보내기|Submit|Send)$/.test(e.getAttribute('aria-label')||''));if(b)b.click()})()")  # 프로젝트 화면은 「보내기」
        time.sleep(3)
        if (c.ev("document.querySelector('.ProseMirror').innerText.trim().length") or 0) > 5:
            p = c.ev("(()=>{const b=[...document.querySelectorAll('button')].find(e=>/^(제출|보내기)$/.test(e.getAttribute('aria-label')||''));if(!b)return null;const r=b.getBoundingClientRect();return JSON.stringify({x:r.x+r.width/2,y:r.y+r.height/2})})()")
            if p:
                p = json.loads(p); mouse(c, p['x'], p['y']); time.sleep(3)
        if (c.ev("document.querySelector('.ProseMirror').innerText.trim().length") or 0) > 5:
            for typ in ('keyDown', 'keyUp'):
                c.call('Input.dispatchKeyEvent', type=typ, key='Enter', code='Enter', windowsVirtualKeyCode=13, nativeVirtualKeyCode=13)
            time.sleep(3)
        if (c.ev("document.querySelector('.ProseMirror').innerText.trim().length") or 0) > 5:
            return 'FAIL %s 전송 안 됨' % eid
        got, stable, last, reloaded = None, 0, '', 0
        t0 = time.time()  # 3분은 보낸 순간부터
        while time.time() - t0 < WAIT:
            time.sleep(8)
            tail = (c.ev("document.body.innerText.slice(-1500)") or '')
            els = c.ev(ANS) or []
            if not els and LIMIT_RE.search(tail):
                mm = TIME_RE.search(tail)
                return 'LIMIT %s %s' % (mm.group(0) if mm else '?', re.sub(r'\s+', ' ', tail[-200:]))
            busy = c.ev(BUSY)
            cur = els[-1] if els else ''  # 새 대화의 답 = 마지막 .response-content-markdown(질문은 이 클래스가 아님, 2026-11-09 확인)
            if not busy and cur and 'Grok 응답 완료' in tail and '추천 표현' not in cur and reloaded < 2:
                # 응답은 끝났는데 화면에 앞 몇 줄만 그려진 경우(프로젝트 대화, 2026-11-09) → 새로 고치면 전체가 보인다
                c.call('Page.reload'); reloaded += 1; time.sleep(10); continue
            done = '추천 표현' in cur and len(re.findall(r'감정\s*[:：]', cur)) >= len(e['turns'])  # 끝까지 와야 저장(15:07 2줄에서 잘린 저장 사고)
            if cur and not busy and len(cur) > 200 and cur == last and (done or time.time() - t0 > WAIT - 30):
                stable += 1
                if stable >= 2:
                    got = cur; break
            else:
                stable = 0
            last = cur
        if not got:
            hit = c.ev("""(()=>{const b=[...document.querySelectorAll('button')].find(e=>/중지|stop/i.test((e.getAttribute('aria-label')||'')+' '+e.innerText));if(b){b.click();return 'button'}return ''})()""")
            if not hit:
                for typ in ('keyDown', 'keyUp'):
                    c.call('Input.dispatchKeyEvent', type=typ, key='Escape', code='Escape', windowsVirtualKeyCode=27, nativeVirtualKeyCode=27)
            time.sleep(2)
            return 'FAIL %s 3분 초과 — 생성 중지(%s)' % (eid, hit or 'escape')
        time.sleep(30)  # 저장본이 중간에 잘린 경우가 있어 다시 받는다(GROK_PROMPT_GUIDE §0)
        els = c.ev(ANS) or []
        if els and len(els[-1]) >= len(got):
            got = els[-1]
        chat = c.ev('location.pathname')
        dst.write_text(f'<!-- Grok 빠른 대사 작성(모델 확인: {m}) {dt.datetime.now():%Y-%m-%d %H:%M} · 대화 {chat} -->\n' + clean(got), encoding='utf-8')
        n = len(re.findall(r'^\s*\**\d+\s*\**\s*[ABC]\s*:', got, re.M))
        return 'OK %s %d/%d %ds [%s]' % (eid, n, len(e['turns']), time.time() - t0, m)
    finally:
        try:
            urllib.request.urlopen(g.BASE + '/json/close/' + tid, timeout=10).read()
        except Exception:
            pass


if __name__ == '__main__':
    fails = 0
    for eid in a:
        for attempt in range(3):
            r = one(eid)
            print(r, flush=True)
            if r.startswith('LIMIT') and os.environ.get('GROK_STOP_ON_LIMIT'):
                print('LIMIT — 멈춤(uk 11-23: 한도 경고면 바로 멈추고 알림)', flush=True); sys.exit(3)
            if r.startswith('LIMIT'):
                mm = TIME_RE.search(r[6:12])
                now = dt.datetime.now()
                if mm:
                    tgt = now.replace(hour=int(mm.group(1)), minute=int(mm.group(2)), second=0) + dt.timedelta(minutes=5)
                    if tgt < now:
                        tgt += dt.timedelta(days=1)
                else:
                    tgt = now + dt.timedelta(minutes=30)
                print('  wait until', tgt.strftime('%H:%M'), flush=True)
                time.sleep(max(60, (tgt - now).total_seconds()))
                continue
            break
        fails += r.startswith('FAIL')
    sys.exit(1 if fails else 0)
