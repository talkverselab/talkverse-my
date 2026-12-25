## ▶ 12-25 그림 「나중에」 뒤 다시 묻지 않기 · 설정에서 이어 받기 (코드만, 빌드 없음 — 다음 빌드부터), 서버 rev 36

- 「나중에」를 고르면 같은 그림이면 켤 때 다시 묻지 않음(그림이 바뀌면 다시 물음). 프로필 → 설정 → 「그림 내려받기」에 남은 장수·크기, 눌러서 이어 받기·멈추기. 받다가 뒤로 가도 멈춤.
- 멈춘 직후 다시 눌러도 새로 받음. 작은 화면(320×568)에서 스크롤. 시험 `test/sync_consent_test.dart`.
- 표시 크기를 서버 파일 80장씩 재서 맞춤: 단어 18KB, 장면 컷 폰 47KB·태블릿 254KB → 처음 받을 때 폰 43→약 37MB, 태블릿 74→약 120MB(태블릿은 작게 보이고 있었음).
- 새 문구 9개 × 20개 언어를 서버 i18n 에도 올림(rev 36). 번역은 몽골어앱 것을 가져와 단추 이름을 이 앱에 맞추고, 몽골어만 새로 씀. 원어민 확인은 안 받음. 기기에서 직접 보지는 않음.

## ▶ 12-25 처음 켤 때 로고만 오래 보이던 문제 고침 (코드만, 빌드 없음 — 다음 빌드부터)

- 시작 화면(မြန်မာ + 도는 표시, `screens/start_screen.dart`)을 바로 그림. `embedInit` 은 기기 안 설정만 기다리고, 자료 넣기·서버 원고(3초까지)·그림 목록(5초까지)은 함께 뒤에서 — 통합 앱도 같음(`test/startup_test.dart`·`startup_embedded_test.dart`: 서버가 답하지 않는 상태로 확인).
- 늦게 온 서버 원고는 `ScriptSync.applied` → 번역 묶음·회화 목록을 이번 실행에서 다시 읽음. 원고 파일은 한 연결로 받음.
- 같이 고침: 통합 앱에서 서버로 새로 더한 회화 편이 목록에 안 나오던 것 · 첫 실행에서 그림 「나중에」 뒤 언어를 고르면 또 묻던 것.
- uk 공지 ④~⑨ 확인: 번역 묶음은 다 읽은 뒤 한 번에 바꿈 · 열려 있는 회화 목록·성과 칸이 늦게 온 원고를 바로 보임 · `ScriptSync.init` 이 읽는 중이면 기다림 · L0 동네 지도 경로(통합 앱에서 비던 것). ⑧⑨는 해당 없음(결제 준비를 기다리지 않음, 연결을 같이 쓰지 않음).
- 실제 기기·에뮬레이터에서 걸리는 시간은 재지 않음.

## ▶ 12-25 tv_01 전화번호 끝자리를 말하지 않게, 서버 rev 35 (빌드 없음) · 아이폰 TestFlight 2612251811

- 사용자 결정(uk 공지 12-25 17:40, 전 언어). 3번 줄은 오토바이 소리에 묻히고, 7번에서 수수가 끼어들어 「알렉스 번호가 제 폰에 벌써 있었네요」. 말로 나오는 숫자는 여덟 자리까지. 옛 번호가 든 번역은 모두 지우고 새로(`content_tr/<코드>/c92.json`). 다시 녹음할 24줄은 `~/talkverse/READY/rerecord/my.tsv` 에도 적음(tv_* 는 녹음이 아직 없음).
- **아이폰 TestFlight 2612251811 올림**(12-25 18:13, 안드로이드 39 와 같은 커밋 664d778, 원고 rev 33 → 켜면 서버에서 rev 35 를 받음). 업로드 성공까지만 확인 — 애플 처리 끝·기기 설치는 안 봄. 심사 제출 안 함. PC 백업용 IPA = `/private/tmp/claude-501/s/896332448898/scratchpad/burmese_universe_0.1.0_2612251811_664d778_appstore.ipa`(재부팅하면 없어질 수 있음).

## ▶ 12-25 회화 19건 고침(문화 점검 18 + tv_01 물건 세기), 서버 rev 34 (빌드 없음)

- world 계정에서 Fable 이 됨 → 새 대사는 Fable 하위 에이전트, 제미나이 확인(받아들인 것 5줄), 번역 20개 언어 5958/5958(`content_tr/<코드>/c93.json`, Opus 5.6 · 지금 세션 계정). 시험 145 통과, 서버에서 305개 다시 받아 모두 일치. 원어민 확인은 안 받음.
- 사용자 결정 「24건 모두 고치기」와 필수 회화 고칠 곳 8건이 모두 끝남.
- **다시 녹음할 줄 24개** = `data/newdlg/rerecord_20261229.md`. 그때까지 그 줄은 기기 음성으로 읽힘.
- **그림이 새 대사와 어긋남: r1_friends_b6 2번 컷**(수수가 알렉스의 매듭을 직접 잡음 → 말로만 알려 주고 알렉스가 바지 위에 스스로 매는 모습으로). 새로 그릴 때 함께. r1_culture_b3 의 스님이 승복이 아니라 흰 셔츠 차림인 것도 확인할 것.
- **다음 빌드부터 바뀌는 것**: 성조 연습 문장 하나(h-h 3번째 묶음)와 조사 「က」 예문 하나 — 바뀐 대사를 인용하던 것이라 다른 문장으로 바꿈. 이 두 자료는 서버로 안 나감. `tools/build_tone_drill.py`·`particle_examples.py` 를 통째로 다시 돌리면 다른 문장까지 바뀌니 그 항목만 고칠 것.
- 남음: PC 다시 열리면 빌드 39 백업 · 새 그림(6종 + 위 컷)은 uk 가 차례를 알릴 때.

## ▶ 12-25 빌드 39 (안드로이드, 사용자 「빌드도 바로 하라고 해」)

- https://apps.talkverse.uk/JoLGd/1522 · 커밋 664d778 · 원고 rev 33 · 서명 그대로. TestFlight 는 안 함, **PC 백업은 아직**(PC 다시 열리면). 기기에서 직접 보지는 않음. 아래 절들의 「다음 빌드부터」는 이 빌드에 들어감.
- 올릴 때 `ANDROID_HOME=~/Library/Android/sdk` 를 줄 것 — 없으면 `zealot_push.sh` 가 서명 확인을 건너뜀.

## ▶ 12-25 나머지 회화 조연 70곳도 이름 붙임, 서버 rev 32 (빌드 없음)

- 표 = `data/newdlg/names/names.tsv`(62명, 장면 그림의 성별·나이에 맞춤, 제미나이 확인). 대사는 그대로, 이름표만.
- 데이터에는 **한글 이름**(도 틴틴)으로 넣음 — 지금 빌드 38 에서도 읽힘. 다른 화면 언어 표기는 회화 뜻풀이 묶음(`content_tr/<언어>/c95.json`)에 있고 앱 코드(trc)가 다음 빌드부터 씀. 빌드 38 의 다른 언어 화면은 한글 이름으로 보임. 여자 조연의 기기 음성도 다음 빌드부터 여자.
- 문화 점검 목록 `~/talkverse/READY/culture/my.md`(상 9·중 43·하 81) — 사용자 12-25 결정: **문장 24건 모두 고치기 · 장면 5편과 낱말 「쉐다곤 파고다」 그림은 숨기고 새로 그리기**(숨김 끝, 새 그림 차례는 uk 가 알림).
  - 고침(rev 33): 첫 문장 6개의 뜻을 반말로 맞추고 「(친구 사이)」 표시(미얀마어·녹음 그대로) · 「남자」 발음 야욱짜 · 비속어와 잘못 적힌 겹침 낱말 숨김(낱말 카드 표에서 빠지는 것은 다음에 version.json `db` 를 올릴 때 적용 — 올리면 진행 기록이 지워지므로 이것만으로는 올리지 않음) · 언어감각 화자 이름표 26곳.
  - 회화 대사 18건과 언어감각 줄은 rev 34 에서 끝남(맨 위 절).

## ▶ 12-25 고칠 곳 8건 중 7건 고침 + 조연 이름, 서버 rev 31 (빌드 없음)

- 사용자 12-25 「다 고치라고 해 … 그 언어쓰는사람들의 흔한이름」. 조연 이름: 도 킨마(ဒေါ်ခင်မာ, 조의 어머니) · 우 툰(ဦးထွန်း, 택시) · 도 틴틴(ဒေါ်တင်တင်, 집주인) · 도 먀(ဒေါ်မြ, 찻집).
- 바뀐 5줄·이름은 제미나이 확인(고칠 것 없음, `data/newdlg/TV/review_answer_fix8_20261225.txt`). 20개 언어 번역 채움.
- 인물 이름이 화면 문구(tr)와 회화 뜻풀이에서 달랐던 것(Zaw/Jo, Su Su/Susu …)을 필수 회화 뜻풀이에서 화면 문구 표기로 맞춤.
- **남은 1건: tv_01 물건 세기(ခု·ဆယ်) 넣기** — 새로 쓰는 일이라 Fable 만. debug 계정 한도 12-29 06:00 뒤에(줄 번호는 그대로, 전화번호 농담 유지).
- 앱 코드(다음 빌드부터): 조연 이름·한국어 역할명 56가지를 화면 언어로, ဒေါ်·မ 이름은 여자 목소리. (이름 표시는 rev 32 에서 한글로 바꿔 해결, 위 참고)

## ▶ 12-25 필수 회화 10편 검수·20개 언어 번역 끝, 서버 rev 30 — 이 절이 가장 새것
- **검수 끝**: 제미나이(M6 9226, `READY/gemini_turn.py`) 두 건 → 고칠 줄은 Opus 5.6 이 정함 → 9줄 반영(tv_02 1·06 3·07 1·08 1·09 3), 44건은 까닭을 적고 안 받음. 프롬프트·답·결정 = `data/newdlg/TV/review_*_20261225.*`.
- **번역 끝**: 20개 언어 모두 빠진 뜻풀이 0(`content_tr/<코드>/c97.json`·`c98.json`, Opus 5.6). 12-14 번역 정지는 12-25 사용자 지시로 풀림.
- **서버 rev 30 올림**(사용자 12-25 승인, NOTICES 맨 위): tv_01~05 바꿈 + tv_06~10 새로 + 번역 20개 언어. 서버에서 다시 읽어 30개 파일 해시 일치. 앱 빌드 없음(빌드 38 이 서버에서 받음, 기기에서 직접 보지는 않음). 되돌릴 사본 `data/newdlg/TV/server_rev29/`.
- rev 29 의 tv_01~05 에는 작성 모델 이름이 `written_by` 로 실려 있었음 → rev 30 에서 없앰(`tv_essential_my.py` 가 written_by·reviewed·why 를 뺌).
- 남음: tv_04 `twist` 12↔메모 13, 조연 이름표 한국어(tv_02·04·05·07 — 다른 화면 언어에서도 한국어로 보임) 등 `review_tv01_05_20261221.md` 8건은 안 고침. 그림·음성 없음. 아티팩트(12-21 판, 검수 전 글)는 다른 계정 것이라 이 세션에서 갱신 못 함.

## ▶ 12-21 필수 회화 Fable 재작성(tv_01~05, 서버 rev 29) + 새 5편(tv_06~10, 원고만)
- **tv_01~05 Fable 재작성 끝**(e7c830b): 옛 Fable 에이전트는 세션이 새로 열려 못 불러 새 Fable 에이전트로 처음부터 다시 씀 → `tv_essential_my.py`·`add_lemmas.py`·시험 141 통과 → 서버 원고 **rev 29**(빌드 없음). 옛 번역 `content_tr/{en,ja,zh-Hant}/c98.json` 지움. uk 에 보고함. 제미나이 검수 못 함(로그아웃) · 그림 요청서 안 보냄 · 20개 언어 번역 남음.
- **tv_06~10 새로 씀**(`READY/RELAY_tv_from_ko_20261221.md`, Fable 에이전트): 06 이름(성이 없음·요일 이름) · 07 호칭(친족 말로 부르기) · 08 나와 끝말(ကျွန်တော်/ကျွန်မ·ခင်ဗျာ/ရှင်) · 09 시제(နေတယ်·ခဲ့တယ်·မယ်) · 10 시제 2(ဖူး·ပြီ·မ…သေးဘူး). 편마다 `why`(고른 까닭). **원고만 커밋 — 서버 올림·태그 반영·빌드·번역·음성·그림 요청은 사용자가 말할 때까지 안 함.** `tv_essential_my.py` 는 tv_01~05 만 읽게 묶어 둠(06~10 을 올릴 때 이 줄을 풀 것).
- **tv_01~05 고칠 곳**(다시 쓰지 않고 적어만 둠): `data/newdlg/TV/review_tv01_05_20261221.md` 8건(tv_04 `twist` 12↔메모 13 어긋남, 조연 이름표가 한국어 등).
- **아티팩트** 「미얀마어 필수 회화」 10편 한 장: https://claude.ai/artifact/3KAn8taydKJSSDwaYvsCwq (만드는 스크립트 `app/tools/tv_artifact.py <out.html>`, 원고가 바뀌면 다시 만들어 같은 아티팩트에 올림).
- 12-21 밤 사용자: 하위 에이전트는 전부 Fable(`model: "fable"`).

## ▶ 12-14 토크버스 필수 회화 5편 + 태그를 읽는 빌드 38
- **지시**: `READY/TV_ESSENTIAL_ROLLOUT_20261214.md`(uk, 사용자). 앱이 편 파일(서버 원고)의 `series` 를 읽어 회화 화면 맨 위 줄 「⭐ 토크버스 필수 회화」에 「★ 필수 N」 뱃지 카드로(`Dialogue.series`·`essential`, `DialogueService.essentials`·`topicList` — 주제 줄에서는 뺌, 편 id 는 코드에 없음). 뱃지 두 문구는 vi b8ba227d 번역 그대로(vi 화면 언어는 vi 묶음에 없어 기존 값).
- **빌드 38** https://apps.talkverse.uk/JoLGd/1466 (PC `-b38`) · 서버 원고 **rev 28**(5편 + 화면 문구). 확인 컷 `~/talkverse/READY/shots/my/tv_essential/tv_essential_row.png`(`integration_test/tv_essential_shot_test.dart` + `tools/tv_shot.sh`). series 를 빼면 내려가는 것은 `test/essential_series_test.dart` 로 확인(서버에서 직접 빼 보지는 않음).
- **원고**: 지금 5편(tv_01 숫자·02 시간·03 요일·04 돈·05 큰 숫자, R1·free, `data/newdlg/TV/` → `tools/tv_essential_my.py` → `add_lemmas.py`)은 **Opus 초안**. 사용자 지시(12-14 11:00)로 Fable 하위 에이전트가 다시 써야 하는데 **Fable 한도(12-19 13:00 재설정)로 실패** → uk 에 알림, Opus 로 대신 쓰지 않음. 다시 쓰면 서버 원고만 올림(빌드 불필요).
- **uk 답(12-14 12:00 NOTICES)**: Opus 판 5편은 서버에 그대로(숨기지 않음). **12-19 13:00 뒤** 같은 Fable 에이전트를 이어 돌려(SendMessage, 새 에이전트 아님) 다시 쓰고 → `tv_essential_my.py`·`add_lemmas.py`·시험 → `script_publish.py --publish` 만(빌드 없음) → uk 에 「my 필수 회화 Fable 재작성 끝」. 그림 요청서는 Fable 판이 나온 뒤에만.
- **검수 못 함**: 제미나이(M4 9245)가 로그아웃(쿠키 복사 금지). 프롬프트 `data/newdlg/TV/gemini_prompt_20261214.md` — 다음엔 Opus 하위 에이전트로(사용자 12-14).
- **그림 요청서 안 씀**(검수 끝난 편만). **번역 남음**: 20개 언어 정지(사용자 12-14) — 정지 전 en·ja·zh-Hant 만 초안 문구로 옮겨 둠(`content_tr/<코드>/c98.json`, 원고를 다시 쓰면 버릴 것).

## ▶ 12-13 외부 리뷰 수정 + L0 동네 지도 — 빌드 37(이 절이 가장 새것)
- **12-13 밤 스텔라판 음성(사용자 승인, Azure)**: 새 회화 여자판 50편(`n1_01_f`~`n2_30_f`) 520턴 — 감정 계획 `make_plans.py`(조각 520, 검사 0) → `azure_tts.py`(학습자 af=Nilar, L2 상대 koko=Thiha, 23,710자) → 길이·음량·무음 검사 0 → `pack.py --upload` 50편 1,040줄(D1·서버 목록 확인). 이제 새 회화 남녀판 100편 전부 녹음 있음. `audio_my.json` 은 원래대로 커밋 안 함.
- **지시**: `RELAY_from_uk_20261213.md`(uk, 사용자 지시) — 외부 리뷰(`~/talkverse/READY/app_review_26_20261213.md`) high·mid 고침 + L0 지도(`READY/L0_MAP_GUIDE.md`). 본보기 km `bbcab8a`.
- **빌드 37** https://apps.talkverse.uk/JoLGd/1385 (PC `-latest`·`-b37`) · 서버 원고 **rev 27**(화면 문구 + l0 묶음 place). iOS 는 올리지 않음(지시). 시뮬레이터 컷은 안 찍음(선택 항목, 1~2컷 한도).
- **고친 것**: 구매 예외·사용자 복원 20초 제한과 실패 문구·기한 지난 구독은 「복원됨」 아님·안드로이드 구독 기한(스토어가 돌려준 구독=오늘+3일)·구독 바꾸기 ChangeSubscriptionParam·영수증 400 만 버림·종합 이용권 칸 더 긴 기한 우선 / 결제창 X·스토어 가격 없는 상품·묶음 숨김·해지 안내 「설정 →」·혜택·무료 줄을 실제 잠금(1단계 절반·2·3단계 다섯 편씩)대로·맞춤 회화 「(로그인 필요)」 / 환불 문구 「스토어 정책」(usage_rate_tile) / 이메일 로그인 = 「심사용 데모 계정으로 로그인」 / 탈퇴 창 구독 해지 안내 / 로그인·탈퇴 15초 제한, 로그아웃·탈퇴 때 `UsageLog.clear()`(usage_log 공용 원본) / 내려받기 화면 묻고 받기(「나중에」=cancel) / 시작 대기 원고 6초·그림 목록 10초·main 예외 / 뒤로 가면 소리·마이크 멈춤 / 좌우 시스템 여백·경첩(`avoidDisplayFeatures`, embed builder) / 홈 불꽃 = 실제 연속 일수(0 이면 숨김) / 자체 업데이트 코드·MainActivity 설치·FileProvider 삭제, RecognitionService queries / Noto Sans Myanmar(OFL, `assets/fonts`) + fontFamilyFallback, 줄 높이 1.6·글자표 칸 76 / 말하기: 미얀마 글자는 공백 빼고 글자 단위 비교, 기기에 미얀마어 인식이 없으면 안내 / 프로필 앱 버전 = package_info / 맞춤 회화 「문제 신고」(방침 페이지 연락처로 메일) / 스토어 문서 4개 지금 빌드 기준으로 다시 씀 / Gradle 9.3.1·AGP 9.1.1·Kotlin 2.4.0.
- **L0 지도**: 서버 그림 `art/map/my/l0_town.jpg` → `assets/images/map/l0_town.jpg`(열어 봄 — 종교 건물·국기·글자 없음), 장소 10개 = ko ix·iy 그대로(`lib/widgets/l0_map.dart`, 이름만 미얀마식: 가게·찻집·역), 23묶음에 place(`build_l0.py` 의 PLACE 표, 내 판단). 핀 44+, 이름표는 칸 폭에서 줄여 보임.
- **해당 없음**: 설치 권한(REQUEST_INSTALL_PACKAGES — 원래 없음), 종합 이용권 칸 통째로 덮어쓰기(원래 합쳐 씀), 계정 'all' 안 봄(원래 봄).
- **남김**: 회화 150편 draft(원어민 검수·사용자 결정), `PrivacyInfo.xcprivacy`, 스토어용 서명 키(새 키 금지), 스토어 상품 등록·`/me/purchases`, 개인정보처리방침에 맞춤 회화 전송값(uk·사이트), 맞춤 회화 서버 신고 창구(지금은 메일).

## ▶ 12-10 세션 닫음 — 화면 리뷰 통과, 심사 낼 수 있는 상태(이 절이 가장 새것)
- **닫은 까닭**: 사용자 지시(12-10, uk 전달) — 화면 리뷰가 끝난 세션은 일단 닫는다. 다시 열 때 `~/logs/rc/start_my_lab.sh`.
- **최종 빌드 36** https://apps.talkverse.uk/JoLGd/1318 (코드 752699a, versionCode 36, 앱 이름 「미얀마어유니버스」). 빌드 33 뒤 바뀐 것: 34 이용권 창 열 때 상품 다시 받기 / 35 커리큘럼 단계 제목·설명 화면 언어로 / **36 영어 화면 네 곳(EN_SCREEN_CHECK, 12-10)** — 글자 시트의 한글 근사·「🇰🇷 한국어 화자에게」·음절 설명(glyph_sheet)·앱바 「한」 단추는 한국어 화면에서만, 소리 내는 법 이름 26개(`letter_sound_sheet._manner`)·외래어 단계 칩·철자 문제 문구 20개 언어, 문법 강의·시험의 표현 묶음 이름(`key`)을 `trc` 로. 확인 컷 `~/talkverse/READY/shots/my/en_check/`(18장 + en_check.jpg, 테스트 `app/integration_test/en_check_test.dart` 가 화면 한글을 HANGUL: 줄로 자동 찾음 → 0). 한국어로 켠 뒤 영어로 바꾼 홈 메뉴도 영어(NOTICES 16:40 해당 없음). PC 백업 latest = b36. 기록 `~/talkverse/BUILD_DONE.tsv`.
- **남은 것(사용자 결정)**: 언어감각 회차의 「한국어와 다른 곳만 잠깐」 제목은 화면 언어 중립 문구지만 그 아래 내용은 한국어와 견준 설명 그대로(지시대로 손대지 않음). 언어감각 영상은 이 앱에 없음.
- **12-10 재점검(uk 요청, 파일로 확인)**: ① 번역 — 20개 화면 언어 모두 낱말·문법·언어감각·글자/발음·코스 본문까지 들어감(뽑힌 키 기준 빠짐은 대화 몇 줄·`_meta` 메모뿐, es 등이 영어 복사본인 것 없음, hu 는 화면 언어에 없음) ② NOTICES 12-09~10: 로그인 동의·약관·방침 링크, 이용권 10초 제한·다시 시도/닫기, 아래 탭 이름 tr(const 아님), 언어 바꾼 뒤 내려받기 화면 안 나옴(`ContentSync.downloaded`), 홈 타일 FittedBox, 언어감각 S1~S10 — 모두 있음, 창 열 때 다시 받기만 빠져 빌드 34 로 고침 ③ 한글 독음 — `gloss` 가 `rd` 칸을 번역하지 않고 비우며 번역 언어에서는 독음을 숨김(낱말 뜻과 겹칠 일 없음).
- **서버 원고 rev 26**(c66373e, 화면 문구 묶음) · rev 25(a7a1c3d, 커리큘럼 설명 3줄 20개 언어) · rev 24(c942b35) — rev 23 「Susu」 통일(빌드 34 에 들어감) + rev 24 영어 대사 뜻 빠진 네 줄 채움(`data/i18n/content_tr/en/c99.json`). **화면에 나오는 뜻풀이 빠짐: 20개 언어 모두 0**(7329개 점검, 작가용 `form:` 꼬리표·`_meta`·`_note` 제외).
- **화면 리뷰**: uk 1~3차 통과(`~/talkverse/READY/shots/my/REVIEW.md`), 컷 42장(빌드 31) + 빌드 33 확인 컷 다섯 장(`confirm_b33.jpg`) + README. uk 의 빌드 33 확인 컷 판정 회신은 닫기 전까지 따로 없었다(닫기 지시가 판정을 대신한 것으로 봄).
- **빌드 28→33 에서 바뀐 것(요약)**: 메뉴·제목의 미얀마 글자 뺌, R1·L1·「턴」 표시 정리, 언어감각 급 이름 S1~S10(12-09 06:00 정정), 급·주제·화자 이름(알렉스·스텔라·수수·메·조·코코)을 화면 언어로, 장면 설명 「나」 꼴, 맞춤 회화 예시 미얀마 배경, 이용권 혜택은 실제 있는 것만(문법 강의 1개라 「문법 3단계부터」 숨김 — 무료 한도 위 강의가 생기면 저절로 나옴)·실패 안내·「매달 자동 갱신」, 낱말 풀이 창 「보충」, 홈 아이콘 LS, 낱말 뜻 동음이의어 오역 58곳.
- **남은 작은 것(급하지 않음)**: ① 낱말 뜻 번역은 동음이의어 후보 약 130열쇠만 영어 기준으로 대조했다 — 나머지는 대조 안 함 ② 이번 창의 번역(화면 문구·장면 설명·이름)은 이 세션이 직접 옮김, 원어민 검수 없음 ③ 영어 화면에서 「Susu」 통일은 아직 화면으로 안 봄(서버 원고 rev 23) ④ 앱 뜻풀이 en 4줄은 미얀마 글자 섞임으로 빠진 채(예전부터) ⑤ M6 디스크 여유 15~17GB(30GB 기준 아래 — 내 산출물은 없음).
- **다시 열면 할 일**: `~/talkverse/CHANGES.md`·`NOTICES.md` 에서 12-10 뒤 공지 확인 → uk `REVIEW.md` 에 새 지적이 있으면 고침 → 빌드(번호 34부터) → Zealot·PC 백업·`script_publish.py --publish`·BUILD_DONE → 확인 컷. 찍기는 **기다리기·찍기·시뮬레이터 끄기·`wait_turn.sh my done` 을 한 스크립트로 묶고 25분 제한**(NOTICES 12-09 22:50). 찍기 테스트는 `app/integration_test/review_shots_test.dart`(onContentChange·Purchase.configure 를 앱과 같게 건다), 실행 `app/tools/pane_shots.py <기기> <폴더> integration_test/review_shots_test.dart`, 기기 iPhone Duo `F31F852B-262C-4F8C-9AF6-801243D48582`(꺼져 있으면 먼저 boot).
- 사용자 지시(12-08, 이 창): 「서브에이전트 이제 멈춰」 — 그 뒤 번역은 세션이 직접 함. 「빌드올리기 언제나 허용」(메모리에 있음).

<details><summary>12-08 밤 ~ 12-10 진행 기록</summary>

## ▶ 12-08 밤 — 화면 리뷰 반영 중(이 절이 가장 새것)
- **뜻풀이 20개 언어 끝**, 절벽 단어 낱말 뜻 530개도 20개 언어(`data/i18n/content_tr/<코드>/w01.json`, 앱은 `trw()`). 검사 `python3 app/tools/i18n/check_gloss.py`.
- **빌드 28** https://apps.talkverse.uk/JoLGd/1077 → 화면 40장 `~/talkverse/READY/shots/my/`(+README) → uk 리뷰 1차(`REVIEW.md`) → **빌드 29** https://apps.talkverse.uk/JoLGd/1128 (681afc6, 서버 원고 rev 19). 기록 `~/talkverse/BUILD_DONE.tsv`, 진행 `~/talkverse/READY/my.md`.
- 리뷰 1차에서 고친 것: 메뉴 설명·달성률 제목의 미얀마 글자 뺌 · 홈 카드 R1 뺌 · 회화 목록 R1→L1 · 언어감각 S1→「1단계」 · 턴→줄 · 급/주제 이름은 `DialogueService.levelName/islandName`(문구 뽑기 도구가 잡게 tr 글자 그대로) · 맞춤 회화 예시 미얀마 배경 · 장면 설명 「학습자」→「나」 12곳(20개 언어) · 영어 단수(`trf` 안 `_enOne`).
- **2차 화면(빌드 29) 찍어 `READY/shots/my/` 에 덮어씀(42장+모음 5장, README 새로)** → 거기서 찾은 영어 화면 문제 5개(학습자 이름 한글 · 장면 설명 관사 A 가 이름으로 바뀜 · 「이어서 읽기」 · 주제별 단어 주제 이름 · 「글자와 발음」 밑 미얀마 글자)를 고쳐 **빌드 30** https://apps.talkverse.uk/JoLGd/1164 (de6b8d4, 서버 원고 rev 20). uk 에 알림.
- **uk 리뷰 2차 반영 → 빌드 31** https://apps.talkverse.uk/JoLGd/1165 (a979f02, 서버 원고 rev 21): 이용권 혜택 「문법 3단계부터」는 무료 한도 위 강의가 있을 때만(`_paidGrammar`) · 홈 아이콘 感→LS · 낱말 풀이 창 EXT→보충, 「단어」 글자 뺌 · 프로필/회화 목록 L1 뺌 · 받기 화면 숫자 줄은 total>0 일 때만 · 낱말 뜻 동음이의어 오역 58곳(`data/i18n/content_tr/<코드>/c12~c14.json`, 영어 기준 대조 약 130열쇠만 봄 — 나머지 낱말 뜻은 대조 안 함). 찍기 테스트는 `Purchase.configure` 를 걸어 이용권 창에 실패 안내가 뜬 상태로 찍는다. 내용은 `READY/shots/my/README.md` 끝.
- **12-09 밤: 빌드 31 확인 컷(3차) → uk 화면 통과(REVIEW.md 3차)**. 이어서 빌드 32(4710522, 언어감각 급 이름 S1~S10 으로 되돌림 — NOTICES 12-09 06:00 정정, 주제 이름 Numbers/Time) · **빌드 33** https://apps.talkverse.uk/JoLGd/1191 (37d001c, 서버 원고 rev 22: 화자 이름표 고정 인물 넷 `DialogueService.speakerName` 에서 화면 언어 이름 `tr('수수')` 등, 1개월 「매달 자동 갱신」, kk·uz 「메 어머니」 소유격).
- **빌드 33 확인 컷 다섯 장 넣음(12-10 02:00, `READY/shots/my/confirm_b33.jpg`) → uk 에 알림.** 영어 친구 이름은 「Susu」로 통일(서버 원고 rev 23, 42a58ad — 빌드 없이 반영, 다음 빌드에 자연히 들어감). 남은 일: uk 판정 대기. uk 가 `REVIEW.md` 를 다시 쓰면 고침 → 빌드 → 확인 컷(기다리기·찍기·끄기·줄 넘기기 한 스크립트, 25분 제한).
- 찍기 테스트는 앱(`embed.dart`)과 같게 `AppLangPrefs.onContentChange` 를 걸어야 영어 화면에 원고가 영어로 나온다(1차 컷의 「영어 화면 한국어」는 대부분 이 탓). `SyncScreen.hold` = 찍기용(내려받기 화면에서 안 넘어감).
- 사용자 지시(12-08, 이 창): 「서브에이전트 이제 멈춰」 — 그 뒤 번역은 이 세션이 직접 함. 「빌드올리기 언제나 허용」.


</details>

## ▶ 12-08 다시 시작(uk 전달 사용자 「페이블에이전트로 전체언어세션 열어놓을테니까 니가 심사하고 필요한거 있으면 빌드해버려... 20개언어 번역은 Sonnet으로 시행」)
- 심사 점검표 `~/talkverse/READY/my.md` 냄(세어 쓴 것, 바뀌면 같은 파일 고침) — uk 가 맨 아래 「uk 판정」을 적어 돌려줌. 「고칠 것」에 적힌 것만 한다(그림·음성 새 발주 포함).
- 뜻풀이: en·ja·zh-Hant 끝 → es·th Sonnet 진행(작업 폴더 scratchpad/ct/<코드>) → 나머지 15개(vi id ms fil km lo hi uz kk mn pt de fr it nl) 2개씩. 다 끝나면 `pack_content.py` → `script_publish.py --publish` → 빌드(세션이 직접) → Zealot → `TR_DONE.tsv`.
- 옛 `data/i18n/work/` 중간 파일 96개는 지움(a74fac4).

# HANDOFF — talkverse-my (미얀마어유니버스) · 2026-11-09

> 사용자 지시(uk 전달 "완료가 된 애들은 M6에 세션을 닫아달라고")로 이 세션을 닫는다. 다시 열면 이 파일 → `app/CLAUDE.md` → `CHARACTERS.md` → `app/docs/DIALOGUE_WRITER_MY.md`·`DIALOGUE_RULES_MY.md` → `app/docs/DIALOGUE_AUDIO_MY.md` 순서로 읽는다. 공통 절차 = `~/talkverse/LANG_APP_REPLICATE_PROMPT.md`(§5-1·§5-3·§8·§12).

## ⏸ 12-04 추가 작업 중지(uk 전달 사용자 「지금 에이전트만 마무리하고 추가 작업은 중지.... 토큰 없음」) — 다시 시작은 사용자 말이 있을 때
- **끝**: uk 화면 문구 번역표 반영(`tools/i18n/apply_menu_table.py`, 고친 판·vi 채움까지, `MENU_DONE.tsv`) · 요일 띠 언어별 표(`achievement_desk.dart` weekdayNames) · 뜻풀이 다시 뽑기 5,636개(`extract_content.py` 가 한글 독음·식별자 뺌) · 번호로 읽고 합치는 `tools/i18n/content_io.py` · **영어 뜻풀이 끝**(5,631/5,636).
- **일본어·번체 중국어 뜻풀이도 끝**(`data/i18n/content_tr/{ja,zh-Hant}/`, 원어민 검수 없음) — 돌던 에이전트 없음. 확인 거리: c12 에 개발 메모(「문법 스텝 틀…」)가 뜻풀이로 뽑힘 · 「form:숫자」「form:수량사」 태그 · c10 일부 원문이 어색 · 「팔천 원」 원문.
- **남음(시작하지 않음)**: 뜻풀이 17개 언어(es th vi id ms fil km lo hi uz kk mn pt de fr it nl) → `pack_content.py` → `script_publish.py --publish`(고친 메뉴 번역·뜻풀이가 아직 서버 원고에 없음) → 빌드 20(Android+iOS) → `TR_DONE.tsv` · uk 한 줄 · 진행 페이지. 빌드 전에 `~/talkverse/_shared/menu/README.md` 「고친 기록」 다시 확인.

## ⏸ 12-03 밤 멈춤(uk 전달 사용자 「언어세션에 지금 하던 작업 다 멈추고」) — 다음 지시가 올 때까지 새 작업·빌드·올리기 시작하지 않음
멈춘 자리(이 절이 가장 새것):
- **12-03 21시(가장 새것 — 사용자 이 창 「빌드돌려」)**: 스텔라판 50편 검수 끝(성별 말에 걸린 n2_01_f 7 만 반영, 나머지는 알렉스판과 같게 — `greject.txt`) → `saved/*_f.json` → 앱 편 파일 남녀판 100편(`newdlg_app_my.py` → `add_lemmas.py assets/data/dialogues/R1/friends …`(폴더는 전체 경로로) → `written_by_my.py`: cg 100 · x 150) · 테스트 131(`test/learner_versions_test.dart`) · 화면 목록 294(무료 99) · **서버 원고 rev 8** · **빌드 19**: Android https://apps.talkverse.uk/JoLGd/962 (PC `-latest`·`-b19`), iOS TestFlight 2612032054 올림. `~/talkverse/CONV_DONE.tsv`·`BUILD_DONE.tsv` 에 my 줄 적음, 진행 페이지 맨 위 두 줄 갱신. 음성은 새로 안 만듦 — 녹음 없는 69편(여자판 50 · 남자판 19) 748줄을 `~/talkverse/train/moss_pending/my.tsv` 에 표시(상대역 목소리 미정 122줄 「?」, MOSS 미얀마어 지원 미확인; 남자판 19편은 Azure 조각이 `~/tts_work/my_az/wav` 에 있어 `pack.py --upload` 만 남음). uk 에는 보고·「화면 목록 올려」 안 보냄(uk 전달 「보고 보내지 마세요」). 남은 것: 문구 다시 옮기기 16개 언어(멈춤), 지도 그림 결정.
- **12-03 밤 늦게(가장 새것)**: uk 뒷말 「회화만 쓰고 마무리」·「회화 다 쓴 세션·빌드 끝난 세션은 알림」 → 회화·빌드만 다시 함(문구 다시 옮기기·음성·번역은 멈춘 그대로). 「회화 다 씀 — 50편」 알림 보냄. 그런데 **M6 메모리 부족으로 뒤에서 돌던 둘이 자동 중단됨**: ① 알렉스판 음성 올리기(`pack.py --upload`) — 서버 목록에 새 편 31/50 까지(4,456줄), 남은 19편은 안 올라감 ② 스텔라판 Gemini 검수 — 답 40/50(남은 10편). 둘 다 사용자가 말하면 다시(같은 명령 그대로, 있는 것은 건너뜀 — pack 은 편 단위로 다시 올려도 됨). 크롬 9245·터널 닫음. **디스크 여유 8.2GB(10GB 미만) → 빌드 19 못 함.** 음성은 uk 전달(「MOSS 로 만들 줄은 표시만, 며칠 뒤 한 번에, 그 전에는 기기 TTS」)로 새로 만들지 않음 — 스텔라판 줄은 저장 뒤 `~/talkverse/train/moss_pending/my.tsv` 에 표시(미얀마어 MOSS 지원 여부는 미확인). 빌드가 끝나면 알림 + `~/talkverse/BUILD_DONE.tsv` 한 줄(lang·빌드·커밋·주소·시각).
- **빌드 18 끝**: Android https://apps.talkverse.uk/JoLGd/928 (PC `-latest`·`-b18`) · iOS TestFlight 2612031853 · 서버 원고 rev 7. 번역 화면 한글 독음 숨김·뜻풀이 영어 대체 포함. `ios_release.sh` 는 `LANG=en_US.UTF-8` 없이 뒤에서 돌리면 pod install 이 죽는다.
- **새 회화 앱 반영(사용자 이 창 12-03 「지금 넣음(여자판도 만들어서)」)** — 중간:
  - 알렉스판 50편 = 앱 편 파일 `assets/data/dialogues/R1/friends/n1_*.json`·`R2/love|friends/n2_*.json`(`tools/newdlg_app_my.py` → `add_lemmas.py` → `written_by_my.py`), `gender: m`, L1 앞 10편 free(내 판단). 앱은 프로필 성별로 판을 고름(`Dialogue.gender`, 커밋 f56f0d3). **빌드 18 에는 없음 · 서버 원고에도 아직 안 올림.**
  - 알렉스판 음성: 감정 계획 `data/tts/plan/n*.json` · Azure 조각 520개 `~/tts_work/my_az/wav/n*` 완료 · `pack.py … --upload` 는 멈출 때 돌던 한 건(아래 「음성 올리기」 줄 참조).
  - 스텔라판: `tools/newdlg_female_my.py`(+ 손 고침 `data/review/newdlg/female_fix.txt` 32줄) → `final/<id>_f.md` 50편. L2 연애 편은 상대를 코코(남)로 바꾸고 두 사람 말을 뒤집음(내 판단). **Gemini 검수 답 38/50**(`graw/*_f.md`) 받고 멈춤 — 남은 12편은 `python3 tools/newdlg_grev_my.py prompts` 로 목록을 다시 만들어 보냄(크롬 9245·터널은 닫았음). 그 뒤 `greject.txt` 판단 → `apply` → `newdlg_app_my.py`(_f 도 함께 만듦) → `add_lemmas.py` → `written_by_my.py` → 감정 계획·Azure·pack → `usage_catalog_my.py`(uk 에 「화면 목록 올려」) → `script_publish.py --publish` → 빌드 19(Android+iOS).
- **화면 문구 전부 다시 옮김(uk 전달 사용자 「메뉴전부다시」 — Fable 이 직접)**: `tools/i18n/retr_ui.py <코드> <파일…>`(번호\t번역, 자리표·한글·줄바꿈 검사). **끝: en · ja · zh-Hant · es**(각 552/553, 「한」은 비움). **남음 16**: th id ms fil km lo hi uz kk mn pt de fr it nl vi. 묶음(`assets/data/i18n/`)은 다시 쌌지만 서버 원고에는 아직 안 올림. 번역 화면의 「한국어」 표시는 20개 언어 모두 「뜻」으로, 상표는 Talkverse 로 통일.
- **글쓴이 표시(uk 전달)**: 편 파일 `written_by`(옛 150편 x · 새 50편 cg) + `~/talkverse/train/written_by/my.tsv`. 스텔라판이 들어오면 도구를 다시 돌린다. uk 회신(「글쓴이 표시 — …」「새 회화 앱 반영 — n편」「메뉴 다시 옮김 — …」)은 아직 안 보냄 — 멈춤 지시로 보고도 보류.
- 바꿔쓰기 학습셋 `data/train/paraphrase/my.jsonl` 520줄(끝, uk 에 보고함).

## 12-03 저녁까지 — 이 절이 가장 새것(아래 절들의 옛 서술보다 우선)
- **저장소 `app/CLAUDE.md` 는 사용자 결정(12-03 「그냥지움」)으로 지움** — 서명 키·빌드 규칙 등 옛 내용은 git 기록(6571a75 앞)에만 있다. 맨 위 「다시 열면 app/CLAUDE.md」 안내는 옛말.
- **구간 표기 L0·L1·L2·L3**(L0A·L0B 는 L0 로 합침, 내부 키 R1~R3 그대로). 아래 절의 「L0A·L0B」는 옛 표기.
- **L0 과정**: 12문장 이하 23묶음(`l0_sentences.json` `units`), 새 단어 → 문법 한 장 → 문장 → 카드 → 문장 말하기. 문법 한 장 설명은 Claude 가 쓴 것(원어민 검수 전). 지도 핀은 미얀마어용 동네 그림이 없어 못 함(사용자 결정 대기).
- **무료 범위**: 편마다 `free` 표시(45편 = L1 주제별 앞 절반 35 · L2 여행 5 · L3 여행 5) → `Entitlement.dialogueOpen`. 잠금은 편을 여는 화면 안에서(`LockedEpisode`), 커리큘럼 단계·시험은 열 수 있는 편만 센다. 화면 목록 `tool/usage_catalog.json` 194 = free 79 · pro 115(uk 가 서버에 올림).
- **달성률**(사용자 「넣음」): 아래 탭 「달성률」 맨 위 전체 %·갈래 4·배지 20·연속 일수(`services/achievements.dart`·`widgets/achievement_panel.dart`), 배우기 맨 위 요약.
- **화면 언어 21개**(uk 전달 12-03): `core/l10n.dart` `AppLang`(한국어 + 20, my 빼고 vi) · 처음 로그인 때 한 번 묻고 프로필에서 바꿈 · 번역 묶음 `assets/data/i18n/<코드>.json`(서버 원고 대상). 원고 `data/i18n/tr/<코드>.json`, 도구 `tools/i18n/extract_ui.py`(문구 뽑기) → `todo_ui.py out|merge`(빈 것만) → `pack_ui.py`. 20개 언어 끝(문구 553, Haiku 번역·원어민 검수 없음). 「한」 단추(한글 독음)는 어느 언어에서도 그대로.
- **뜻풀이 번역**: `tools/i18n/extract_content.py`(한글 독음 뺌, 10묶음) → `data/i18n/content_tr/<코드>/c*.json` → `pack_content.py`(독음·도구 메모·식별자·미얀마 글자 달라진 것 뺌) → `assets/data/i18n/content_<코드>.json`. 앱은 원고를 읽을 때 `gloss()` 로 바꿈(회화·L0·언어감각·문법·성조·단어). 영어만 끝(3,784/3,801). 옛 DB 화면(동사 활용·문장 찾기)은 아직 한국어. 한국어가 아닐 때 한글 독음을 어떻게 할지는 uk·사용자 답 대기(지금은 한글 그대로).
- **회화 앞 새 단어**: `services/word_book.dart` + `assets/data/words_my.json`(`tools/build_words_my.py`, 절벽 사전 909개) — 편을 처음 열면 L0 밖 새 낱말 12개까지. 「문법 한 장」「누적 단어 포함」은 옛 150편에 편별 문법·표현 자료가 없어 못 넣음.
- **OPI·OPIc 메뉴는 넣지 않음**(사용자 결정). iOS 빌드는 안드로이드와 함께(사용자 결정).
- **아직 안 한 것**: 서버 원고 올리기(`tools/script_publish.py --publish` — L0 묶음·free·words_my·i18n 묶음이 새로 들어감)와 빌드(마지막 빌드 17). M6 디스크 여유 30GB 미만이면 미룸(uk 전달). 그 뒤 기기 확인(L0 흐름·잠금 길목·화면 언어·새 단어).
- **새 회화 50편**: 젬마 50편 다 받음 · 고르기 50편 끝 · Gemini 검수·저장은 `saved/` 참조. 앱·서버·음성에는 사용자 검토 뒤에 넣는다. 음성은 Azure(GPU 차례 필요 없음 — uk 에 「없음」 회신). 서버 녹음: L0 422 · 성조 320 · 회화 3,130줄(빠진 것 없음).

## 새 회화 5편 저장(12-03 오후) — 젬마 → Claude 고르기 → Gemini 검수까지 끝난 첫 묶음
- 저장 위치 `data/review/newdlg/saved/<id>.json`(n1_07~n1_11). 줄마다 출처(젬마 / 젬마+고침 / 밑글)와 Gemini 지적 기록(`gemini`).
- 흐름과 도구: `draft/`(밑글 50편) → `tools/gemma_para_my.py`(`para/`) → Claude 가 `picks/<id>.txt` 에 고른 것 적기 → `tools/newdlg_pick_my.py`(`final/`) → `tools/newdlg_grev_my.py prompts` → Gemini(`GEMINI_FREEFORM=1 GEMINI_MINLINES=1 GEMINI_CDP_PORT=9245 … gemini_batch.py ../data/review/newdlg/list_grev.tsv -j 1 --gap 60`) → `newdlg_grev_my.py apply`(`saved/`). 커버률 `tools/newdlg_cov_my.py draft|final`.
- 젬마는 미얀마어에서 한자·베트남어·영문이 섞인 문장을 자주 냄 → 한 줄씩 봄. 쓸 수 있는 변형은 살리고(구간 낱말·핵심 표현이 사라졌으면 Claude 가 되살림), 뜻·문법이 깨진 것만 버림.
- Gemini 검수는 「고침」이라 적고 문장은 그대로 둔 지적이 많음 → 문장이 바뀐 것만 반영. 받아들이지 않은 지적은 `greject.txt` 에 까닭과 함께. 친구끼리 반말 편에서 ပါ 를 빼라는 지적은 받아들임(다음 편 고를 때도 같은 기준).
- **젬마는 차례제**(uk: 베트남어 → 소수언어 → …): uk 의 「젬마 시작」을 받은 뒤 남은 45편(n1_01~06·n1_12~20·L2 30)을 보냄. 다 받으면 uk 에 「젬마 끝」.

## 새 회화 방식 바뀜(12-03 낮, uk 공지 5821c62c): Claude 밑글 → GB10 젬마 바꿔 말하기 → Claude 검토 → Gemini 검수 → 저장
- Gemini 작성은 멈춤. 새 요청문으로 Gemini 가 이미 쓴 6편(n1_01~06)은 `data/review/newdlg/gemini_written/` 에 따로 둠 — 쓸지는 사용자 결정.
- **밑글 50편 씀**(`data/review/newdlg/draft/<id>.md` — L1 20×8턴, L2 30×12턴, 편마다 핵심 표현 4·6개). L2 는 알렉스(ကျွန်တော်)와 메(ကျွန်မ)가 정중한 말로 이어 가고, 친구 편(n2_16~18)만 반말.
- 젬마: `python3 tools/gemma_para_my.py <id>…` → `para/<id>.json`(줄마다 변형 2개). 한 번에 한 편, 전 세션이 한 줄로 서서 느림(편당 3~15분). 시험(n1_07)에서 16개 중 3개쯤 깨짐(영문 섞임·틀린 조사) → 한 줄씩 봐야 함.
- 남은 차례: 젬마 50편 → Claude 가 줄마다 변형 고르기(통과 없으면 밑글 두고 표시) → Gemini 검수(9245, 로그인돼 있음 — 틀린 문법·어색한 말·섞인 글자 지적) → 고친 것 저장·커밋. **앱·서버·리뷰 페이지·음성에는 아직 넣지 않음.** 끝나면 uk 에 「편 수 · 젬마 통과/버림 · Gemini 지적 수 · 저장 위치」.
- 9245 크롬·터널은 Gemini 검수 때까지 켜 둠(터널 pid `/tmp/claude-501/my_tun9245.pid`).

## Gemini 가 쓴 새 회화 37편 내림 → 새 요청문으로 다시 받는 중(12-03 낮, uk 전달 사용자 지시)
- 내린 것(커밋 15bc427 — git 기록에 남음): 남자판·여자판 37편, 받은 답(raw), Claude 검수 메모, review_state, newdlg_all.json. 앱·운영 서버에는 올라간 적 없음. **앱의 옛 150편은 Gemini 가 쓴 것이 아니어서 그대로**(uk 정정: 대상은 Gemini 가 쓴 회화만).
- 리뷰 페이지(받음 0)·진행률 페이지 다시 올림(리뷰 `1796271873-74d3`, 진행률 `1796271875-e65b`). 리뷰 저장 문서는 없었음(사용자 리뷰 기록 0).
- **막힌 곳**: 9245 크롬의 Gemini 가 로그아웃 상태 — 사용자가 M4 화면의 그 크롬에서 구글 로그인을 해야 함(쿠키 복사 금지). 로그인 탭을 띄워 둠(크롬·터널 켜진 채 — 터널 pid `/tmp/claude-501/my_tun9245.pid`). 로그인 뒤: `cd app && GEMINI_CDP_PORT=9245 /usr/bin/python3 tools/grok/gemini_login.py` → `GEMINI_FREEFORM=1 GEMINI_CDP_PORT=9245 /usr/bin/python3 tools/grok/gemini_batch.py ../data/review/newdlg/list_L1.tsv -j 1 --gap 60`(이어 L2) → `python3 tools/newdlg_my.py check L1|L2` → Claude 검수 → female → merge → 리뷰·진행률 페이지.
- list_L2.tsv 는 예비 13편까지 30줄. check·female·merge 는 아직 PLAN 의 17편만 읽음 — 예비 편을 받으면 plan.json 의 L2 로 옮길 것.

## 새 회화 요청문을 처음부터 새로 씀(12-03, 전자책 세션이 전한 사용자 지시)
- 지시: 섀도잉 책(소장본 — 이름·본문은 저장소에 싣지 않음)의 구성·방식을 기준으로 대화 요청문을 새로, 옛 것은 지우고, 편별로 나눠도 됨.
- 한 것: 옛 요청문 71개(`data/review/newdlg/prompts/`) 지움 → `tools/newdlg_my.py` 의 요청문 부분을 새로 씀 → 편별 50개 다시 만듦(L1 20 · L2 17 + 예비 13). `python3 tools/newdlg_my.py prompts L1|L2 all`.
- 새 요청문의 뼈대: 듣기 → 읽기 → 보고 따라 말하기 → 안 보고 따라 말하기 → 녹음에 쓸 대화. ① 장면 하나에 작은 이야기 ② 한 숨에 따라 말할 입말 ③ 통째로 외울 핵심 표현(L1 4 · L2 6, 답 끝에 「표현 | …」 줄 — check 가 편 JSON `expr` 로 읽음) ④ 뜻이 통하는 번역. 낱말 목록(쓸 수 있는 낱말·먼저 넣을 낱말)은 뺌. 턴 수(8·12)·남자판·이름·배경 규칙은 그대로.
- **하지 않은 것**: 이미 받은 37편을 새 요청문으로 다시 받지 않음(검수·리뷰가 처음으로 돌아가므로 사용자 결정). 다듬기(refine)·고쳐 쓰기(fix) 요청문 코드는 그대로. 앱의 AI 회화 작가 요청문(`tools/prompts/custom_script.md`)도 건드리지 않음.

## 출시국 43개국 — `~/talkverse/LAUNCH_COUNTRIES.md`(uk 전달 12-03, 12-02 확정)
- 첫 출시는 한국 1개국. 중국 본토 제외. 스토어 등록 때 이 43개국만, 인도는 현지 가격. 스토어 설명문·등록 문서의 나라는 이 목록대로.
- 미얀마어에 걸리는 점: 미얀마는 출시국에 들어 있으나 **스토어 결제가 열리는지 등록 때 확인할 나라**.

## 자주 쓰는 문장(L0) 음성 올림(12-03 02:00)
- 211문장 × 남·여 = 422줄, 편 `l0`, 턴 = 문장 번호. 길이 이상 0, 합 476초. 서버 목록 3450 → 3872줄(다른 3450줄은 전과 같음, 목록의 글자가 앱 문장과 전부 같음 — 대조함). 파일 응답 200 확인.
- 앱(빌드 17)은 편 `l0`·문장 번호로 찾아 글자가 같으면 녹음을 쓴다 → 새 빌드 없이 나와야 하지만 기기에서는 아직 확인하지 않음.
- uk 공지의 다른 언어 방식은 편 이름이 `l0_day<N>` — 미얀마어는 `l0` 한 편(앱과 도구가 서로 맞음). 공용으로 맞추라는 말이 오면 그때 바꿈.

## 성조연습 낱말 본보기 음성 올림(12-03 01:40)
- 낱말 160개 × 남·여 = 320줄, 편 `tone_drill`. 길이 이상 0, 합 250초. 서버 목록 3130 → 3450줄(다른 3130줄은 전과 같음 — 대조함). 파일 주소 `…/art/audio/my/tone_drill/<n 3자리>_<m|f>.mp4` 응답 200 확인.
- 첫 실행은 R2 올리기에서 실패(wrangler 가 계정 셋 중 하나를 못 고름). **올릴 때 `CLOUDFLARE_ACCOUNT_ID` 를 talkverse-art 버킷이 있는 계정으로 줘야 한다**(`npx wrangler r2 bucket list` 로 확인). L0 문장 음성도 같은 방법.
- 기기에서 성조연습 화면이 녹음으로 읽는지는 아직 확인하지 않음(빌드 17 그대로 — 앱은 목록을 받아 글자가 같으면 녹음을 씀).

## 음성학·조음 자료(문법 세션 알림 12-02) — 읽기만
- 위치 `~/talkverse/grammar-anim/phon/`(안내 `data/README.md`). 미얀마어: `data/INVENTORY.md` 126행(음소 목록, 자동 추출·검수 전 — 쓰기 전에 직접 검수), `data/NOTES_언어별_조음_발성.md` 55행. 성조 자료(`TONE_성조와_후두.md`)에 미얀마어는 없음.
- 입 단면 그림 `src/commons/sagittal_cc0/`(CC0, 앱에는 이 세트 우선). `articulation_named/` 는 출처 표시 필요. 쓸 때는 내 저장소로 복사. 아직 앱에 쓰지 않음.

## 2026-12-02 사용자 결정(이 창): Gemini 제한 풂 · 「새 회화는 제미나이가 쓰도록 하고 니가 검수해」
- **Gemini 는 미얀마어에서 써도 됨**(「제한 풉니다」) — 내 크롬 9245(`~/chrome-grok-my`, 사용자가 구글 로그인함)로만, `-j 1 --gap 60`, 쓸 때만 켜고 끝나면 끔(터널은 연 pid 만 끔 — pid 파일 `/tmp/claude-501/my_tun9245.pid`). Grok 은 여전히 정지.
- **새 회화 = Gemini 가 쓰고 Claude 가 검수**: 목표 L1 20편×8턴(짧은 채팅) · L2 30편×12턴(연애 위주)은 **남긴 옛 회화 포함 합계**(uk 정정 12-02, 사용자 kk 창 「옛 9 + 새 21」) → 새로 쓸 것 = L1 20편 · **L2 17편**(옛 13 남김). plan.json 의 L2 는 17편, 뺀 13편은 `L2_spare`. 도구 `app/tools/newdlg_my.py prompts|check L1|L2`, 계획 `data/review/newdlg/plan.json`(상황·상대 — Claude 가 정함), 요청문 `prompts/`, Gemini 답 `raw/<id>.md`, 편 `data/review/newdlg/<id>.json`(pass·why·cov). 통과 기준 = 그 레벨까지 낱말 90%↑ + 밖 낱말 4종 이하 + 턴 수 + A 대사에 1인칭·성별 끝말 없음. 걸리면 이유를 붙여 다시 요청. 그다음 Claude 가 읽어 뜻·자연스러움 검수. **앱에는 아직 안 넣음**(화면 변경은 uk 공지 뒤).
- **남자판·여자판 두 벌(사용자 이 창 12-02 「같은 다이얼로그를 DB를 다르게 해서 남자버전 여자버전 두개로 … 여자버전으로 바꿔서 (이름은 스텔라) DB에 넣어 L1선택할때 화자 선택할 수 있게」)**: Gemini 가 **남자 학습자판**(알렉스 အဲလက်စ်, ကျွန်တော်·ခင်ဗျာ 써도 됨)을 쓰고 → Claude 검수 → Claude 가 **여자판**(스텔라 စတယ်လာ, ကျွန်မ·ရှင်)으로 바꿔 `data/review/newdlg/<id>_f.json` 에 따로 둠(`newdlg_my.py female L1|L2` — A 의 남자 말만 자동, 「살펴볼 줄」은 읽고 손으로). 옛 원칙 「A 는 1인칭·성별 끝말 안 씀」은 새 회화에는 적용 안 함(옛 150편은 그대로 남녀 공용). **앱 할 일(아직 안 함)**: 새 L1 을 앱에 넣을 때 화자(남 알렉스 / 여 스텔라) 고르기 — 기존 `LearnerPrefs.gender`(프로필·첫 설정에 이미 있음)를 쓰고 L1 고르는 자리에 선택 단추, 남자판·여자판 자산을 따로(`…/L1/m/`, `…/L1/f/`). 사용자에게 물을 것: L2(연애 위주) 여자판의 상대 — 지금 계획은 상대가 여자 메(မေ)라, 여자판에서는 남자 상대(조 ဇော် 등)로 바꿔야 하는지.
- ⚠ **12-02 오후 세션 계정이 lab → jhaha 로 바뀜**: lab 계정으로 올린 아티팩트(진행률 VUXqLnUndPZugAaiFupEdt · L0 1sbBSK11QFkjyJ8WgYRNzq)는 이 계정에서 읽기·고치기가 안 됨(not found). **진행률 페이지를 jhaha 계정에 새로 올림: https://claude.ai/artifact/Q4oQko1K17TRQf4VLkEeuc (slug baca057a-b1d2-4513-acb4-90a03b900d37)** — 「새 회화 리뷰 진행」 구획(초안 받음·형식 통과·사용자 좋아요·메모·여자판·앱 반영)과 리뷰 페이지 링크 추가(사용자 「진행률 아티팩트에 리뷰진행률도 올려 아티팩트 링크도 달아주고」). 옛 lab 주소는 낡은 채로 남음(계정이 돌아오면 「옮김」 한 줄). 리뷰 상태는 리뷰 아티팩트 db `reviews/newdlg_v1` 을 db_get 으로 읽어 `data/review/newdlg/review_state.json`(ok·notes id 목록, at)에 적고 `progress_my.py` 를 다시 돌려 올린다. 올리기 = publish_files(slug·base_version).
- 새 회화 초안 37편 모두 받음(L1 20·L2 17, 형식 통과 37) — 낱말을 묶어 둔 옛 요청문으로 쓴 25편은 다듬기 요청 필요. 「랜덤 채팅방」→ 언어교류 앱(사용자).
- **12-02 저녁 uk 공지(사용자 uk 창)**: 학습자 이름 전 언어 Alex(남)·Stella(여), 한국 이름·「한국에서 왔어요」 같은 출신 문장 안 씀 → L0 에서 그 문장 뺌(`f1d5841`, Gemini 검수 5문장도 반영 — 210/211 받음, 대부분 그대로 둠), 새 회화 요청문·계획(n1_20·n2_15 상황)에서 한국 뺌. 앱 기본 학습자 이름은 이미 알렉스. 빌드 17 https://apps.talkverse.uk/JoLGd/852 (PC 백업함, 해시 대조는 안 함). 이미 받은 n1_20·n2_15 초안엔 한국이 남아 있을 수 있음 → 다듬기 요청 때 빠짐.
- **12-02 저녁 새 회화 상태**: 37편(L1 20·L2 17) 남자판 = Gemini 작성 → 25편 다듬기 → Claude 검수(L1 메모 `claude_review_L1.json`·`_L1b.json` 12건, L2 `claude_review_L2.json` 10건 — 화자 뒤바뀜·흐름·말투 섞임·성별 말·다른 글자) → Gemini 가 다시 씀 → 자동 점검(다른 글자·성별 말·말투 섞임·နင်·။·한국어 부호) 0건. Claude 가 고친 것은 n2_15 한국어 문장부호뿐. **여자판 37편 만듦**(`<id>_f.json`: 이름 စတယ်လာ, A 의 ကျွန်တော်→ကျွန်မ·ခင်ဗျာ/ဗျ→ရှင်·ကွာ→နော်, 손으로 n1_13 형→오빠·n1_16 ရောင် 뺌) — ကွာ→နော် 과 L2 여자판(상대가 아직 메)은 원어민·사용자 확인 전. 리뷰 페이지에 남자판/여자판 단추. 자연스러움 판단은 Gemini 에 기댐(Claude 는 흐름·화자·말투·번역만 봄). 9245 크롬·터널 끔. 다음: 사용자 리뷰 → 앱에 넣기(L1 고를 때 화자 선택, 남·여 자산 따로) · 음성.
- **남·여판 한 묶음(uk 전달 사용자 「남자판 37편에 검수를 반영했고 여자판 37편 합쳐놔」)**: `data/review/newdlg/newdlg_all.json`(`newdlg_my.py merge` — 편 id 아래 m·f·diff), 리뷰 페이지는 편마다 남자판/여자판 전환·달라진 줄 표시, 진행률은 37편 × 두 판. 편별 파일(`<id>.json`·`<id>_f.json`)은 원본으로 남김 — 고친 뒤엔 merge 다시.
- **음성에 시간창 없음(12-02 사용자 — 전역 CLAUDE.md, uk 전달 「밤에 음성작성한다는 메모리는 지우라고」)**: 이 파일 아래쪽의 「01~07시」 표현은 옛 기록. 다만 `app/tools/tts/tone_words.py` 안의 시각 확인(1~7시 아니면 거부)은 아직 남아 있음 — 이 세션이 빼려다 권한 판단에 막혀 사용자에게 이 창에서 물어 둠. 「풀어도 된다」고 하면 그 줄을 빼고 바로 `--set l0 --upload` → `--upload`, 답이 없으면 12-03 01:07·01:37 예약이 돎.
- **낱말 폭은 통과 조건이 아님(사용자 이 창 12-02 「레벨별 낱말폭을 벗어나는건 괜찮아 자연스러움이 더 중요해」)**: 요청문 첫 조건을 「자연스러움이 가장 중요」로, 낱말 목록은 「쉬운 낱말(참고)」로 바꿈. 검사는 형식(턴 수·남자판에 여자 말 없음·이름 자리표 없음)만, cov·out 은 참고 값. ⚠ 그 전에 받은 L1 20편·L2 앞 5편은 **낱말을 묶어 둔 요청문으로 쓴 것**이라 어색한 줄이 있음(말투 섞임 등) → 「자연스럽게 다시 다듬기」 요청을 한 편씩 보내야 함.
- **새 회화 리뷰 페이지(사용자 「리뷰페이지 아티팩트로 만들어줘」)**: https://claude.ai/artifact/J2fVYU4N3AMahXnikJoh7C (slug 89e6d295-b792-4754-aa12-7d1ba0fa5ce7, 비공개) — 도구 `app/tools/review_newdlg_my.py <나갈 파일>` → publish_files 로 index.html 다시 올림(편이 더 오면 `newdlg_my.py check L1/L2` 뒤 다시). 사용자의 「좋아요」·메모는 아티팩트 db 문서 `reviews/newdlg_v1`{ok,notes} 에 저장(읽기 = db_get) — 저장이 실제로 되는지는 사용자가 눌러 봐야 확인됨.
- **Gemini 보내기 주의(12-02)**: 한 번에 한 편씩(사용자 「한 다이얼로그씩 요청해」). 줄 형식 답은 `GEMINI_FREEFORM=1`. 백그라운드 탭이라 답이 첫 줄에서 멈춰 보이는 일이 잦음 → 도구가 새로 고쳐 끝까지 받게 고침(그 전엔 67번 헛요청).
- L0 문장 211개 Gemini 검수: 요청문·답 `data/review/l0/gemini/l0_<1~8>.*`(30문장씩 「전부 완성본으로 다시 써 달라」). 반영 = 원고 `l0_my_src.txt` 고침 → `build_l0.py` → 빌드. 음성 예약(12-03 01:37)은 반영 뒤 글자로 만들어짐.

## 2026-12-02 소수언어 회화 계획 확정(uk 전달 사용자 mn 창) — 합친 페이지 「미얀마어 절벽구간과 진행률」
- 계획: L3 까지(L4 없음) · 새 회화 L1 20편×8턴(짧은 채팅)·L2 30편×12턴(연애 위주) · 옛 회화는 거의 다 L3(턴 제한 없음, 도메인별). **새 회화 쓰기는 아직 시작 안 함**(누가 쓰는지 사용자 결정 대기), 앱 화면도 그대로.
- 옛 회화 150편 분류(`data/review/cliff/classify_my_20261202.csv`, 기준 = 그 레벨까지 낱말 90%↑ + 레벨 밖 낱말 4종 이하): L1 0 · L2 13 · L3 137. L3 도메인(임시 — 다른 언어 다섯 주제): 여행 25·생활 31(survival 포함)·연애 24·친구·문화 53·일·공부 4. 분류 자료일 뿐 앱의 편 위치는 안 바꿈.
- 낱말 목표(`progress_my_20261202.json`): 그 레벨까지 배우면서 만나는 낱말 L0 45/45 · L1 54/142 · L2 97/479 · L3 88/243. 전체 회화 어디에든 나오는 낱말 L1 130·L2 268·L3 88. 95% 목표를 둘지는 미정.
- 아티팩트 같은 주소(VUXqLnUndPZugAaiFupEdt)를 합친 구성으로 다시 올림: ① 레벨의 뜻과 회화 목표 ② 레벨별 낱말 목표 ③ 절벽구간 표(L3 까지, 회화 열 뺌) ④ 그래프 ⑤ 낱말 목록. 페이지 만드는 스크립트는 저장소에 없음(세션 scratchpad 의 my_cliff.html 을 고쳐 올림) — 다음에 크게 고칠 땐 vi `tools/review/progress_vi.py` 를 본보기로 도구부터 만들 것.
- **베트남어와 같은 형식으로 다시 만듦(사용자 12-02 uk 창)**: 도구 `app/tools/progress_my.py <나갈 파일>`(모양은 `~/talkverse/_shared/cliff_progress_sample_vi.html` 의 style 을 읽음) — ① 레벨의 뜻과 회화 목표 ② 레벨별 낱말 목표 ③ 구간 표·끊는 법·구간별 특징 ④ 그래프 3개(3,000 낱말까지) ⑤ 낱말 목록 ⑥ L0 문장 211개. 같은 주소(VUXqLnUndPZugAaiFupEdt)에 올림, 옛 L0 아티팩트(1sbBSK11QFkjyJ8WgYRNzq)엔 「합친 페이지로 옮김」 한 줄. 다시 올릴 땐 도구로 scratchpad 에 만들고 `url` 로 publish(새 세션이면 먼저 read). 「제외」 낱말 고르기는 안 함(0), 목표 칸은 95% 로 계산해 두고 미정이라고 적음.
- L0 녹음 주소: uk 규격은 episode `l0_day<N>`·글자로 찾기인데 my 는 자체 Azure 라 episode `l0`·턴 = 문장 번호로 붙임(앱·올리기 도구가 서로 맞음). uk 가 통일을 원하면 바꿀 것.

## 2026-12-02 L0 「자주 쓰는 문장」 초안(사용자 이 창 「L0작성방식에 따라 작성하고 아티팩트를 만들어봐」 + uk 공지)
- 211문장(Claude 초안, 원어민·Gemini·Grok 검수 전, 음성·앱 반영 전). L0 낱말(사전 낱말 기준 1~45위) **45/45** 가 문장에 나옴, 문장 속 낱말의 74.5% 가 L0, L0 낱말만으로 된 문장 84. 묶음 12개(대답·알다·되다·있다·가다오다·묻기·하다·부탁·인사·고마움·느낌·가게).
- 원칙(NOTICES 12-02): 길이에 안 맞춤, 많이 쓰는 문장이면 L0 낱말 겹쳐도 됨. 성별 따라 바뀌는 말(ကျွန်တော်/ကျွန်မ·ခင်ဗျာ/ရှင်)은 안 씀, 나·너 = ငါ·မင်း.
- 파일: 원고 `data/review/l0/l0_my_src_20261202.txt`(묶음|문장|뜻 — 고칠 때 이걸 고침) → 계산본 `l0_my_draft_20261202.json`(독음 rd_my·낱말별 구간·L0 낱말 횟수). 만드는 스크립트는 세션 안에서 돌린 것이라 저장소에 없음(다음에 고칠 때 tools 로 옮길 것).
- 아티팩트 https://claude.ai/artifact/1sbBSK11QFkjyJ8WgYRNzq (lab 계정 비공개). 절벽구간 아티팩트에서 회화 커버율 표 두 개 뺌(uk 전달 사용자 지시, 구간 표의 회화 두 열은 남김 — uk 에 물음).
- **앱에 넣음(사용자 12-02 uk 창 「L0는 리뷰없이 바로 게시, 음성도 바로 반영」) — `a54e253`, 빌드 16** https://apps.talkverse.uk/JoLGd/817 (PC `-latest`·`-b16` sha1 afccdac9… 대조 일치): `lib/screens/l0_course_screen.dart`(vi 화면을 옮기지 않고 미얀마어 앱 부품으로 새로 씀 — 하루 20문장 11일, 2일차부터 앞 문장 누적 복습(한국어 보고 떠올리기 → 「알아요/다음에 다시」), 달성률·칭찬만, 영상·그림·AI 칭찬 없음), 자료 `assets/data/l0_sentences.json` = `tools/build_l0.py`(원고 `data/review/l0/l0_my_src.txt`), 메뉴 = 학습 탭 회화 맨 위 + 홈 격자 맨 앞, 무료, 열람 기록 `l0/day<일차>`, 화면 목록 182개(무료 92·유료 90 — uk 에 다시 올려 달라고 함). 테스트 119.
- **L0 음성**: 서버 녹음(편 `l0`, 턴 = 문장 번호) 먼저 → 없으면 기기 TTS. 녹음은 12-03 01:37 예약(`tone_words.py --set l0 --upload`, 세션 닫히면 사라짐). 그림은 사용자가 이 창에서 말할 때까지 안 그림.
- 문장을 고치면: 원고 고침 → `python3 tools/build_l0.py` → 번호가 밀리면 녹음 전체 다시.


- 01:07 실행: Azure 가 429(요청 잦음)로 막아 wav 133/320 만 받고 멈춤(`~/tts_work/my_az/tone_drill/`, 서버에는 0줄 — 올리기 전에 멈춤). 도구를 한 번에 하나씩·429 재시도로 고침. 이어 돌리려던 때는 낮 12시라 도구가 거부(01~07시 원칙). **12-03 01:07 다시 예약(세션 닫히면 사라짐)** — 명령은 그대로 `doppler run … tone_words.py ~/tts_work/my_az --upload`(받은 wav 건너뜀).
- 12-02 공지: 레벨의 뜻·회화 다시 쓰기는 소수언어(my 포함) 대기 — 사용자가 다시 정해 줄 때까지 회화 분류·새 회화·앱 변경 시작하지 않음. 절벽구간 값 L3 끝 909 는 그대로(uk 확인).

## 2026-12-01 사용자 결정(이 창): 「소수언어로 L3까지만 작성」
- 미얀마어는 L3 까지만 만든다(L4 없음). 이 세션은 아티팩트 기준 L3 끝 = 909위(1~909위 909낱말)로 받아들임 — 한국어 방식 L3(1,455위)인지는 사용자 확인 안 받음. 아티팩트 맨 위에 적음. 앱은 아직 안 바꿈.
- 그래프 고침(사용자 지적 「L2 절벽구간 그래프를 잘못 그린 거 아니야?」): 가로축을 제곱근 눈금으로 그려 곡선이 S 꼴로 보였음 → 고른 눈금으로(렌더해서 확인).

## 2026-12-01 절벽구간 분석 아티팩트(uk 전달 사용자 지시 — 분석만, 앱 구간·단원·기록 키는 안 바꿈)
- https://claude.ai/artifact/VUXqLnUndPZugAaiFupEdt (lab 계정, 비공개) · 원본 값 `data/review/cliff/cliff_my_20261201.json` · 페이지 파일은 세션 scratchpad(다시 만들려면 이 JSON 으로).
- 방법 = `~/talkverse/vi/tools/freq/cliff_levels.py`. **기준 표 = 앱 단어장 1,500낱말(`lang_es_top.csv` 의 freq)**: 끝 순위 **36·43·159·466·586·763**, 누적 54.9/59.5/81.8/92.7/94.5/96.4%(vi 누적과 거의 같음 → vi 도 단어장 표 기준으로 보임, 확인은 안 함). 거르지 않은 원래 빈도표(35만 꼴)로 하면 46·59·442·4,021·8,157·21,608 — 아티팩트 「읽을 때 주의」에 적음.
- **지금 아티팩트의 기준 = 사전 낱말만 센 값(uk 전달 사용자 지적 「레마기준이 아니네」, NOTICES 12-01)**: 끝 순위 **37·45·187·666·909·1,301**(값 `data/review/cliff/cliff_my_dict_20261201.json`). 세는 법: 빈도표 꼴 중 사전(ICU 공개 버마어 낱말 목록 4.1만 + 앱 단어장)에 있는 것만, 조사 붙은 꼴은 `check_dialogues.segment` 로 떼어 합침(0.33%), 사전에 없는 꼴 336,482개는 뺌 = 전체 낱말의 8.65%. 남은 낱말 10,850. 회화 150편: 아는 낱말 41.6/44.6/64.1/83.8/86.2/89.4%, 통째 줄 0.3/0.4/2.4/25.0/30.0/39.4%, 담은 구간 낱말 100/100/89/55/35/24%. 사전 파일은 저장소 밖(/tmp, 다시 받으면 됨 — unicode-org/icu burmesedict.txt). 아래 두 값은 견줌용.
- **한국어 확정안 방식(ko 전달 사용자 지시 — 교착어 견줌, `~/talkverse/ko/data/corpus/CLIFF_METHOD_20261201.md`)**: 사전 낱말·5회 이상·상위 5,000 → 끝 **37·45·185·646·1,455**, L4 = 1,456~5,000. 전체 말뭉치 누적 50.3/54.7/74.9/84.9/88.8/91.5%, 회화에서 아는 낱말 41.6/44.6/64.0/83.6/90.3/95.3%, 문법 요소 토큰 41.5%·L0 45개 중 22개. ko 에 보냄(아티팩트에는 안 넣음).
- **다시 돌림(사용자 「다시 돌려봐」) — 원래 자막 빈도표 전체(`corpus/freq_my_split.tsv`, 1,667만 낱말·꼴 35만)**: 끝 순위 **46·59·442·4,021·8,157·21,608**(값 `data/review/cliff/cliff_my_raw_20261201.json`). 자르는 자리별: 5회↑ 43·54·334·2,033·3,276·6,117 / 20회↑ 41·51·281·1,435·2,128·3,446 / 100회↑ 38·48·225·903·1,247·1,783 / 상위 2,000 36·44·176·575·747·1,008. **정정: 누적 몫(55·60·82·93·95·96%)은 방법상 어느 표든 같음 → 「vi 도 단어장 기준으로 보임」은 근거 없는 말이었음.** 어느 기준을 쓸지는 사용자 결정 대기. 빈도표가 OPUS 인지는 기록으로 확정 못 함(자막 말뭉치인 것만 확인).
- 회화 150편(레마, 이름 뺌): 구간까지 아는 낱말 39.6/43.7/61.7/79.6/83.7/85.4%(1,500 까지 91.6), 통째로 읽히는 줄 0.3/0.4/2.5/17.6/26.2/29.6%. 회화가 담은 구간 낱말 100/100/93/70/42/37%.
- 화면은 렌더해서 눈으로 보지 못함(미리보기 도구 없음) — 사용자가 열어 보고 깨진 곳 있으면 고칠 것.
- 12-01 잠금 구멍 공지 확인: 언어감각 「마침 · 다음 회」는 잠금 확인 있음(`SenseCourse.open`), 홈 「오늘의 미션」 없음 → 해당 없음.

## 2026-12-01 절벽구간 이름 다시 바꿈(uk 전달 사용자 지시) — `a311cff`
- 절벽 R1·R2·R3 → 화면 **L0A·L0B·L1**(`DialogueService.kCliffNames`·`cliffLabel`, 소개·단어표·단어창·홈 메뉴·번역 4개 언어), 내부 키 그대로. 회화는 L1~L3(네 단계 안, 그대로). 화면 목록 변화 없음(171). 11-29 에 빠뜨린 홈 메뉴 「L1~L10 · 대화 외우기」 → S1~S10. analyze 0·테스트 117.
- **회화 낱말 ↔ 구간 어긋남(레마 기준, 인물 이름 뺌, 구간 누적 낱말로 읽히는 비율)**: L1 회화 = L0A 44 · L0A+L0B 47 · L1까지 55 · 단어장 1,500 90% / L2 회화 44·48·57·92 / L3 회화 47·51·61·96. 회화를 옮기는 것은 사용자 확정 뒤.
- 맞춤 회화 레벨 「왕초보」(R0)는 그대로 있음 — 「L0A·L0B 에는 회화 없음」과 맞출지 uk 에 물음.
- 빌드 15(Android) https://apps.talkverse.uk/JoLGd/802 · PC `-latest`·`-b15`(sha1 cd3815ca… 대조 일치) · 빌드 산출물 지움(디스크 여유 20GB 대).
- **성조연습 낱말 음성: 11-30 예약은 세션 재시작으로 사라져 안 만들어짐(서버 0줄) → 12-02 01:07 다시 예약(60237cad, 세션 닫히면 또 사라짐 — 아래 명령을 01~07시에).**
- 맞춤 회화 작성기 launchd 는 계속 돎(「대기 없음」).

## 2026-11-29 다시 열림 — 사용자 답(1 응 · 2 ok · 3 응 · 4 나중에 · 5 응) + 베트남어 기준(VI_STANDARD) 맞춤
- 다시 열면 `~/talkverse/CHANGES.md` → `~/talkverse/VI_STANDARD.md` → 이 파일.
- **VI_STANDARD 끝**(`05f5841`): §1 화면 R→L(절벽 R1~R3 → L0~L2, 회화 단계 R1~R3 → L1~L3, 단어창 구간 칩·단원 머리줄·소개 표 포함, 내부 키 그대로 — `DialogueService.stageLabel`·`cliffLabel`) · §2 언어감각 S1~S10(`senseLabel`, 순서·내용은 미얀마어 그대로라 영상 번호 변화 없음) · §3 무료 S5 까지(앱 묶음 `curriculum_my.json` freeSenseLevels 5·rev 4 > 서버 rev 3) · §4 열람 기록 v2(`lib/usage_log.dart` 복사, `lib/services/usage.dart`, 화면 ID `conv/<편>`·`sense/<회>`·`grammar/<스텝>`, 「내 정보」 열람률 칸, 결제 화면 「환불 심사 때 이용 기록이 스토어에 제공될 수 있습니다.」) · 화면 목록 `app/tool/usage_catalog.json` 171개(무료 81·유료 90, `tools/usage_catalog_my.py 14`) → uk 에 올려 달라고 알림 · §5 음성 해당 없음(미달 재생성 목록 없음).
- **⑤ AI 회화 작성 메뉴 보임**(`kCustomScriptLive = true`, 레벨 R0 이름 없어 멈추던 것 고침). **작성기 = 언어별**(uk 결정, VI_STANDARD §6): `app/tools/custom_script_worker.py`(ru 판 옮김 — 학습자 이름 အဲလက်စ် 고정, R0 은 R1 규칙으로 검사, 독음 rd_my, 검사 check_file) + 프롬프트 `app/tools/prompts/custom_script.md`. **시험 1편 ready**(my-dl7iat3l 「구멍 난 우산」 8턴, 검사 오류 0, /pending 200). **launchd `com.talkverse.my.custom-script` 켬(11-29, 사용자 허용 「상시 작업 설치는 이 세션 허용」)** — 5분마다 1편, 첫 실행 「대기 없음」 종료 0, 로그 `~/logs/custom_script/my_worker.log`, 설정 원본 `app/tools/custom_script_launchd.plist`. 끄기 = `launchctl bootout gui/501/com.talkverse.my.custom-script` 뒤 plist 를 `.off_<날짜>` 로. 작성 편은 원어민 확인 없이 나감(Claude 작성·검사기만).
- **① 성조연습 낱말 본보기 음성**: 도구 `app/tools/tts/tone_words.py`(`c465fa7`) — 11-30 01:07 이 세션 예약(CronCreate 36ad5c63, 세션이 닫히면 사라짐 → 다음 세션은 01~07시에 `doppler run -p keys -c prd -- python3 tools/tts/tone_words.py ~/tts_work/my_az --upload` 한 번). 앱 빌드 필요 없음.
- **② 성조연습 실기기 확인** = 사용자 ok — 빌드 14 로 확인. **③ 원어민 표본** = `data/review/native_sample_my.csv`(회화 4편 43줄 + 성조연습 손으로 넣은 낱말 2개, O/X·고칠 말 칸) 사용자에게 보냄. 답이 오면 반영은 Grok 이 정지라 사용자에게 방법을 물을 것. **④ 회화 리뷰 승인** = 나중에.
- **빌드 14**(Android) https://apps.talkverse.uk/JoLGd/785 · PC `burmese_universe-latest.apk`·`-b14.apk`(sha1 2bc68e8f…) · `app/build` 지움. 단독 iOS 는 멈춤이라 안 만듦.
- 멈춤 지시 그대로: Grok 전부 중지 · Gemini 베트남어만 · 단어 작업 베트남어만 · 대화 그림 공개 65편만. 음성은 ① 만 사용자 허락.
- 커밋 안 한 것: `app/data/tts/audio_my.json`(커밋 금지). **11-29 임시 파일 정리(uk 전달 사용자 지시)**: `app/.dart_tool`·`android/.gradle`·`ios/Pods`·`.wrangler`·`__pycache__`·세션 scratchpad 지움 → 약 0.2GB(빌드 전 `flutter pub get`·iOS 는 `pod install` 다시). 남김: `~/tts_work/my_az/wav`(음성 조각 원본), `old_1123/`(옛 R3 조각 43MB — 지울 후보), `app/data/custom_scripts/`(작성기 작업물).

## 상태 한눈에

| 항목 | 상태 |
|---|---|
| 앱 | `~/talkverse/my`(git 루트, GitHub `talkverselab/talkverse-my` **비공개**·Actions 꺼 둠) / Flutter `app/`, 패키지 `burmese_universe` 「미얀마어유니버스」, ID `com.talkverse.my`, 팀 QP8QRMA9CC |
| Android | **빌드 13** https://apps.talkverse.uk/JoLGd/695 (11-25: 성조연습) · **빌드 10** https://apps.talkverse.uk/JoLGd/517 (11-19: 서버 원고 받기·언어감각 L1~L10·외국어 단어·R3 14편 Grok·메모 정리) · 빌드 9 /412 · PC `D:\OneDrive\app project\burmese_universe\` |
| iOS | **TestFlight 2611192019**(빌드 10 과 같은 내용) · 이전 2611091158. Sign in with Apple 권한 들어감(2611082022 부터 — 포털 켬 + `ios_release.sh` 에 entitlements ad-hoc 서명 단계 추가) |
| 서명 키 | alias `burmese`, SHA-1 `8b13253e…34a6`(PKCS12, 키 비번 = 스토어 비번) · Doppler `keys/prd` `SIGNKEY_TALKVERSE_MY_*` + `SIGNKEY_INDEX` · PC `D:\keys\talkverse-my\` · 커밋 금지 |
| 학습자 | **알렉스 `အဲလက်စ်` 고정**(사용자 결정 11-07, {name} 자리표 없음, 1인칭·성별 끝말 안 씀 → 남녀 공용) |
| 회화 | **Grok 재작성 136/150 반영**(11-10 00시대 사용자 지시로 중단): R1 70·R2 50·R3 16(culture·friends 10, life b1~b4, love b1·b2) — 커밋 15bfe03…f9858aa, 시트 `data/review/write/grok_batch_*.md`. **남은 R3 14편**: life_b5, love_b3~b5, travel b1~b5, work b1~b5(초안 그대로, 감정 열 없음; offbeat r3_work_b2·b5 현실화 필요). Grok 3분 제한(`grok_run.py` --wait 180, 넘으면 생성 중지·FAIL). **Gemini 검수 0/150** — PC 9245 Chrome 구글 로그인이 안 됨(쿠키 복사는 구글이 끊음) → 사용자가 RustDesk 로 직접 로그인 필요, 그 뒤 3.1 Pro 로 `gemini_prompt.py --list` → `gemini_batch.py -j 1 --gap 60` |
| 음성 | VoxCPM2 시험 = 미얀마어 판독 불가(whisper 도 미얀마어 못 읽음) → **사용자 결정: Azure**. 키 Doppler `keys/prd` `AZURE_SPEECH_KEY`·`AZURE_SPEECH_REGION`(koreacentral). `tools/tts/azure_tts.py` 로 시험 2편 생성·전송(`~/tts_work/my_az/listen/`) — **사용자 통과 대기**. 통과면 150편 생성 → `pack.py --upload` → `review_html.py` → uk 「REVIEW_my 갱신」 |
| 가격·결제 | PRICING.md 대로 6종(`lang_my_1m·3m·1y·life`, `all_1y·all_life`), 잠금 없음(출시 때 전부 무료). 스토어 상품 등록 전 |
| 스토어 | `app/docs/store/`(설명 한/영·심사 메모·스크린샷 계획·`release_readiness.md` = **출시 불가**, 막는 것 16개). 지금 심사는 한자앱만 |
| 통합 앱 | 연결 준비 완료 `49f2cca`(embed.dart, my_ 접두, 통합 모드 clientId talkverse) — uk 가 통합 앱 빌드 3 에 넣음 |
| 절벽 | 일본어 방식(결합형 분리) R1 47 · R2 60 · R3 122(55/60/70%), 1,500어 89.0% / 2,500어 91.2%. 원본 빈도표 `corpus/`(git 제외)·PC `D:\api_db\talkverse_my\` |

## 2026-11-10 정리·종료 (허브 지시 「M6 꽉 참 — 마무리·캐시 삭제·세션 닫기」)
- 지운 것: `app/build`·`app/.dart_tool`·`app/android/.gradle`·`app/ios/Pods`·`.wrangler/`. 다음 빌드 전 `flutter pub get`·`cd ios && pod install` 필요.
- 지울 후보(남아 있음): 세션 스크래치 `/private/tmp/claude-501/-Users-talkverse-talkverse-my/…/scratchpad/ipa5·8·9·10`(IPA 사본 약 344MB, TestFlight 업로드분).
- 남긴 것: `~/tts_work/my_az`(Azure 시험 음성 2편 — 두 편 대본이 Grok 재작성으로 바뀌어 다시 만들어야 함), `corpus/`, 서명 키.
- 「모든 자산 DB 업로드」(uk 전달 11-10): D1 콘텐츠 표는 `audio_lines`·`art_*` 뿐 — 미얀마어는 확정 음성·장면 컷이 없어 올린 것 0. 회화 150편은 앱 번들+GitHub.
- 다음 할 일: ① ~~R3 남은 14편~~ 11-19 완료 ② 사용자가 PC 9245 Chrome 에 구글 직접 로그인 → Gemini 3.1 Pro 검수 150편 ③ 사용자 결정: chaos 비율 R1 40%·R2 42%·R3 37%(기준 30%) ④ 음성(새벽 01~07시만) → pack.py --upload ⑤ version.json db 올리고 Android+iOS 재빌드.

## 이번 세션(11-07~11-09)에 한 것
- 단어·메뉴 개편(일본어앱 11-07) `788d1ea`: 절벽 단어 20어 단원·타일, 앱 소개, 메뉴 정리, 「문장 말하기」, 낱말 탭 → 단어창·길게 누름 → 글자 조립, 읽기 보조 「독」(기본 미표시).
- 회화 새 구조(R1~R3/주제별 편 파일) + 검사기 v2 + 작성 지침 `3a2025c` → 150편(8개 하위 에이전트) → 로더 교체 `4f0e285`(옛 L1 폐기) → 독음 변환기·알렉스 고정 `618cb7c`.
- 감정 열: `DIALOGUE_WRITER_MY.md` 규칙 + `make_plans.py` 가 턴 `emotion`/`segs` 우선 `d2635ee`. 지금 150편은 규칙 추정 계획.
- 「글자와 발음」 `e54ea1f`(자음 33·모음 부호 13·받침 10·성조 8·반모음 14, 조음 그림 — 출처 표기 없음, 임시) + 「문법 표지 10」 `06eda59`(회화 예문).
- 옛 스플래시 삭제 `87f91be`, 가격·결제 `63809a8`, 스토어 문서 `cca2e71`, 통합 앱 연결 `49f2cca`.
- Android 빌드 5~9 · TestFlight 2611081646 → … → 빌드 9 판(Zealot /375 는 빌드 실패 때 옛 5 가 잘못 다시 올라간 것 — 무시).

## 사용자가 할 일 / 결정 대기
1. **Azure 음성 시험 2편 통과 여부**(`~/tts_work/my_az/listen/azure_*.m4a`, 전송함).
2. 토스 라이브 키: 전자결제 신청 뒤 노트북 바탕화면 `toss.env`(이름=값) → 세션이 Doppler 로 옮기고 uk 에 알림(사이트 결제용, 앱과 무관).
3. 스토어 상품 6종 등록(앱 출시 때), 콘텐츠·검수 완료 뒤 출시 판단.
4. 권한 확인 창 줄이기: Shift+Tab 으로 「모두 허용」 또는 `/permissions` 에 Bash 추가(세션이 스스로 못 바꿈).

## 다음 세션이 할 일
- **11-19 일본어앱 수준 이식**: 「언어감각 익히기」 L1~L10(외울 대화 = 회화 편 턴 그대로, `tools/sense_course_my.py`) · 「외국어 단어」 3단계 + 퀴즈(`tools/gairaigo_my.py`) · 장면 설명의 A → 알렉스(`Dialogue.sceneShown`). 빌드·서버 원고 올리기(`script_publish.py --publish`, sense_course 포함)는 아직. 회화 재작성 뒤에는 `sense_course_my.py --check` → 다르면 다시 생성·구간 확인.
- **회화 원칙 바뀜(uk 전달 2026-11-18, `~/talkverse/LANG_APP_REPLICATE_PROMPT.md` §12 맨 위)**: Claude 는 초안(상황·인물·반전·단어 배치)까지, 대사는 Grok(「빠른」)이 모든 줄 새로 → **그대로 붙여 넣기**(Claude 가 문장 고치지 않음, 고칠 것은 Grok 에 다시). Claude 는 형식·독음·감정 열·단어 칩·검사기만. Grok 시작 전 uk 에 「Grok 대사 작성 N편」 알리고 순서 받기. uk 에 보고함: Grok 안 거친 14편(R3 남은 것) + Grok 뒤 Claude 가 손본 136편 → **사용자 결정 11-18: 섞여 있어도 괜찮음, 136편 그대로**. **11-18~19 남은 14편 완료**(`860cfe2`): 뼈대만 첨부·「빠른」·Grok 대사 그대로(`tools/grok/apply_paste.py` → `space_my.py` 띄어쓰기만 → `add_lemmas.py`). Grok 프로젝트는 지금 계정에 새로 만듦(`prompts/grok_project_my.txt`). → **회화 150편 전부 Grok 거침**, 검사 오류 0. 이 14편은 Gemini 검수 전(`ebe6e4f` 의 150편 검수 답은 옛 초안 기준).
- **R3 14편 Grok 2차(11-19, 사용자 지시 「1 2 3 진행」)**: 지난 Grok 대사 + Gemini 3.1 Pro 지적(한국어 설명 뺌)을 첨부(`GROK_ROUND=2 rewrite_request.py`/`grok_run.py`/`apply_paste.py`, 답 `data/review/rewrite/<id>_grok2.md`) → 14편 모두 첫 시도 OK, 대사 그대로. Grok 감정 curious → neutral(형식). 2차 Gemini 재검수는 아직. 언어감각 L1 참고 예문 1개 다시 뽑음.
- **11-22 음성 없으면 TTS(사용자 지시 uk 경유)**: `lib/services/dialogue_audio.dart` — 서버 `/art/my/audio/manifest`(앱 실행마다 한 번) 에 그 턴 녹음이 있고 `text` 가 지금 대사와 같으면 녹음(mp4, 주소로 재생), 없거나 대사가 바뀌었거나 실패하면 기기 TTS. 리더(`episode_play_pane`)·회화 목록 줄(`dialogue_screen`)이 `speakTurn` 사용. 기기에 my-MM TTS 가 없으면(`TtsService.available`) 재생 때 한 번 안내 스낵바, 녹음 있는 줄은 소리 남. 문법 표지 10 예문을 R3 2차 대사에 맞춰 다시 뽑음(`tools/particle_examples.py`, 테스트 85 통과). → **빌드 11**(Zealot /571, TestFlight 2611221952).
- **11-22 사용자 지시(uk 경유) 「막힌 거 각자 판단대로 완료」 + 「Azure 시험 2편 판정 - 그냥 진행」 — 이 세션이 고른 것**:
  ① 음성 = Azure 로 150편. R3 2차 14편의 감정 계획이 옛 대사 그대로여서 `make_plans.py` 로 다시 만듦(검사 150편 문제 0·조각 1565). 옛 대본 시험 wav 2편(r1_love_a1·r1_survival_s1) 지움. **11-23 01:07~01:20 Azure 전편 생성 완료(2212조각·114분, 길이·음량 이상 0) → pack.py --upload 150편 → 서버 매니페스트 3130개(150편·남녀), 1565턴 전부·대사 일치 0 다름 → REVIEW_my 음성 150편.** **11-24 01:07~ R3 14편(Grok 3차로 대사 바뀜) 음성 다시: 옛 wav `~/tts_work/my_az/old_1123/`(지울 후보) → Azure 314조각(길이·음량 이상 0) → pack 업로드 → 서버 매니페스트 3130개, 150편·1565턴 대사 일치 0 다름 → REVIEW_my 갱신.** 앱(빌드 11~)은 녹음 먼저 재생. wav 원본 `~/tts_work/my_az/wav`(317MB, 서버에 올라감).
  ② R3 2차 14편 Gemini 재검수 = **안 함**. GEMINI_REVIEW_GUIDE 「재검수는 수렴하지 않음, 한 번 검수하고 반영」 — 1차 지적을 Grok 2차에 이미 반영. 크롬도 안 켬. 출시 전 원어민 표본 확인 권장은 그대로.
  ⓧ **11-26 사용자 지시(uk 전달): 「모든세션전달 그록 작업 중지」** — 모든 세션 Grok 작업(그림·회화 등) 멈춤, 새로 보내지 않음. 아래 11-25 줄보다 우선. 다시 시작은 사용자가 말할 때만. 미얀마어는 확인해 보니 도는 Grok·예약·9245 크롬 없음(M6·M4).
  ⓧ **11-25 낮 사용자 지시(uk 전달): Grok 은 짐프리·문법·베트남어·uk 만** — 미얀마어는 Grok 크롬(9245) 켜지 말 것, 자리 배정도 당분간 없음. 풀리면 uk 가 알림.
  ⓧ **11-25 낮 사용자 지시(uk 전달): 단어 작업(목록 새로 쓰기·늘리기·단어 그림 요청)은 베트남어 말고 멈춤** — 첫 출시 언어가 일본어 → 베트남어(통합 앱). 풀리면 uk 가 알림. 미얀마어는 하던 단어 작업 없음(uk 쪽 다시 그리기 40장 보류).
  ⓧ **11-25 낮 사용자 지시(uk 전달): Gemini 는 지금 베트남어 세션만** — 9226·9227 모두 검수 요청·창 열기 금지, 풀리면 uk 가 알림. 지금 Gemini 를 기다리는 미얀마어 일은 없음(밀린 편 0). (12-02: 9226 은 베트남어 전용으로 굳음 — 풀려도 미얀마어는 9245 만.)
  ⓧ **11-25 사용자 지시(uk 전달): 회화 장면 그림은 공개 65편 것만. 65편 밖은 단어 그림이 끝날 때까지 멈춤** — 새로 그리거나 발주하지 말 것.
  ③ 장면 컷 = 편당 4장 × 150편(남·여 판)은 Grok 그림 순서가 uk 몫이라 uk 에 순서 요청. → uk 답(11-22): 지금 Grok 8세션 공용·큰 그림 일은 mn·tr·pl 대사 뒤(my → it). **심사용 10장 먼저 끼워 넣기로 고름: r1_survival_s1 컷 1~4 · r1_love_a1 컷 1~4 · r1_culture_a1 컷 1·4**(첫 화면에 보이는 R1 첫 편 + 음성 시험 편, 컷 4 = 반전). 순서: ru → ar → hi → kk → **my** → pt — 카자흐어앱 「Grok 끝」 = 「my 시작」. 돌리기 `bash app/tools/grok/scenes_run.sh r1_survival_s1:1,2,3,4 r1_love_a1:1,2,3,4 r1_culture_a1:1,4`(부하 확인·크롬 켜고 끄기 포함, 「빠른」, 컷마다 새 챗, 요청문 `scene_prompts_my.py`) → 끝나면 uk·포르투갈어앱에 「Grok 끝」. Gemini 를 다시 돌릴 땐 페르시아어앱에 선택기(모델 이름 바뀜) 물어볼 것. **11-22 16시대 완료: 심사용 10장 받음(「빠른」, 한도 경고 없음, 크롬·터널 끔, uk·pt 에 「Grok 끝」) → `app/tools/scene_upload.py`(힌디어앱 것 옮김, 원본 `data/review/scenes/<편>_<컷>.jpg`) 로 R2 `scene/my/` + D1 `art_scenes` 10줄, 매니페스트 `/art/my/scene/manifest` 10개 확인.** 흠: survival 점원 모자가 컷 1·4 에만(다시 안 그림). 내려받기는 canvas 방식(새 탭 fetch 가 빈 값, kk 방식). 사용자 리뷰 → `approved` 는 사용자 몫으로 남김.
- **메모 칸 정리(uk 알림 11-19)**: 작성용 구성 표시(심쿵·반전·의외·콜백·킥·일이 커진다·읽씹·여운·암기 한 줄 등) 144줄 지움(낱말 풀이·문화 설명·헷갈리는 낱말 설명은 남김, 대사 그대로), db 6. Grok 「새로 씀·필수」 표시·밀린 칸 값은 0. 새 대사와 안 맞던 옛 메모 12줄(r3_life_b3 6줄은 한 턴씩 밀려 있었음) 새 대사에 맞춰 다시 씀 — 검사는 메모 속 미얀마어 낱말이 그 턴에 있는지로만 함.
- **서버 원고 받기(일본어앱 113·114 이식, `04fded4`)**: 서버 첫 올리기 `python3 app/tools/script_publish.py --init` 은 자동 판단이 막아 사용자 확인 대기(기준표 rev 1 은 커밋됨). 남은 일본어앱 수준: 언어감각 과정·단어 3단계 퀴즈·회화 그림 10장, 그 뒤 Android+iOS 빌드. `letter_chart_test` 「문법 표지 10」 예문 시험은 재작성 뒤부터 실패(기존 문제).
- **Grok 사용법 바뀜(허브 공지 2026-11-09, `~/logs/rc/RELAY_grok_20261109.md`)**: 한자 세션 대행 **중단** — 이 세션이 직접 한다. M4 에 자기 Chrome(포트는 `~/talkverse/GROK_CHROME_PORTS.md` 배정)을 켜고 `ssh macmini4 /usr/bin/python3 ~/talkverse-uk/tools/grok_cookie_sync.py 9231 <자기 포트>` 로 쿠키 동기화(옛 계정·한도 남음), 도구는 M6 `~/Hanja/tools/grok_req.py`·`grok_cdp.py` 를 `app/tools/` 로 복사. uk 의 방(9231)은 건드리지 않는다.
- Grok 재작성(11-09 13:30 이후, `~/talkverse/GROK_PROMPT_GUIDE.md`, 편마다 새 방, 감정 열 `emotion`/`segs` 채우기) → Gemini 검수(필수, `~/talkverse/GEMINI_REVIEW_GUIDE.md`, -j 1 --gap 60) → 사용자 리뷰 → `approved` → 장면 컷(편당 4장, 한자 세션 경유).
- Azure 통과 시: `doppler run -p keys -c prd -- python3 app/tools/tts/azure_tts.py ~/tts_work/my_az`(전편) → `pack.py ~/tts_work/my_az/wav <편…> --upload` → `review_html.py` → uk 「REVIEW_my 갱신」. VoxCPM2 경로(`make_jobs.py`·PC)는 쓰지 않음.
- 조연 캐릭터 시트 2장(Grok), 조음 그림 Grok 교체, 문법 강의 확장, 주제 단어 그림.
- 앱을 고치면 Android·iOS 항상 함께(`app/CLAUDE.md` §6). M6 빌드는 빌드 실패 시 멈추는 스크립트로(스크래치 `build5.sh` 형식: `flutter build apk … || exit 1` → zealot_push → PC 백업 → `ios_release.sh`).

## 공통 메모
- 빌드 뒤 `app/linux|macos|windows` 플러그인 등록 파일·`ios/Podfile.lock` 잡음은 `git checkout --`. `app/data/tts/audio_my.json` 은 시험 묶음 산출물 — 커밋하지 않음.
- 그림 요청은 한자 세션 경유(그림만), 글 시안은 직접. 사용자 결정이 필요하면 PushNotification.

## 2026-11-22 밤 — 토크버스 커리큘럼 메뉴 · AI 회화 작성(숨김) (uk 전달, 전 언어 공통 `~/talkverse/CURRICULUM_SPEC.md` §10·§11)
- 커리큘럼 = **일본어 기준 구현(ja ceb91c3)을 그대로 옮김**: `lib/services/curriculum_service.dart` · `lib/screens/curriculum_screen.dart` · `test/curriculum_test.dart`(12건) · l10n_dict 커리큘럼 줄(en/ja/zh). 미얀마어 맞춤: `t.ja`→`t.tl`(괄호 주석 뺌), `DialogueService.levels`→`regions`, `d.view()` 없음(녹음 글 바꿔 보이기는 미얀마어엔 아직 없음), SealStamp→TileBadge.
- 위치: 홈 「오늘의 학습」 아래 카드(`CurriculumHomeCard`) + 학습 탭 회화 맨 위. 저장 `Prefs` 키 `curriculum_v1` = 실제 `my_curriculum_v1`, `today:{day,new,review}`.
- → **빌드 12**(Zealot /614, TestFlight 2611222156) — 커리큘럼 보임(사용자 「넣어야지」, uk 경유), 칩 줄 Wrap(242d3a3).
- AI 회화 작성 = ja `custom_script_screen.dart`·`custom_script_service.dart` 를 옮겨 서버 `https://talkverse.uk/api/script/my`, `kCustomScriptLive=false` → 학습 탭 회화 칸 「맞춤 회화 만들기」는 숨김. 켜는 것은 사용자 결정(작성기는 uk 공용으로 만들 예정, 결제 흐름 없음).
- **11-23 이용권(사용자 「1 2 모두 진행」, 범위 = ~/talkverse/PAYWALL_SPEC.md uk 정함)**: 무료 = 커리큘럼 1단계·회화 R1·문법 1~2스텝·언어감각 1급·글자·단어 / 유료 = 그 밖(`Entitlement.dialogueOpen·stageOpen·grammarStepOpen·senseLevelOpen`, 값은 커리큘럼 JSON rev 2 의 단계 free·freeSteps·freeSenseLevels). 잠긴 곳은 자물쇠 → 결제 화면(`Entitlement.gate`). 결제 화면: 혜택 = 유료 목록, 가격은 스토어 값만(원화·할인 코드 뺌), 상품 못 받으면 「다시 시도·닫기」(10초 제한), 구매 복원·약관 링크. 저장 `my_entitlement_v1` + 종합 `all_entitlement_v1`(접두 없음), 시작 때 조용히 복원 조회. 서버 `/api/curriculum/my` rev 2 확인(1단계 free). 심사 수정 A(입구 숨김)는 uk 가 취소 → 되돌림.
- **11-23 심사 점검 수정(uk 「심사막을 부분 다 수정」)**: ~~A 입구 숨김~~(취소) · B 「이메일로 로그인」(괄호 뺌) · C 결제 화면 문구 iOS/안드로이드 가름 · D 구독 해지 안내 앱 이름 → Talkverse · E 서버에 없는 로그인 제공자는 숨김(「준비 중」 입구 없앰) · F 회화 편 JSON 의 `review` 칸(작업 기록·AI 이름)을 로컬 `data/review/worklog/<편>.json` 으로 옮기고 앱 묶음·서버 원고에서 뺌 — `tools/worklog.py --check`(script_publish 가 올리기 전에 검사), apply_paste·apply_rewrite·review_html 은 worklog 를 씀. version.json 메모의 AI 이름도 뺌.
- **11-23 커리큘럼 §12(사용자 「커리큘럼 내용도 모두 DB 에서 · 5단계까지」, uk 경유)**: `assets/curriculum_my.json`(uk 기본값 ~/talkverse/curriculum/my.json — 1~3단계 70·50·30편, 150편 id 모두 앱과 일치) → 기기에 받아 둔 판 → 시작 때 `GET talkverse.uk/api/curriculum/my` rev 가 더 높으면 받음(Worker 배포 전엔 404 → 묶음). `CurriculumService.levels`=단계 '1'~'5'(편 0개 숨김, 앱에 없는 id 건너뜀), 옛 R 레벨은 R0·R1→1, R2→2… 로 옮김, JSON 못 쓰면 옛 회화 레벨. 덧붙임: 단계의 title·desc·pick·pass(시험 판정·문구)·daily(가볍게·보통·집중 새 편 수)도 JSON(없으면 기본). prep 은 my 에 없음. 테스트 +6(108 통과).
- **11-23 문법 스텝 틀(사용자 「스텝 10까지 미리 만들고 DB 업데이트로」→「15까지」→「빌드 없이 늘거나 줄게」, uk 경유)**: `assets/data/grammar/steps.json`(스텝 번호·제목·순서·내용 파일, 지금 1~15) → `GrammarLesson.loadAll` 이 서버 원고 판(없으면 묶음)의 목록 그대로 그림, 내용 파일이 없거나 패턴이 비면 숨김(「준비 중」 없음). 언어감각도 빈 급 숨김. 내용 있는 스텝 1/15(lesson1). 새 스텝 = `lessonN.json` 쓰고 steps.json 에 줄 → `script_publish.py --publish`. 서버 rev 4(`4be8687`).
- **12-02 사용자가 9245 크롬(`~/chrome-grok-my`)에 구글 로그인함**(이 창 「9245 크롬 열어줘」→「됐어」, 탭이 gemini.google.com/app 로 넘어간 것 확인 뒤 크롬 끔). Gemini 는 아직 베트남어 전용이라 요청은 보내지 않음 — 풀리면 `GEMINI_CDP_PORT=9245` 로.
- ⚠ **12-02 uk: M4 9226 크롬(~/chrome-grok-vi)과 그 터널은 베트남어 세션 전용 — 미얀마어는 쓰지도 끄지도 않는다.** 아래 줄의 「9226 공용」 방식은 무효(기록으로만 남김), `gemini_run_9226.sh` 는 지움, Gemini 도구 기본 포트는 9245(내 크롬 `~/chrome-grok-my`). 구글 로그인은 사용자가 9245 크롬에 직접(쿠키 복사 금지) — 안 돼 있으면 이 창에서 사용자에게 요청하고 보류. 터널은 내가 연 pid 만 끈다(패턴 pkill 금지).
- **11-22 23시대 Gemini 계속(사용자 「완료되더라도 제미나이 검수는 풀리면 계속」, uk 경유)**: 남은 검수 = R3 14편(11-18 Grok 이 새로 쓰고 11-19 2차까지 — 지금 대사는 Gemini 를 한 번도 안 거침, 옛 초안 검수 답은 `<편>_gemini_v1.md` 로 보관). 목록 `data/review/gemini_list_r3b.tsv`(14줄) → `GEMINI_CDP_PORT=<포트> /usr/bin/python3 app/tools/grok/gemini_batch.py data/review/gemini_list_r3b.tsv -j 1 --gap 60`. 이 세션 크롬(M4 9245 `~/chrome-grok-my`)엔 구글 로그인이 없고 쿠키 복사 금지 → uk 순서표(11-22): M4 9226(`~/chrome-grok-vi`) 공용, kk → hi → fa → **my(4번째)** → pl → hu, uk 가 차례를 알려 주면 `bash app/tools/grok/gemini_run_9226.sh`(다른 세션 탭 있으면 건너뜀, 내가 켠 크롬만 끔) → uk 에 「Gemini 끝 — 편 수·지적 수」. **11-23: 9226 로그아웃(쿠키 복사로는 안 됨) — uk 「9226 로그인 확인」 뒤에만**, 스크립트가 `gemini_login.py` 로 판정해 로그아웃이면 물러남(종료 6). 새 순서: kk → hi → fa → **my** → mn → vi → pl → hu. **11-23 04:11~04:30 완료: 14편 모두 첫 시도 OK(「심층 분석 4 Neon」), 줄 단위 지적 약 97개(편당 0~16) — 반영은 「재개」 뒤 Grok.** **11-23 09시대 「재개」(uk 1차): Grok 3차 14편 반영 완료** — `GROK_ROUND=3 bash app/tools/grok/rewrite_run.sh <편…>`(크롬 9245 켜고 끔, 한도면 멈춤 `GROK_STOP_ON_LIMIT`), 지적은 괄호 속 미얀마어 고칠 말까지 전달, `apply_paste.py`(감정 형식 2곳만 손봄: 「/ 반전」 꼬리·urgent→worried) → `space_my` → `add_lemmas`. r3_work_b5 는 미얀마어 줄에 한국어(그렇다·얼마나)·단어장 밖 낱말이 섞여 4·5차로 다시(GROK_EXTRA). 검사 오류 0, 언어감각 1문장 다시 뽑음, 감정 계획 다시. 바뀐 턴은 녹음 대사와 달라 앱이 기기 TTS — 다음 새벽 Azure 14편 다시 생성. 지적 반영은 「재개」 뒤(Grok).

## 성조연습 (2026-11-25, 사용자 지시 — 중국어앱 것을 미얀마어에 맞게, 기준 문서 `~/talkverse/TONE_DRILL_PORT.md`)
- 커밋 `9028d68` · Android **빌드 13**(Zealot /695, PC 백업 b13). iOS 단독 빌드는 멈춤 상태라 안 올림(통합 앱은 uk 몫 — 새 의존성 알림 보냄).
- 메뉴: 학습 탭 「기초」 → 「성조연습」(`lib/screens/tone_drill_screen.dart`). 무료(자물쇠 없음).
- 성조 4(낮은 l · 높은 h · 삐걱 c · 막힌 s) × 4 = **조합 16칸**, 2음절 낱말 160개(칸마다 4~12개 = 묶음 1~3개, 묶음 = 낱말 4 + 문장 1). 낱말 2 → 3 → 4개 → 문장.
- 낱말 판정 = 포팅 문서 3절의 1번 길을 고쳐 씀: 본보기 음성 대신 **성조별 대표 모양**(`idealTone`)과 음절별로 모양 비교(`compareContours`) → 「참고 점수」. 음절 나누기는 모듈의 `splitSyllables`. 길이도 재서 삐걱·막힌을 길게 끌면 「더 짧게」, 낮은·높은을 너무 짧게 끊으면 「더 길게」. **목소리 질(조임·끊김)은 못 잰다 — 화면에 그렇게 적음.** 문장은 회화 녹음 곡선과 겹쳐 보기(`compareContoursWarped`).
- 변조 안내는 뺌(미얀마어는 이어 말할 때 성조가 바뀌지 않음). 대신 첫 음절을 약하게 줄여 읽는 낱말(ဘုရား·ဖိနပ် …)·맨 자음 음절 낱말·말끝 조각은 자료에서 뺌(`tools/build_tone_drill.py` SKIP·DROP, 성조 규칙 `tools/my_tone.py`).
- 저장: `Prefs`(my_ 접두) `pitch_coach_days_v1`·`pitch_coach_hz_v1`. 자료 `assets/data/tone_drill.json`(assetPath). 녹음 `record`(16kHz PCM, 기기 안에서만) + Android `RECORD_AUDIO` 추가.
- 모듈 `app/packages/talkverse_pitch` = uk 원본 1ba2b2c 복사(고치지 말 것). 중국어 전용 채점(mandarin·word_match)은 안 씀.
- 낱말 「듣기」: 서버 녹음 편 `tone_drill`(턴 = 낱말 번호 n) → 없으면 기기 TTS → 그것도 없으면 화면 안내. **낱말 녹음은 아직 없음 — 11-26 01:09 예약은 취소함(11-24 밤 사용자 「음성작업 멈춰줘」가 걸려 있어, uk 알림). 사용자가 「성조연습 본보기 160개 Azure 로 만들어도 된다」고 하면 그때: 낱말마다 wav → 편 `tone_drill`·턴 n·m/f 두 줄로 R2·D1 올림(pack.py 방식), 새벽 01~07.** 회화 대사를 다시 쓰면 `python3 tools/build_tone_drill.py` 를 다시 돌릴 것(테스트가 문장 = 지금 대사인지 묶어 둠).
- **기기에서 확인 못 한 것**: 실제 목소리 녹음·채점·그래프(테스트는 합성 음높이로만). 마이크 권한 창, 아이폰 동작.

- **11-25 서버 원고 파일 맞춤**: 목록(index.json)에 있으나 R2 에 없던 `grammar/lesson1.json` 1개를 올림(`script_publish --init` 은 목록만 올리고 파일은 안 올림) → 153개 전부 sha 일치, rev 6 그대로. `--init` 을 다시 쓰면 파일도 같이 올라갔는지 확인할 것. 「데이팅앱 → 언어교류앱」은 해당 글자 없음(내부 분류 `purpose: dating` 은 uk 답대로 둠).
