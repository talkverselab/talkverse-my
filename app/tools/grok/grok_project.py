#!/usr/bin/python3
"""Grok 프로젝트 「미얀마어 회화 재작성」에 고정 규칙(prompts/rewrite_rules_my.md 의 ``` 블록)을 지시 사항으로 넣는다(2026-11-09).
  GROK_CDP_PORT=9245 /usr/bin/python3 tools/grok/grok_project.py [--check | --force(규칙 문서를 고친 뒤 다시 넣기)]
프로젝트 주소 = prompts/grok_project_my.txt. --check 는 지시 사항이 들어 있는지만 본다. 연 탭은 닫는다."""
import json, re, sys, time, urllib.request
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
import grok_run as R
g = R.g
URL = (HERE / 'prompts/grok_project_my.txt').read_text().strip()
RULES = re.search(r'```\n(.*?)```', (HERE / 'prompts/rewrite_rules_my.md').read_text(encoding='utf-8'), re.S).group(1).strip()
LAST = ''
TA = "document.querySelector('[role=dialog] textarea') || [...document.querySelectorAll('textarea')].find(e=>/지침|지시/.test(e.placeholder||''))"


def pos(c, js):
    r = c.ev("(()=>{const e=%s;if(!e)return null;e.scrollIntoView({block:'center'});const b=e.getBoundingClientRect();return JSON.stringify({x:b.x+b.width/2,y:b.y+b.height/2})})()" % js)
    return json.loads(r) if r else None


def click(c, js):
    p = pos(c, js)
    if p: R.mouse(c, p['x'], p['y'])
    return bool(p)


def has_rules(c):
    """지시 사항은 화면에 안 보인다 → 편집 창을 열어 textarea 값을 보고 닫는다(Escape)."""
    c.call('Emulation.setFocusEmulationEnabled', enabled=True)
    urllib.request.urlopen(g.BASE + '/json/activate/' + tid)
    click(c, "[...document.querySelectorAll('button,a,[role=button]')].find(e=>/^(지시 사항 편집|지침 추가)$/.test((e.getAttribute('aria-label')||e.innerText).trim()))")
    time.sleep(3)
    v = c.ev("(()=>{const e=%s;return e?e.value:''})()" % TA) or ''
    for t in ('keyDown', 'keyUp'):
        c.call('Input.dispatchKeyEvent', type=t, key='Escape', code='Escape', windowsVirtualKeyCode=27)
    time.sleep(1)
    global LAST; LAST = v
    return '미얀마어 학습 앱' in v


tid = R.browser('Target.createTarget', url=URL, background=True)['targetId']
try:
    c = g.CDP({'webSocketDebuggerUrl': f'ws://127.0.0.1:{g.PORT}/devtools/page/{tid}'}); time.sleep(10)
    have = has_rules(c)
    if '--check' in sys.argv or (have and '--force' not in sys.argv):
        print('RULES', have, '최신' if LAST.strip() == RULES else '옛 판'); sys.exit(0 if have else 1)
    c.call('Emulation.setFocusEmulationEnabled', enabled=True)
    urllib.request.urlopen(g.BASE + '/json/activate/' + tid)
    ok = click(c, "[...document.querySelectorAll('button,a,[role=button]')].find(e=>/^(지시 사항 편집|지침 추가)$/.test((e.getAttribute('aria-label')||e.innerText).trim()))")
    time.sleep(3)
    p = pos(c, TA)
    if not (ok and p): print('NODIALOG'); sys.exit(2)
    R.mouse(c, p['x'], p['y']); time.sleep(0.5)
    c.ev("(()=>{const e=%s;e.focus();e.select()})()" % TA)
    c.call('Input.insertText', text=RULES); time.sleep(1)
    print('입력', c.ev("(%s).value.length" % TA), '/', len(RULES))
    click(c, "(()=>{let e=%s;for(let i=0;i<8&&e;i++){e=e.parentElement;const b=e&&[...e.querySelectorAll('button')].find(b=>b.innerText.trim()==='저장');if(b)return b}return null})()" % TA)
    time.sleep(4); c.call('Page.reload'); time.sleep(10)
    print('RULES', has_rules(c), '최신' if LAST.strip() == RULES else '옛 판')
finally:
    urllib.request.urlopen(g.BASE + '/json/close/' + tid).read()
