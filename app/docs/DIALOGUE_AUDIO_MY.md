# 회화 음성(mp4) — 미얀마어앱 실행서

2026-11-07 작성. 구조·DB·앱 쪽은 일본어앱 `~/talkverse/ja/docs/DIALOGUE_AUDIO.md` 그대로(언어 코드만 `my`). 이 문서는 **미얀마어에서 다른 것**과 **명령 순서**만 적는다.
PC 는 한 세션씩 쓴다 — **uk 세션이 「지금 시작」이라고 한 뒤에만** PC 작업을 보낸다. 그 전에는 계획·검사·리뷰 페이지까지만.

## 1. 일본어와 다른 것

| 항목 | 일본어 | 미얀마어 |
|---|---|---|
| 문장 생성 모델 | MOSS-TTS 8B(3090, `moss_jobs.json`) | **VoxCPM2 만**(MOSS 는 미얀마어 미지원). 참고 음성·문장·재생성 모두 `vox_jobs.json` → `vox_batch.py`(run_job.sh 에서 **2060**) |
| 작업 파일 | `vox_jobs.json`(참고) + `moss_jobs.json`(문장) | `vox_jobs.json` 하나. `make_jobs.py` 는 moss 파일을 만들지 않고, `run_all.py` 는 보내기 전에 PC 의 남은 `moss_jobs.json` 을 지운다 |
| 작업 칸 | moss: text·language·reference | vox: `out`·`text`·`instruct`(괄호로 글 앞에 붙음)·`reference`(job 폴더 기준)·`seed`. **language 칸 없음** — 모델이 표기로 언어를 안다. 문장에도 "<목소리 설명>, <감정 지시>" 를 붙인다(`make_jobs.SENT_INSTRUCT`, 지시가 소리로 읽히면 False) |
| PC 출력 폴더 | `out/ref/`·`out/<편>/`·`out/retake/` | **`out/ref_my/`·`out/my/<편>/`·`out/my/retake/<편>/`** (목소리·편 id 가 언어마다 같아 폴더를 섞으면 "이미 있음"으로 건너뜀) |
| 로컬 작업 폴더 | `~/tts_work/ja` | **`~/tts_work/my`**(`job/`·`wav/`·`wav/qa.json`·`done.txt`·`run.log`) |
| 본문 칸 | text=ja · reading=kana · rd · ko | text=`my` · **reading=빈 값** · rd=한글 독음 · ko. 조각 읽기(세 번째 칸)는 미얀마어 글 그대로 |
| 이름 채움 | アレックス/エマ | 남성판 「အဲလက်စ် 알렉스」, 여성판 「အမ်မာ 엠마」, {country}=ကနေဒါ, {city}=တိုရွန်တို, {lang}=အင်္ဂလိပ်. 편 파일 rd 의 「(이름)·(나라)·(도시)·(언어)」도 채운다(`ttslib.RD_ALIAS`) |
| 성별판 | 1인칭·호칭 등 m/f 따로 | **학습자 대사가 남녀 공용**(1인칭·ဗျ/ရှင် 안 씀) → m/f 본문이 같고 목소리만 am/af. B·C 턴은 두 판이 같아 조각 `c` 하나. `make_plans.py` 가 학습자 대사에 성별 말이 있으면 `data/tts/plan_report.txt` 에 적는다(지금 0건) |
| 감정 계획 | 손으로 215편 | **`make_plans.py` 가 규칙으로 자동 생성**(§2). 손으로 고친 편은 `"auto": false` 로 바꿔 두면 다시 덮지 않음 |
| 받아쓰기 검사 | 가나 유사도 ≥0.72 | 미얀마어 글자만 남겨 유사도 **≥0.6**(`qa.THRESH`, whisper 미얀마어가 약함). 길이 = 음절(`ttslib.syllables`) 기준 `1.5 + 0.5×음절` 초 초과 또는 `0.08×음절` 미만이면 나쁨, 최대 음량 -30dB 미만 = 무음 실패. whisper 언어 `my` |
| 목소리 | 22(간사이 변형 포함) | 13: am·af(학습자) · susu·may·koko·zaw(고정 인물) · man_y/m/o · woman_y/m/o · monk. `data/tts/voices.json` |

감정 16종 이름은 일본어와 같다(도구·리뷰 페이지 공용): neutral polite stiff cheerful amused teasing excited surprised shout tsukkomi annoyed sad worried flustered shy gentle. 참고 문장(`ref`)은 미얀마어 구어로 직접 썼다.

**VoxCPM2 미얀마어 지원**: uk 세션 전달 사항(MOSS 불가·VoxCPM2 사용). `vox_batch.py` 에는 언어 목록·언어 인자가 없어 글이 그대로 모델에 들어간다. 모델 README 의 언어 줄(WSL `/root/tts/hf/hub/models--openbmb--VoxCPM2/snapshots/*/README.md`, uk 의 `D:\tts_test\langchk3.sh` 가 71행을 찍는다)은 SSH 에서 `type` 으로 읽히지 않아(WSL 공유 경로 불가) 직접 확인하지 못했다 — **첫 시험(§3, 2편)에서 참고 음성을 귀로 듣고 whisper 유사도로 확인**한다. 유사도가 전편 0.3 아래면 모델이 미얀마어를 못 읽는 것이니 중단하고 보고.

## 2. 감정 계획(`tools/tts/make_plans.py`)

- `python3 tools/tts/make_plans.py [편id...] [--force]` → `data/tts/plan/<편id>.json`(`auto: true`) + `data/tts/plan_report.txt`. 편이 늘면 다시 돌리면 된다(있는 자동 계획은 덮고, `auto:false` 는 유지).
- 조각 = 문장(။ ? !). 소리 없는·1음절 조각은 이웃에 합침. 같은 감정이 이어지면 한 조각.
- 감정 규칙(우선순위): 반전 턴(twist_type: chaos A flustered·그 밖 shout / slip flustered / reveal surprised / emotion A shy·그 밖 gentle / ignore annoyed) → 슬픔 말 sad → 걱정 말 worried → ရှက် shy → ဟား amused → ဟင်·အိုး·`!` surprised → ဟာ annoyed → ကဲ·ဟေ့·သွားမယ်·ကောင်းတယ် cheerful → 반전 다음 턴 반응(chaos·slip tsukkomi / reveal surprised / emotion shy / ignore annoyed) → 사랑 편 B 턴 gentle·teasing 번갈아(물음은 teasing) → 역할 화자(직원·기사·상인·스님…) polite → `…` 든 문장(사랑 shy·그 밖 flustered) → 마지막 A 턴 펀치라인 amused → neutral. 편이 전부 neutral 이 되는 일은 없다(검사도 함).
- cast: စုစု susu · မေ may · ကိုကို koko · ဇော် zaw · 역할명은 성별·나이(어머니·아주머니 woman_m, 할머니 woman_o, 언니·누나·신부 woman_y, 아버지·아저씨 man_m, 할아버지 man_o, 스님 monk, 연인·학생·손님 man_y, 그 밖 man_m; 그 화자 대사의 ကျွန်မ/ကျွန်တော် 로 뒤집음).
- 검사 `python3 tools/tts/check_plan.py` → `문제 0` 이어야 한다(조각 수·감정 분포도 찍는다). 보기 `python3 tools/tts/show_ep.py <편id>`.
- 2026-11-07 결과: 150편 · 1,814조각 · 조각 파일 2,584(c 1,044 · m 770 · f 770) · audio_lines 예상 3,130줄. 감정 neutral 893 · surprised 159 · flustered 150 · cheerful 130 · polite 110 · gentle 73 · tsukkomi 65 · shy 61 · teasing 60 · amused 43 · shout 41 · annoyed 12 · sad 9 · worried 8.

## 3. 명령 순서 — 첫 시험(2편: `r1_survival_s1` 찻집 직원 polite·chaos, `r1_love_a1` 메 gentle/teasing·emotion)

준비(PC 없이, 지금 해 둠): `make_plans.py` → `check_plan.py` 문제 0 → `tools/review_html.py`(음성 없는 리뷰 페이지).
검사 venv: mlx-whisper 가 든 파이썬(`python3 -m venv <어디>/tts_venv && <어디>/tts_venv/bin/pip install mlx-whisper`; 모델 `mlx-community/whisper-large-v3-turbo` 는 `~/.cache/huggingface` 에 이미 있음). 아래 `$PY` = 그 venv 의 python. ffmpeg·ffprobe 는 `/opt/homebrew/bin`.

```bash
cd ~/talkverse/my/app; W=~/tts_work/my; mkdir -p $W/job $W/wav; PY=<venv>/bin/python
PC=Administrator@100.127.143.37   # ssh 별칭 pc 도 됨
st() { ssh $PC "(Get-ScheduledTask -TaskName 'TTS job 2060').State"; }          # Ready 가 나오면 끝
go() { scp -q $W/job/vox_jobs.json $PC:D:/tts_test/job/ && ssh $PC "Remove-Item D:\\tts_test\\job\\moss_jobs.json -ErrorAction SilentlyContinue; Start-ScheduledTask -TaskName 'TTS job 2060'"; }

# ① 참고 음성(두 편에 쓰이는 목소리·감정만, 16개 → 2060 몇 분)
python3 tools/tts/make_jobs.py $W/job --refs r1_survival_s1 r1_love_a1; go; st        # Ready 될 때까지 st 반복
ssh $PC "Get-Content D:\\tts_test\\job\\job.log -Tail 20"                              # 'vox ref_my/…' 줄, JOB_END
scp -q -r $PC:D:/tts_test/job/out/ref_my $W/ && ls $W/ref_my | head                   # 몇 개 들어 본다(afplay) — 미얀마어로 들리는지
# ② 문장 조각
python3 tools/tts/make_jobs.py $W/job r1_survival_s1 r1_love_a1; go; st
for e in r1_survival_s1 r1_love_a1; do scp -q -r $PC:D:/tts_test/job/out/my/$e $W/wav/; done
# ③ 검사(+재생성 작업) — 유사도·길이·음량, 결과 $W/wav/qa.json
$PY tools/tts/qa.py $W/wav r1_survival_s1 r1_love_a1 --jobs $W/job/vox_jobs.json
#    "재생성 N" 이 0 이 아니면: go; st; 받아 오기 → 다시 qa (세 번까지)
for e in r1_survival_s1 r1_love_a1; do mkdir -p $W/wav/retake; scp -q -r $PC:D:/tts_test/job/out/my/retake/$e $W/wav/retake/; done
$PY tools/tts/qa.py $W/wav r1_survival_s1 r1_love_a1 --jobs $W/job/vox_jobs.json
# ④ mp4 만 만들어 들어 보기(올리지 않음) → 괜찮으면 올리기(R2 + D1 + data/tts/audio_my.json)
python3 tools/tts/pack.py $W/wav r1_survival_s1 r1_love_a1
python3 tools/tts/pack.py $W/wav r1_survival_s1 r1_love_a1 --upload
# ⑤ 리뷰 페이지 → uk 에 「REVIEW_my 갱신」
python3 tools/review_html.py
```

판정: 참고 음성이 미얀마어로 들리고, qa.json 의 `sim` 이 대체로 0.6 이상, 생성 시간이 조각당 10초 안쪽이면 전편으로.

## 4. 전편

```bash
python3 tools/tts/make_jobs.py $W/job --refs; go; st            # 모든 (목소리, 감정) 참고 음성 — 지금 150편 기준 107개(12목소리 base + 95쌍, man_o 미사용; 있는 것은 건너뜀)
$PY tools/tts/run_all.py $W 12 2>&1 | tee -a $W/run.log         # 묶음 12편: 작업 → PC → 받기 → qa(편별 하위 프로세스, 600초 제한) ×3 → pack --upload → done.txt
python3 tools/review_html.py                                     # 끝나면 → uk 「REVIEW_my 갱신」
```

- `run_all.py <작업폴더> [묶음] [편id...]` — 편 id 를 주면 그 편들만. 멈추면 그냥 다시 실행(있는 wav·done.txt 건너뜀). 계획이 있는 편만 돈다(`ttslib.planned()`) — 편이 늘면 `make_plans.py` 먼저.
- 로그: 진행 `$W/run.log`(tee), 검사 `$W/wav/qa.json`(조각별 sim·dur·tries·ok), 끝난 편 `$W/done.txt`, PC `D:\tts_test\job\job.log`(JOB_START/JOB_END, 조각별 'vox …'), 올린 목록 `data/tts/audio_my.json`.
- 올리기는 일본어와 같은 경로(`npx -y wrangler@4` r2 object put / d1 execute, 이 맥의 wrangler 로그인 세션). 키·토큰을 파일에 두지 않는다.
- 어림: 2,584조각 × 약 4~6초(2060) ≈ 3~4시간 + 재생성·검사. 참고 음성 107개 약 15분.

## 5. 주의

- `vox_batch.py` 에는 MOSS 의 폭주 보호(max_new_tokens)가 없다 → 긴 조각이 횡설수설하면 qa 의 길이 상한이 잡아 재생성한다. 너무 자주 나오면 uk 에 vox 쪽 보호 추가 요청.
- 2060 한 장으로 돈다(run_job.sh 가 vox 를 2060 에 고정). 느리면 uk 에 "vox 3090" 경로 요청 — PC 스크립트는 testflight/uk 몫, 이 세션은 건드리지 않는다.
- 편 본문이 바뀌면(리뷰 반영) `make_plans.py <편id>` 로 계획을 다시 만들고 그 편을 `done.txt` 에서 지운 뒤 run_all.
- 조각 `_c` 는 두 판 공용 파일 하나지만 mp4·audio_lines 는 m·f 두 줄로 올라간다(구조 단순화, 일본어와 같음).
