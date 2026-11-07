#!/usr/bin/env python3
"""전편 회화 음성 생성 진행기(미얀마어, M6 에서 길게 돈다). 묶음마다: 작업 파일 → PC 생성(VoxCPM2) → 받아 오기 → 받아쓰기 검사·재생성(세 번까지) → mp4·R2·D1.
  <venv>/bin/python tools/tts/run_all.py <작업폴더> [묶음 크기=12] [편id...]   끝난 편은 <작업폴더>/done.txt 에 적히고 다시 돌리면 건너뛴다. 편 id 를 주면 그 편들만.
PC 쪽은 작업 스케줄러 'TTS job 2060'(run_job.sh)이 돈다 — vox_jobs.json 이 있으면 VoxCPM2(2060), moss_jobs.json 이 있으면 MOSS(3090).
미얀마어는 vox_jobs.json 만 보내고 PC 에 남은 moss_jobs.json 은 지운다(다른 언어의 남은 작업이 함께 돌지 않게). 중간에 멈춰도 있는 파일은 건너뛰고 이어서 한다.
사용자 규칙: PC 는 한 세션씩 쓴다 — uk 가 「지금 시작」이라고 한 뒤에만 돌린다."""
import glob, json, os, subprocess, sys, time
import ttslib as L
PC = 'Administrator@100.127.143.37'; HERE = os.path.dirname(os.path.abspath(__file__))
TASK = 'TTS job 2060'; QA_TIMEOUT = 600
work = sys.argv[1]; N = int(sys.argv[2]) if len(sys.argv) > 2 else 12; only = sys.argv[3:]
os.makedirs(f'{work}/job', exist_ok=True); os.makedirs(f'{work}/wav', exist_ok=True)
log = lambda *a: print(time.strftime('%H:%M:%S'), *a, flush=True)


def sh(*a, check=True, **k):
    return subprocess.run(a, check=check, capture_output=True, text=True, **k)


def pc_run():
    """작업 스케줄러를 돌리고 끝(Ready)까지 기다린다."""
    while 'Ready' not in sh('ssh', PC, f"(Get-ScheduledTask -TaskName '{TASK}').State", check=False).stdout:
        time.sleep(30)                     # 앞선 작업(참고 음성 등)이 끝날 때까지
    sh('scp', '-q', f'{work}/job/vox_jobs.json', f'{PC}:D:/tts_test/job/')
    sh('ssh', PC, f"Remove-Item D:\\tts_test\\job\\moss_jobs.json -ErrorAction SilentlyContinue; Start-ScheduledTask -TaskName '{TASK}'")
    time.sleep(20)
    while True:
        r = sh('ssh', PC, f"(Get-ScheduledTask -TaskName '{TASK}').State", check=False).stdout
        if 'Ready' in r:
            return
        time.sleep(30)


def fetch(path):
    os.makedirs(os.path.dirname(f'{work}/wav/{path}'), exist_ok=True)
    sh('scp', '-q', '-r', f'{PC}:D:/tts_test/job/out/my/{path}', os.path.dirname(f'{work}/wav/{path}') + '/', check=False)


done = set(open(f'{work}/done.txt').read().split()) if os.path.exists(f'{work}/done.txt') else set()
ids = [e for e in (only or L.planned()) if e not in done]
log('남은 편', len(ids))
for i in range(0, len(ids), N):
    eps = ids[i:i + N]
    sh(sys.executable, f'{HERE}/make_jobs.py', f'{work}/job', *eps); pc_run()
    for ep in eps:
        fetch(ep)
    for rnd in range(3):
        # whisper 가 한 파일에서 멈추는 일이 있어(일본어 7시간) 편별 하위 프로세스 + 600초 제한. 넘기면 그 편 재생성본은 버리고 넘어간다.
        for ep in eps:
            try:
                r = subprocess.run([sys.executable, f'{HERE}/qa.py', f'{work}/wav', ep, '--jobs', f'{work}/job/qa_{ep}.json'], capture_output=True, text=True, timeout=QA_TIMEOUT)
                log(r.stdout.strip() or r.stderr.strip()[-200:])
            except subprocess.TimeoutExpired:
                log('TIMEOUT', ep)
                for f in glob.glob(f'{work}/wav/retake/{ep}/*.wav'):
                    os.remove(f)
        jobs = []
        for ep in eps:
            p = f'{work}/job/qa_{ep}.json'
            if os.path.exists(p):
                jobs += json.load(open(p)); os.remove(p)
        if not jobs:
            break
        json.dump(jobs, open(f'{work}/job/vox_jobs.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
        pc_run()
        for ep in eps:
            fetch(f'retake/{ep}')
    for ep in eps:
        r = sh(sys.executable, f'{HERE}/pack.py', f'{work}/wav', ep, '--upload', check=False)
        if r.returncode:
            log('실패', ep, (r.stderr or r.stdout)[-300:]); continue
        log(r.stdout.strip()); open(f'{work}/done.txt', 'a').write(ep + '\n')
log('끝')
