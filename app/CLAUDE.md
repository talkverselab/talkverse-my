# CLAUDE.md — talkverselab/talkverse-my (미얀마어유니버스)

이 폴더에서 작업하는 모든 세션이 먼저 읽는 규칙. **빌드·배포를 건드리기 전에 반드시 확인할 것.**
2026-11-02 아랍어앱(`~/talkverse/ar`, es형 템플릿)을 복사해 만들었다 — 화면·DB·기능은 de·es·fr·ar 등과 같다.

## 1. 서명 (가장 자주 사고 나는 곳)

- **자체 release 키**(2026-11-02 새로 만듦): `android/app/signing-key.jks`(alias `burmese`) + `android/key.properties` — 둘 다 gitignore, **커밋 금지**.
- 인증서 SHA-1 `8B:13:25:3E:57:19:CD:5B:4F:AE:5D:40:09:BE:93:0F:31:06:34:A6`, SHA-256 `48:64:29:DA:…:3A:B4:EB`.
- 백업 = Doppler `keys/prd` 의 `SIGNKEY_TALKVERSE_MY_ANDROID_APP_SIGNING_KEY_JKS`·`SIGNKEY_TALKVERSE_MY_ANDROID_KEY_PROPERTIES`(base64, `SIGNKEY_INDEX` 에 경로) + PC `D:\keys\talkverse-my\`. 다른 맥에서는 이 둘을 복원해 같은 경로에 둔다.
- `build.gradle.kts` 는 `key.properties` 가 있을 때만 release 를 서명한다(없으면 debug 키 → 폰에 덮어 설치 안 됨).
- **새 키스토어를 만들지 말 것.** 서명이 바뀌면 폰에서 앱을 지워야 하고 학습 기록이 사라진다. `~/.android/debug.keystore` 를 쓰는 다른 언어앱 안내를 이 앱에 따라 하지 말 것.
- CI(`.github/workflows/release.yml`)는 리포 시크릿 `KEYSTORE_BASE64`·`KEYSTORE_PASSWORD`·`KEY_PASSWORD`·`KEY_ALIAS`(=`burmese`)로 같은 키를 복원한다 — 저장소를 만들면 사용자가 등록(값은 Doppler 에서).
- 설치 실패 `INSTALL_FAILED_UPDATE_INCOMPATIBLE` → 앱을 지우지 말고 `apksigner verify --print-certs <apk> | grep SHA-1` 로 서명부터 확인(`8b13253e5719cd5b4fae5d4009be930f310634a6` 여야 한다).

## 2. 이름·ID

- pubspec `name: burmese_universe`, 표시 이름 「미얀마어유니버스」(`android:label`, `CFBundleDisplayName`).
- Android `applicationId = com.talkverse.my`(namespace 는 템플릿 공용 `com.talkverse.app`), iOS 번들 ID `com.talkverse.my`(RunnerTests `com.talkverse.my.RunnerTests`), 팀 `QP8QRMA9CC`.
- Drift DB 이름 `burmese_universe`. 대상어 칸 이름은 템플릿 그대로 `es`(회화)·`tx`(단어)·`tl`(표현) — "대상어"로 읽는다.
- TTS/음성 인식 로캘 `my-MM`(`lib/services/tts_service.dart`). 번들 음성 파일 없음(`audio_manifest.json` 비어 있음) → 기기 TTS 에 의존. 폰에 미얀마어 TTS 음성이 없으면 소리가 안 난다(설정 → TTS 에서 설치).
- 언어 배지색 `AppColors.lusa = #C59A3F`(talkverse.uk 미얀마어 카드 `--c`).

## 3. 콘텐츠 — 자체 제작만

- **⛔ 콘텐츠 생성 금지(사용자 지시 2026-11-02, talkverse.uk 세션 전달)**: 회화·단어·예문·문법 설명·음성·그림 등 새 학습 콘텐츠를 만들거나 다시 쓰지 않는다. R1 56턴은 draft 그대로 두고 늘리지 않는다. 허용 = 저작권 정리·버그 수정·문서·빌드·로그인/동기화 연결. 해제는 사용자 지시로.

- **회화 데이터 = 편 파일(2026-11-07 새 구조, 옛 `dialogues/L1.json`·`_meta.json` 폐기)**: `assets/data/dialogues/R<1|2|3>/<주제>/<편id>.json`(스키마 `docs/DIALOGUE_WRITER_MY.md`). 앱은 `DialogueService` 가 AssetManifest 로 파일을 찾아 읽는다 — **주제 폴더마다 `pubspec.yaml` `assets:` 에 적혀 있어야 번들에 들어간다**(R1 survival·friends·love·life·travel·culture, R2 friends·love·life·travel·culture, R3 friends·love·life·travel·culture·work; 새 주제 폴더는 pubspec 에 추가, `test/dialogue_reader_test.dart` 가 디스크 ↔ 번들 차이를 잡는다). 빈 폴더는 git 에 안 올라가므로 새 클론에서 빌드하려면 그 폴더에 편이 하나는 있어야 한다. 로더가 기대하는 칸: 편 `id`(= 파일 이름)·`region`·`island`·`kind`·`title`·`emoji`·`scene`·`speakers`(A 는 `အဲလက်စ်` 알렉스 고정)·`twist`·`twist_type`·`flags`·`status`, 턴 `num`·`speaker`·`my`·`rd`·`ko`·`note`(null 가능)·`tags`·`new`·(채팅) `ui`·`at`·`stamp`·`read`, `lemmas` 는 없어도 됨(빈 칩). 화자 성별은 이름표(`DialogueService.nameGender`: စုစု·မေ 여, ကိုကို·ဇော် 남, 역할명은 어머니·할머니·언니·누나·이모·아주머니·여 가 들어가면 여, 그 밖 남) — 새 고정 인물이 생기면 이 표에 추가. Drift `turns` 표(「문장 말하기」·「문장 카드」·청크 검색)는 `SeedLoader` 가 같은 편 파일에서 채운다.
- 생성기 **`tools/content_my.py`** 는 표현 포인트 `grammar/lesson1.json`·단어 `vocab/travel_words.json`·회화 표현 `vocab/travel_expressions.json`(편 파일의 턴을 주제별로 모음)·`audio_manifest.json` 만 쓴다(회화·빈도 단어는 안 씀). **`tools/add_lemmas.py`**(인자 없으면 `dialogues/R*/` 전부, 폴더·파일을 주면 그 범위)가 턴마다 `lemmas`([표면형, 기본형, 라틴 읽기] — 공백 어절, 읽기는 talkversehanja `words/my.csv`)를 채우고 단어장에 없는 레마를 `<git 루트>/data/review/write/missing_lemmas.csv` 로 쓴다(uk 세션에 넘기는 목록). 편을 쓰거나 고친 뒤 작가 세션이 직접 돌린다.
- **단어 번들 표(2026-11-07)**: `freq/word_readings_my.json`(단어 → 읽기, `tools/word_readings.py` — Drift 스키마는 그대로, `WordService.readings()`), `freq/conv_words_my.json`(회화 레마 중 rank 3001~, 인물 이름 제외, `tools/conv_words.py` — 절벽 단어 「회화 단어 포함」이 화면에서만 합친다). 단어표나 회화를 바꾸면 이 둘을 다시 돌린다.
- **DB 업데이트 번호 `assets/data/version.json` `db`**(2026-11-04): 단어·회화 데이터를 바꾸면 이 번호를 올린다 — `SeedLoader` 가 저장 번호와 다르면 DB 를 전부 다시 채운다(옛 `db_seeded_v2`·`words_cliff_v1` 키는 폐지). 그림(단어·장면)은 시작 때 `ContentSync` 가 매니페스트 해시로 기기에 내려받는다(`lib/services/content_sync.dart`, 그림은 `artProvider(url)` 로만).
- **빈도 단어 = 절벽 1,500단어**(2026-11-03, 사용자 지시): `assets/data/freq/lang_es_top.csv` 는 그림 단어 목록(`talkversehanja` `talkverse_art/words/my.csv`)과 같은 1,500단어 + 빈도(백만 분율)·누적%·구간(R1~R3, 그 밖은 EXT). 원본 빈도표는 `corpus/freq_my.tsv`(git 제외, PC `D:\api_db\talkverse_my\`). 이미 설치된 앱은 `version.json` 의 `db` 번호가 바뀌면 다시 채운다. 콘텐츠를 고치려면 이 스크립트를 고치고 다시 실행(`python3 tools/content_my.py`).
- 등장인물 A 알렉스(အဲလက်စ်, 학습자 — 국적·성별 비고정, 1인칭·성별 끝말 안 씀) · B 수수·메·코코·조(`CHARACTERS.md`). 표준 미얀마어 구어(양곤), 1인칭은 화자 성별에 맞춰 ကျွန်တော်/ကျွန်မ.
- **회화는 공통 원칙** https://talkverse.uk/talkverse/dialogue-rules/ (2026-11-02 확정) 을 따른다 — 미얀마어 특이점(독음 표기표·턴 길이·변이·성별판)은 `docs/DIALOGUE_RULES_MY.md`. 바꾼 뒤 `python3 tools/check_dialogues.py`(오류 0 이어야 함) → `python3 tools/make_review_prompts.py` → Grok·Gemini 교차 검수는 사용자가 붙여 넣고 결과를 `docs/review/` 에 저장(세션에 두 모델 키 없음). 원어민 검수 전까지 편 `status: draft`.
- **저작권(사용자 지시 2026-11-02)**: 교재·자막 등 출판물 문장을 앱·저장소에 넣지 않는다. 책 이름·출처도 파일·커밋에 쓰지 않는다. 코퍼스는 빈도·순위 통계만. 참고 자료는 저장소 밖에 둔다.
- **언어감각 익히기·외국어 단어(일본어앱 수준, 사용자 승인 2026-11-19)**: `grammar/sense_course.json` = `tools/sense_course_my.py` 가 만든다 — L1~L10 외울 대화·참고 예문은 **회화 편 턴을 my·rd·ko 그대로**(문장 칸마다 `src` 편 id·턴 번호), Claude 가 쓴 것은 한국어 안내·참고 설명·색 표시 규칙뿐. 회화를 고친 뒤 `python3 tools/sense_course_my.py --check`(다르면 다시 생성; `test/sense_course_test.dart` 도 잡는다). 서버 원고 대상(`script_publish.py`)에 들어 있다. `vocab/gairaigo.json` = `tools/gairaigo_my.py`(영어에서 온 낱말 48개·6줄기·3단계, 문장 없음, 그림은 ArtService 공용 그림이 있으면 나옴).
- `grammar/verbs_core.json` 은 없다(템플릿의 스페인어 동사 활용 화면은 비어 있음 — 미얀마어엔 활용표가 없으므로 그대로 둔다).

## 4. 계정·데이터 — Supabase 금지

- Supabase 는 쓰지 않는다(2026-10-26 공용 프로젝트 402 제한, 사용자 결정). 계정·로그인·구독 = **Talkverse ID**(`https://auth.talkverse.uk`, client_id `my`, 딥링크 `talkverse.my://auth` 등록됨 — 구현은 한자앱 `~/Hanja/hanja-app/lib/data/account.dart`·`purchase.dart` 를 복사), 학습 동기화 = 공용 D1 `talkverse-db`/`talkverse-api`(talkverse.uk 세션이 만들어 알림), 파일 = R2. 아직 앱에 로그인 화면은 없다(템플릿에 없음) — 넣을 때 위 구성으로.

## 5. 아이콘·톤

- 아이콘 = talkverse.uk 세션이 넣는다(`~/talkverse/branding/make_icon.py`, 글자 「က」, Noto Sans Myanmar Bold). **직접 만들지 말 것, `flutter_launcher_icons` 금지**(iOS 번들 ID 를 망가뜨림 — pubspec 에서 뺐다). iOS 는 `AppIcon.appiconset` 에 1024 기본·다크·틴티드 3장만.
- 화면 톤 = `~/talkverse/branding/TONE.md`(아랍어앱에서 이미 적용된 상태로 복사됨).

## 6. 배포

- **앱을 고치면 Android(Zealot)와 iOS(TestFlight)를 항상 함께 빌드·업로드한다**(사용자 지시 2026-11-07, 모든 세션 공통).

- **Zealot 앱이름: 미얀마어유니버스** — `bash tools/zealot_push.sh ["변경 한 줄"]`(최근 release APK 를 올림, 서명 SHA-1 이 §1 과 다르면 거부). 빌드: `flutter build apk --release --build-number=<직전보다 큰 수>`; 첫 Zealot 빌드 번호 = 1(2026-11-02).
- PC 백업: `D:\OneDrive\app project\burmese_universe\burmese_universe-latest.apk`(+ 판별 파일) — 빌드마다.
- iOS: `bash tools/ios_release.sh` (아카이브 → 자동 서명 export → PC 백업 → App Store Connect 업로드). App Store Connect 에 앱 레코드(번들 ID `com.talkverse.my`)가 없으면 `missingApp` → 사용자가 레코드를 만든 뒤 `--no-build` 로 재실행.
- GitHub 저장소 `talkverselab/talkverse-my` — 2026-11-07 비공개로 생성(Actions 꺼 둠). 생기면 `release.yml` 이 main 푸시마다 서명 APK 를 `latest` 릴리스에 올린다. 앱 안 「앱 업데이트」 타일은 2026-11-07 프로필에서 뺐다(배포는 Zealot·TestFlight; `update_screen.dart`·`update_service.dart` 는 파일만 남아 있음).
- 공개 저장소 규칙: 출처(자막·말뭉치·책·영상 이름) 금지, 저작권 원문 금지. 커밋은 바꾼 파일만 경로 지정(`git add -A` 금지).

## 7. 템플릿 공통 규칙(아랍어앱에서 그대로)

- 표시 언어 4종(한국어/English/日本語/中文): UI 문구는 `tr('한국어')`/`trf()`, 번역은 `lib/core/l10n_dict.dart`(12개 앱 공용 원본 `_update_kit/l10n/l10n_dict.dart`). 콘텐츠는 번역 대상 아님. `const Text(tr(...))` 금지.
- 플랫폼 판단은 `lib/core/platform.dart` 의 `isIOS`/`isAndroid` 만. 화면 아래 고정 버튼은 `bottomInset(context)` 를 더한다. iOS 오디오 카테고리(playback) 코드 지우지 말 것.
- `ios/Runner/Info.plist` 의 마이크·음성 인식 권한 문구를 지우면 iOS 크래시. `ITSAppUsesNonExemptEncryption=false` 있음.
- **읽기 보조**: 회화 한글 독음·단어 타일 읽기는 전역 `LearnerPrefs.readingAid`(기본 꺼짐) 하나 — 앱바 「독」(`widgets/reading_toggle.dart`)·리더 독음 칩·프로필 설정이 같은 값. 문장·카드 뒷면의 미얀마어는 `widgets/lemma_sentence.dart`(탭 = 단어 시트, 길게 = 글자 조립 시트). 옛 `KoReadingPrefs`(「한」 버튼)는 문장 카드·문법·주제 단어 등 나머지 화면에 그대로 있다.
- 폰 케이블 설치는 `adb install --user 0 -r <apk>`(듀얼 메신저 프로필 복제 방지).

## 8. 통합 앱(Talkverse) 연결 — 2026-11-09, `~/talkverse/talkverse-app/EMBED_GUIDE.md`

- 연결점 `lib/embed.dart`: `embedInit({embedded})`(초기화 전부, 한 번만) · `embedApp({onSwitchLanguage, onOrientation})`. 단독 `main()` = `embedInit()` + `runApp(embedApp(onOrientation: …))`.
- `lib/core/embed_env.dart`: `embedded`·`assetPath()`(통합이면 `packages/burmese_universe/` 접두)·`unpackAsset()`(AssetManifest 키)·`dataDir()`(Application Support/my)·`dbName = my_burmese_universe`. **새 에셋 읽기는 반드시 `rootBundle.loadString(assetPath(...))`.**
- 설정 저장은 `SharedPreferences` 대신 `lib/core/prefs.dart` 의 `Prefs`(키에 `my_` 자동 접두). 단독 앱은 옛 키·`burmese_universe.sqlite`·`art/` 를 처음 한 번 옮긴다(통합 앱은 안 옮김).
- 통합 모드: `Account.clientId = 'talkverse'`(스킴 `talkverse.my://auth` 그대로), 로그아웃은 `tv_refresh·tv_user·tv_ent` 만 삭제, 결제 스트림은 안 듣고 통합 앱이 `Purchase.onPurchaseUpdates(list)` 로 넘김(completePurchase 는 통합 앱). 프로필 설정 맨 위 「다른 언어 배우기」. 시험 `test/embed_test.dart`.
- 통합 앱 저장소는 이 세션이 고치거나 빌드하지 않는다(연결은 talkverse-uk).
