# HANDOFF — talkverse-my (미얀마어유니버스)

## 2026-11-02 — 앱 생성(아랍어앱 복사) · 첫 빌드

사용자 지시: 아랍어앱(`~/talkverse/ar`)을 복사해 미얀마어 앱을 만들고 빌드. 아랍어 전용은 걷어내고 언어 데이터는 미얀마어로.

### 한 것
- `~/talkverse/ar` 의 커밋 상태(`bc892f2`)를 `git archive` 로 복사(`arzen/`·`app/supabase/`·옛 브랜딩 png·아랍어 README/HANDOFF 제외). 아랍어앱은 RTL·Amiri 글꼴 코드가 없었고(es형 템플릿), 아랍어 흔적은 문구·로캘·메뉴 부제·l10n 사전 항목이라 전부 미얀마어로 바꿈(`grep -P '[\x{0600}-\x{06FF}]' lib` = 0).
- 이름·ID: `burmese_universe` / 「미얀마어유니버스」 / `com.talkverse.my`(Android·iOS 동일), TTS `my-MM`, 배지색 `#C59A3F`.
- 템플릿 잔재 고침: 업데이트 저장소가 `talkverse-de` 를 가리키던 것 → `talkverse-my`; TTS 음성 필터 `startsWith('de')` → `'my'`; 프로필의 `de-DE`·독일 테마 문구. (아랍어앱에도 같은 잔재가 남아 있음 — `lib/services/update_service.dart` 가 `talkverse-de` 릴리스를 받는다. 아랍어앱 세션에 알릴 것.)
- 콘텐츠 자체 제작: `app/tools/content_my.py` → 회화 7편 63턴 · 표현 포인트 7 · 주제 단어 111 · 빈도 108. 출판물 문장·출처 없음.
- 서명 키 새로 만듦(alias `burmese`) → Doppler `keys/prd` `SIGNKEY_TALKVERSE_MY_*` + `SIGNKEY_INDEX` 갱신, PC `D:\keys\talkverse-my\`. `release.yml` 은 `KEYSTORE_BASE64`·`KEYSTORE_PASSWORD`·`KEY_PASSWORD`·`KEY_ALIAS` 시크릿으로 복원하게 바꿈.
- 아이콘 「က」 = talkverse.uk 세션이 넣음(mipmap 5밀도·적응형·iOS 1024 기본/다크/틴티드). 아랍어 `flutter_launcher_icons` 설정·의존성 제거, 옛 `drawable-*/ic_launcher_foreground.png` 삭제.
- `dart analyze` 0건, `flutter test` 통과.

### 2026-11-02 (이어서) — 회화 공통 원칙 적용 · 빌드 2
- talkverse.uk 세션 전달(사용자 결정 14건, https://talkverse.uk/talkverse/dialogue-rules/)대로 회화를 다시 씀: 절벽 R1 7편 × 8턴 = 56턴, 편마다 반전 1회(`twist`), 1단어 단답 없음, 편 메타 `purpose/domain/region/scene/variant`, `status: draft`, 수위 플래그(`haggle`).
- `tools/check_dialogues.py`(자동 검사, 오류 0) · `tools/make_review_prompts.py`(Grok·Gemini 프롬프트 → `docs/review/2026-11-02_prompt.md`, 결과 파일은 빈 틀) · `docs/DIALOGUE_RULES_MY.md`(링크 + 독음 표기표·턴 길이·성별판 규칙).
- Android 빌드 2 Zealot 업로드 + PC 백업.

### 남은 일
- ⛔ **콘텐츠 생성 금지 중**(2026-11-02 사용자 지시) — 아래 3·5번(콘텐츠 확장·음성)은 해제 뒤에. 지금 할 수 있는 것 = 저작권 정리·버그·문서·빌드·로그인/동기화.
0. **Grok·Gemini 교차 검수(사용자)** — `app/docs/review/2026-11-02_prompt.md` 를 두 모델에 붙여 넣고 출력을 `…_result_grok.md`·`…_result_gemini.md` 에 저장 → 세션이 지적 반영. 세션엔 두 모델 API 키가 없다.
1. **GitHub 저장소 `talkverselab/talkverse-my`(공개) 생성 — 사용자 결정 대기.** 만들면 `git remote add origin … && git push -u origin main`, 리포 시크릿 4개 등록(값은 Doppler), 앱 안 「앱 업데이트」가 동작하기 시작.
2. App Store Connect 앱 레코드(번들 ID `com.talkverse.my`, 이름 미얀마어유니버스, 한국어, SKU) — 없으면 업로드 `missingApp`. 레코드 뒤 `bash tools/ios_release.sh --no-build`.
3. 콘텐츠 확장(L2·L3 회화, 단어 500+, 표현 포인트) — `content_my.py` 에 추가. 미얀마어 독음 표기 규칙(된소리·장단)을 한 번 정리해 두면 좋다.
4. Talkverse ID 로그인·평생 이용권 결제 — **착수 보류**(2026-11-02 talkverse.uk 세션 정정: 사용자가 한자 앱 TestFlight 50 에서 먼저 검증한 뒤 재공지). 가이드 `~/talkverse/TALKVERSE_ID_APP_GUIDE.md`. 보류 전 옮겨 둔 코드 = 브랜치 `wip/talkverse-id`(커밋 1ef32f1, pub get·빌드 전): account·purchase·entitlement·login·paywall + 프로필 계정 칸 + main 초기화 + Android 콜백 + iOS entitlements·pbxproj 3곳 + pubspec 의존성. 값: client_id my · talkverse.my://auth · lang my(iOS com.talkverse.my.lifetime / Android lang_my) · 번들 com.talkverse.my — talkverse.uk 세션에 보냄. 재개 = `git merge wip/talkverse-id` → pub get·analyze·빌드. 잠글 콘텐츠는 아직 없음(무엇을 유료로 할지 사용자 결정). 사용자 몫: 포털 App ID 에 Sign in with Apple capability, 스토어 상품 등록.
4-1. **2026-11-02 착수 재개 → M6 과부하로 중단**: `wip/talkverse-id` main 에 병합(0b111f3), `flutter_secure_storage` 11→`^10.3.4`(package_info_plus 8 과 win32 충돌), dart analyze 0·test 통과. 안드로이드 빌드 3 은 `GeneratedPluginRegistrant.java` 컴파일 오류 1건(원인 미확인) → `flutter clean` 뒤 재빌드 도중 M6 메모리 부족으로 talkverse.uk 세션 지시에 따라 종료. 재개 = `flutter build apk --release --build-number=3` 부터(오류 나면 `GeneratedPluginRegistrant.java` 54행 주변의 없는 심볼 확인). Zealot·PC 백업·iOS 는 그 뒤.
5. 폰에서 미얀마어 TTS 음성 유무 확인(없으면 소리 없음) — 필요하면 R2 에 음성 파일을 올리고 `audio_manifest.json` 연결.
