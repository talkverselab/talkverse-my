# -*- coding: utf-8 -*-
"""Grok 요청 한 건: 새 챗(또는 기존 챗) → 첨부 → 프롬프트 전송 → 응답 대기 → 생성 그림·글 저장.
2026-11-09 다시 만듦(예전 scratchpad 판이 세션 재시작으로 사라짐 — 이제 ~/Hanja/tools 에 둔다).

  GROK_CDP_PORT=9333 /usr/bin/python3 tools/grok_req.py <요청문.md> <결과.jpg> [첨부 ...] [--chat <챗id>] [--wait 600]
- M6 에서 쓸 때: ssh -fN -L 9333:127.0.0.1:9222 macmini4 터널. 첨부는 M4 /tmp/grok_att/ 로 scp 한 뒤 그 경로로 붙인다
  (Chrome 이 M4 에서 돌기 때문에 DOM.setFileInputFiles 는 M4 경로를 받는다).
- 결과: <결과.jpg>(첫 생성 그림) + <결과 이름>_img.md(Grok 마지막 응답 글). 한도 문구면 종료 코드 3.
- 끝나면 연 탭을 닫는다(탭이 쌓여 CDP 가 멈춘 일 2026-11-03).
"""
import base64, json, os, subprocess, sys, time, urllib.request
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # 2026-11-09 ~/Hanja/tools 에서 복사(미얀마어앱, 기본 포트 9245)
import grok_cdp as G

LIMIT = ('한도에 도달', 'limit reached', 'Rate limit')


def new_tab(url):
    req = urllib.request.Request(G.BASE + '/json/new?' + url, method='PUT')
    return json.load(urllib.request.urlopen(req))


def close_tab(t):
    try:
        urllib.request.urlopen(G.BASE + '/json/close/' + t['id'])
    except Exception:
        pass


def download(src):
    """assets.grok.com 그림은 grok.com 에서 fetch 하면 CORS 로 빈 값 → 그림 주소를 새 탭으로 열어 같은 출처에서 받는다(2026-11-09 확인)."""
    t = new_tab(src)
    try:
        c = G.CDP(t)
        # 2026-11-22: 새 탭 fetch 가 빈 값 → 그림이 다 뜬 뒤 canvas 로 뽑는다(카자흐어앱 grok_req 방식)
        for _ in range(20):
            time.sleep(1)
            if c.ev("document.images.length&&document.images[0].complete&&document.images[0].naturalWidth>0"):
                break
        b64 = c.ev("(()=>{const i=document.images[0];if(!i)return '';const cv=document.createElement('canvas');cv.width=i.naturalWidth;cv.height=i.naturalHeight;cv.getContext('2d').drawImage(i,0,0);try{return cv.toDataURL('image/jpeg',0.95).split(',')[1]}catch(e){return ''}})()")
        return base64.b64decode(b64 or '')
    finally:
        close_tab(t)


def main():
    a = sys.argv[1:]
    opt = {}
    for k in ('--chat', '--wait', '--model'):
        if k in a:
            i = a.index(k); opt[k] = a[i + 1]; del a[i:i + 2]
    if a and a[0] == '--recover':  # 이미 그려진 그림만 받기: grok_req.py --recover <그림 주소> <결과.jpg>
        raw = download(a[1]); open(a[2] + '.dl', 'wb').write(raw)
        subprocess.run(['sips', '-s', 'format', 'jpeg', a[2] + '.dl', '--out', a[2]], check=True, capture_output=True); os.remove(a[2] + '.dl')
        print('저장', a[2], len(raw)); return
    req, out, atts = a[0], a[1], a[2:]
    wait = int(opt.get('--wait', 600))
    # 첨부 → M4 /tmp/grok_att
    remote = []
    if atts:
        subprocess.run(['ssh', 'macmini4', 'mkdir -p /tmp/grok_att'], check=True)
        for p in atts:
            subprocess.run(['scp', '-q', p, 'macmini4:/tmp/grok_att/'], check=True)
            remote.append('/tmp/grok_att/' + os.path.basename(p))
    url = 'https://grok.com/c/' + opt['--chat'] if '--chat' in opt else 'https://grok.com/'
    t = new_tab(url)
    try:
        c = G.CDP(t)
        c.call('Page.bringToFront')
        for _ in range(30):
            if c.ev("!!(%s)" % G.FIND):
                break
            time.sleep(1)
        if '--model' in opt:  # 2026-11-22 장면 컷 = 「빠른」(uk 순서) — 아니면 보내지 않음
            import grok_run as GR
            GR.MODEL = opt['--model']
            m = GR.ensure_model(c, t['id'])
            if opt['--model'] not in m:
                raise SystemExit('모델 선택 실패: %s' % m)
            print('모델', m)
        if remote:
            doc = c.call('DOM.getDocument', depth=-1, pierce=True)
            node = c.call('DOM.querySelector', nodeId=doc['root']['nodeId'], selector='input[type=file]')
            if not node.get('nodeId'):
                raise SystemExit('파일 입력 없음')
            c.call('DOM.setFileInputFiles', nodeId=node['nodeId'], files=remote)
            time.sleep(4 + 2 * len(remote))
            print('첨부', len(remote))
        n_img0 = c.ev("document.querySelectorAll('img').length")
        text = open(req, encoding='utf-8').read().strip()
        c.ev("(()=>{const e=%s;e.focus();return 1})()" % G.FIND)
        c.call('Input.insertText', text=text)
        time.sleep(1)
        for typ in ('keyDown', 'keyUp'):
            c.call('Input.dispatchKeyEvent', type=typ, key='Enter', code='Enter', windowsVirtualKeyCode=13, nativeVirtualKeyCode=13)
        time.sleep(3)
        left = c.ev("(()=>{const e=%s;return e?(e.value||e.innerText||'').trim().length:-1})()" % G.FIND)
        if left and left > 0:
            c.ev("(()=>{const b=[...document.querySelectorAll('button')].find(x=>/제출|Submit/.test(x.getAttribute('aria-label')||''));if(b){b.click();return 1}return 0})()")
            time.sleep(3)
        print('전송', c.ev('location.href'))
        # 대기: 생성 그림(큰 img)이 새로 생기고 응답이 멈추면 끝. 한도 문구면 3.
        t0 = time.time(); src = None; last = ''
        while time.time() - t0 < wait:
            time.sleep(10)
            body = c.ev("document.body.innerText.slice(-600)")
            if any(k in body for k in LIMIT) and time.time() - t0 > 15:
                tail = c.ev("document.body.innerText.slice(-300)")
                if any(k in tail for k in LIMIT):
                    print('LIMIT'); sys.exit(3)
            # 생성 그림만(첨부 미리보기도 assets.grok.com 이라 '/generated/' 로 가른다)
            src = c.ev("(()=>{const im=[...document.querySelectorAll('img')].filter(i=>i.src.includes('/generated/')&&i.naturalWidth>=512);return im.length?im[im.length-1].src:null})()")
            busy = c.ev("/생성 중|생각 중|Generating|Thinking|이미지 생성/.test(document.body.innerText.slice(-400))")
            if src and not busy and body == last:
                break
            last = body
        if not src:
            print('그림 없음', c.ev('location.href')); sys.exit(2)
        raw = download(src)
        if not raw:
            print('내려받기 실패', src); sys.exit(2)
        tmp = out + '.dl'
        open(tmp, 'wb').write(raw)
        subprocess.run(['sips', '-s', 'format', 'jpeg', tmp, '--out', out], check=True, capture_output=True)
        os.remove(tmp)
        md = os.path.splitext(out)[0] + '_img.md'
        reply = c.ev("(()=>{const m=[...document.querySelectorAll('[class*=message], [data-testid*=message]')];return m.length?m[m.length-1].innerText:document.body.innerText.slice(-1500)})()")
        open(md, 'w', encoding='utf-8').write('# Grok 응답 (%s)\n\n챗: %s\n요청문: %s\n\n%s\n' % (time.strftime('%Y-%m-%d %H:%M'), c.ev('location.href'), req, reply))
        print('저장', out, len(raw), 'bytes ·', md)
    finally:
        close_tab(t)


if __name__ == '__main__':
    main()
