#!/usr/bin/env python3
"""성조연습 낱말 본보기 음성(사용자 결정 2026-11-29 「응」) — 낱말 160개 × 남(Thiha)·여(Nilar).
assets/data/tone_drill.json 의 낱말 n → 편 `tone_drill` 의 턴 n. 앱(dialogue_audio.lineOf)이 대사(미얀마어)가 같을 때만 녹음을 쓴다.
R2 `audio/my/tone_drill/<n 3자리>_<m|f>.mp4` + D1 `audio_lines`(편 tone_drill 줄만 지우고 다시 넣음 — 다른 150편은 건드리지 않음).

  doppler run -p keys -c prd -- python3 tools/tts/tone_words.py <작업폴더> [--upload]   # 01~07시에만(음성 원칙)
  python3 tools/tts/tone_words.py <작업폴더> --dry                                   # 낱말 목록만
낱말은 또렷하게 듣도록 조금 느리게(-12%) 읽는다. 키는 환경 변수로만 받는다."""
import datetime, hashlib, json, os, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from xml.sax.saxutils import escape

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import azure_tts as A  # synth()
import pack as P       # TRIM·W·put

ROOT = Path(__file__).resolve().parents[2]
EP = 'tone_drill'
VOICE = {'m': ('am', A.MALE), 'f': ('af', A.FEMALE)}


def words():
    d = json.load(open(ROOT / 'assets/data/tone_drill.json', encoding='utf-8'))
    out = {}
    for c in d['combos']:
        for r in c['rounds']:
            for w in r['words']:
                out[w['n']] = w
    return [out[k] for k in sorted(out)]


def l0_sentences():
    """L0 자주 쓰는 문장(assets/data/l0_sentences.json) — 편 `l0`, 턴 = 문장 번호 n. `--set l0` 로 고른다(사용자 12-02 「음성도 바로 반영」)."""
    return json.load(open(ROOT / 'assets/data/l0_sentences.json', encoding='utf-8'))['sentences']


def run(*a):
    subprocess.run(a, check=True, capture_output=True)


def main():
    a = [x for x in sys.argv[1:] if not x.startswith('--')]
    global EP
    L0 = '--set' in sys.argv and sys.argv[sys.argv.index('--set') + 1] == 'l0'
    a = [x for x in a if x != 'l0']
    EP = 'l0' if L0 else 'tone_drill'
    work = Path(a[0]).expanduser() / EP; work.mkdir(parents=True, exist_ok=True)
    W = l0_sentences() if L0 else words(); print(len(W), '문장' if L0 else '낱말', flush=True)
    RATE, LO, HI = ('-5%', 350, 9000) if L0 else ('-12%', 350, 3000)
    if '--dry' in sys.argv:
        for w in W[:5] + W[-2:]:
            print(w['n'], w['my'], w['rd'], w['ko'])
        return
    h = datetime.datetime.now().hour
    if not 1 <= h < 7:
        sys.exit(f'{h}시 — 음성은 01~07시에만')
    key, region = os.environ.get('AZURE_SPEECH_KEY'), os.environ.get('AZURE_SPEECH_REGION', 'koreacentral')
    if not key:
        sys.exit('AZURE_SPEECH_KEY 없음 — doppler run 으로 실행')
    tmp = tempfile.mkdtemp(); rows = []; bad = []

    def one(job):
        w, g = job; spk, voice = VOICE[g]
        wav = work / f"{w['n']:03d}_{g}.wav"
        if not wav.exists() or wav.stat().st_size < 2000:
            body = (f"<speak version='1.0' xml:lang='my-MM'><voice name='{voice}'><prosody rate='{RATE}'>"
                    f"{escape(w['my'])}</prosody></voice></speak>")
            for k in range(6):          # 429(요청 잦음)면 쉬었다 다시 — 4개씩 한꺼번에 보내면 막힌다(12-02)
                try:
                    wav.write_bytes(A.synth(body, key, region)); break
                except Exception:
                    if k == 5: raise
                    time.sleep(15 * (k + 1))
            time.sleep(0.4)
        t = f"{tmp}/{w['n']:03d}_{g}.wav"; run('ffmpeg', '-y', '-i', str(wav), '-af', P.TRIM, '-ar', '24000', '-ac', '1', t)
        if os.path.getsize(t) < 1000:
            run('ffmpeg', '-y', '-i', str(wav), '-ar', '24000', '-ac', '1', t)
        f = f"{tmp}/{w['n']:03d}_{g}.mp4"
        run('ffmpeg', '-y', '-i', t, '-af', 'adelay=80,apad=pad_dur=0.15,loudnorm=I=-18:TP=-1.5:LRA=11,aresample=44100', '-ac', '1',
            '-c:a', 'aac', '-b:a', '80k', '-movflags', '+faststart', '-f', 'mp4', '-map_metadata', '-1', f)
        ms = int(float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', f],
                                      capture_output=True, text=True).stdout) * 1000)
        return dict(turn=w['n'], voice=g, speaker=spk, emotion='neutral', key=f"audio/my/{EP}/{w['n']:03d}_{g}.mp4",
                    sha1=hashlib.sha1(open(f, 'rb').read()).hexdigest(), ms=ms, text=w['my'], reading='', rd=w['rd'], ko=w['ko'], f=f)

    jobs = [(w, g) for w in W for g in 'mf']
    with ThreadPoolExecutor(1) as ex:
        rows = list(ex.map(one, jobs))
    # 길이 검사: 두 음절 낱말이 0.35초보다 짧거나 3초보다 길면 이상
    bad = [f"{r['turn']}{r['voice']} {r['ms']}ms" for r in rows if not LO <= r['ms'] <= HI]
    print(len(rows), '파일', '길이 이상', len(bad), bad[:10], flush=True)
    if bad:
        sys.exit('길이 이상 — 올리지 않음')
    if '--upload' not in sys.argv:
        return
    with ThreadPoolExecutor(8) as ex:
        err = [e for e in ex.map(P.put, rows) if e]
    if err:
        sys.exit('R2 실패 ' + ' | '.join(err[:3]))
    now = datetime.datetime.now(datetime.UTC).strftime('%Y-%m-%d %H:%M:%S'); q = lambda s: "'" + s.replace("'", "''") + "'"
    sql = [f"DELETE FROM audio_lines WHERE lang='my' AND episode='{EP}';"] + [
        "INSERT INTO audio_lines (lang,episode,turn,voice,speaker,emotion,key,ms,sha1,text,reading,rd,ko,created_at) VALUES "
        f"('my','{EP}',{r['turn']},'{r['voice']}','{r['speaker']}','{r['emotion']}','{r['key']}',{r['ms']},'{r['sha1']}',{q(r['text'])},{q(r['reading'])},{q(r['rd'])},{q(r['ko'])},'{now}');"
        for r in rows]
    sf = f'{tmp}/{EP}.sql'; open(sf, 'w', encoding='utf-8').write('\n'.join(sql) + '\n')
    x = subprocess.run(P.W + ['d1', 'execute', 'talkverse-db', '--remote', '--file', sf, '-y'], cwd=P.R, capture_output=True, text=True)
    if x.returncode:
        sys.exit('D1 실패 ' + x.stderr[-400:] + x.stdout[-300:])
    print('올림', len(rows), '줄', sum(r['ms'] for r in rows) // 1000, '초', flush=True)


if __name__ == '__main__':
    main()
