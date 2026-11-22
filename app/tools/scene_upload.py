#!/usr/bin/python3
"""미얀마어 장면 컷을 Cloudflare R2(talkverse-art) + D1(talkverse-db.art_scenes)에 직접 올린다(사용자 지시 2026-11-03, uk 세션이 더는 ja 를 쓸어 올리지 않음).
규칙 = talkverse-uk tools/grok_art.py scene(): 원본 가로 1000 이상·3:2(±5%)만, webp q86 원본 크기 → scene/my/<ep>/cut<N>.webp, 가로 584 → cut<N>_584.webp,
D1 INSERT OR REPLACE(키에 ?v= 붙이지 않음 — 매니페스트가 sha1 앞 8자리로 붙인다). D1 의 sha1 과 같으면 건너뜀.
  /usr/bin/python3 tools/scene_upload.py [편id ...]   (없으면 data/review/scenes 의 <편id>_<컷>.jpg 전부) — 힌디어앱 것을 옮김(2026-11-22), 원본은 git 루트 data/review/scenes 평면 폴더
운영 R2·D1 에 쓰므로 실행은 사용자 승인 뒤(2026-11-03 자동 모드가 막음)."""
import datetime, hashlib, json, os, re, subprocess, sys, tempfile
ART = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), 'data/review/scenes')
CWD = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = ['npx', '-y', 'wrangler@4']


def wr(args):
    return subprocess.run(W + args, cwd=CWD, capture_output=True, text=True)


def d1_sha():
    r = wr(['d1', 'execute', 'talkverse-db', '--remote', '--json', '--command', "SELECT episode,cut,sha1 FROM art_scenes WHERE lang='my'"])
    rows = json.loads(r.stdout)[0]['results']
    return {(x['episode'], int(x['cut'])): x['sha1'] for x in rows}


def size(p):
    o = subprocess.run(['sips', '-g', 'pixelWidth', '-g', 'pixelHeight', p], capture_output=True, text=True).stdout.split()
    return int(o[o.index('pixelWidth:') + 1]), int(o[o.index('pixelHeight:') + 1])


def main():
    files = {}
    for fn in sorted(os.listdir(ART)):
        m = re.fullmatch(r'(r\d_[a-z]+_[a-z]\d+(?:_f)?)_(\d)\.jpg', fn)
        if m:
            files.setdefault(m.group(1), []).append((int(m.group(2)), os.path.join(ART, fn)))
    eps = sys.argv[1:] or sorted(files)
    have = d1_sha()
    sql, n_up, n_skip, bad = [], 0, 0, []
    tmp = tempfile.mkdtemp()
    now = datetime.datetime.utcnow().strftime('%Y-%m-%d %H:%M:%S')
    for ep in eps:
        if not re.fullmatch(r'[A-Za-z0-9_]+', ep):
            bad.append(ep); continue
        for n, src in files.get(ep, []):
            sha = hashlib.sha1(open(src, 'rb').read()).hexdigest()
            if have.get((ep, n)) == sha:
                n_skip += 1; continue
            w, h = size(src)
            if w < 1000 or abs(w / h - 1.5) > 0.075:
                bad.append(f'{os.path.basename(src)} {w}x{h}'); continue
            big, small = os.path.join(tmp, f'{ep}_{n}.webp'), os.path.join(tmp, f'{ep}_{n}_584.webp')
            subprocess.run(['cwebp', '-quiet', '-q', '86', src, '-o', big], check=True)
            subprocess.run(['cwebp', '-quiet', '-q', '86', '-resize', '584', '0', src, '-o', small], check=True)
            k1, k2 = f'scene/my/{ep}/cut{n}.webp', f'scene/my/{ep}/cut{n}_584.webp'
            for k, f in ((k1, big), (k2, small)):
                r = wr(['r2', 'object', 'put', f'talkverse-art/{k}', '--file', f, '--content-type', 'image/webp', '--remote'])
                if r.returncode != 0:
                    print('R2 실패', k, r.stderr[-300:], flush=True); sys.exit(1)
            sql.append(f"INSERT OR REPLACE INTO art_scenes (lang, episode, cut, key_1168, key_584, w, h, sha1, created_at) "
                       f"VALUES ('my','{ep}',{n},'{k1}','{k2}',{w},{h},'{sha}','{now}');")
            n_up += 1
            print('UP', ep, n, flush=True)
    if sql:
        f = os.path.join(tmp, 'x.sql')
        open(f, 'w').write('\n'.join(sql) + '\n')
        r = wr(['d1', 'execute', 'talkverse-db', '--remote', '--file', f, '-y'])
        if r.returncode != 0:
            print('D1 실패', r.stderr[-400:], flush=True); sys.exit(1)
    print(f'DONE 올림 {n_up} · 같아서 건너뜀 {n_skip} · 규격 밖 {len(bad)}', ' '.join(bad[:10]), flush=True)


main()
