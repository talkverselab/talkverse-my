#!/usr/bin/python3
"""Gemini 로그인 판정(uk 기준 2026-11-23): 화면에 계정 단추가 있고 「로그인」 단추가 0개일 때만 로그인.
gemini_pick 의 「PICKED 심층 분석」은 로그아웃에서도 나오므로 로그인 확인으로 쓰지 않는다.
  GEMINI_CDP_PORT=9245 /usr/bin/python3 tools/grok/gemini_login.py   출력: LOGGEDIN | LOGGEDOUT <근거> (종료 0 | 1)"""
import json, os, sys, time, urllib.request
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import grok_cdp as g
import websocket
P = os.environ.get('GEMINI_CDP_PORT', '9245'); g.PORT = P; g.BASE = 'http://127.0.0.1:' + P
v = json.load(urllib.request.urlopen(g.BASE + '/json/version'))['webSocketDebuggerUrl']
ws = websocket.create_connection(v.replace('localhost', '127.0.0.1'), timeout=30, suppress_origin=True)
ws.send(json.dumps({'id': 1, 'method': 'Target.createTarget', 'params': {'url': 'https://gemini.google.com/app', 'background': True}}))
while True:
    m = json.loads(ws.recv())
    if m.get('id') == 1: tid = m['result']['targetId']; break
r = 'LOGGEDOUT 판정 못 함'
try:
    c = g.CDP({'webSocketDebuggerUrl': f'ws://127.0.0.1:{P}/devtools/page/{tid}'})
    time.sleep(8)
    st = c.ev("""(()=>{const els=[...document.querySelectorAll('a,button')];
      const login=els.filter(e=>/^(로그인|Sign in)$/.test((e.innerText||'').trim())||/^(로그인|Sign in)$/.test((e.getAttribute('aria-label')||'').trim())).length;
      const acct=els.filter(e=>/Google 계정|Google Account/.test(e.getAttribute('aria-label')||'')).length;
      return JSON.stringify({login,acct})})()""")
    j = json.loads(st or '{}')
    r = 'LOGGEDIN' if j.get('acct', 0) > 0 and j.get('login', 1) == 0 else f"LOGGEDOUT 로그인단추 {j.get('login')} 계정단추 {j.get('acct')}"
finally:
    urllib.request.urlopen(g.BASE + '/json/close/' + tid).read()
print(r)
sys.exit(0 if r == 'LOGGEDIN' else 1)
