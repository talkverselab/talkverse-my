# HANDOFF — talkverse-my (미얀마어유니버스) · 2026-11-03

> 이 세션은 사용자 지시(talkverse.uk 세션 전달)로 TestFlight 업로드 뒤 닫는다. 다시 열면 이 파일 → `app/CLAUDE.md` → `CHARACTERS.md` → `app/docs/DIALOGUE_RULES_MY.md` 순서로 읽는다. 공통 절차 = `~/talkverse/LANG_APP_REPLICATE_PROMPT.md`.

## 상태 한눈에

| 항목 | 상태 |
|---|---|
| 앱 | `~/talkverse/my`(git 루트) / Flutter `app/`, `burmese_universe` 「미얀마어유니버스」, ID `com.talkverse.my`(Android·iOS), 팀 QP8QRMA9CC |
| Android | 빌드 3 Zealot https://apps.talkverse.uk/JoLGd/215 (빌드 1 /168, 2 /171) · PC `D:\OneDrive\app project\burmese_universe\` |
| iOS | **TestFlight 업로드 성공 빌드 2611030130**(2026-11-03 01:33) · IPA PC `…\burmese_universe\ios\` · UIDeviceFamily 1·2 |
| 서명 키 | alias `burmese`, SHA-1 `8b13253e…34a6`(PKCS12, 키 비번 = 스토어 비번) · Doppler `keys/prd` `SIGNKEY_TALKVERSE_MY_*` + `SIGNKEY_INDEX` · PC `D:\keys\talkverse-my\` · 커밋 금지 |
| GitHub | **저장소 없음**(로컬 커밋만, 최신 `599d764`) — 사용자 결정 대기 |
| ① 캐릭터 | v1 통과 2026-11-03 — `data/review/art/chars_my_v1.jpg`, 인물표 `CHARACTERS.md`(수수·메·코코·조·학습자 남/여, 포인트색 오커 #A8861C) |
| ② UX | 시안 my-01(글, 이 세션 작성) + 그림 my-02 통과 2026-11-03 — `data/review/uxui/sian_my_01.md`·`sian_my_02.jpg`. **장면 컷 말풍선 없음**(사용자 결정) |
| ③ 아이패드 빌드 | 완료 — 두 화면(레일·왼쪽 목록·오른쪽 상세), 시안 02 리더, 그림 카드, 성과 데스크, 학습자 프로필, **글자 조립 시트**, 로그인·이용권. 시뮬레이터 스크린샷 9장 넘침 0(스크래치, 커밋 안 함) |
| ④ 회화 | **작성 금지 유지**(사용자 지시) — R1 7편 56턴 draft 그대로. 풀리면 **앱 전체 150편·R1~R3 만**(소수언어 정책 2026-11-03, R3 = 61~122위, 일본어 방식) |
| 그림 단어 | `talkverselab/talkversehanja` 3db90f1 `talkverse_art/words/my.csv`(1,500)·`my_food.csv`(50) → `/art/my/manifest` 533개(다른 언어 그림 개념 공유), 나머지는 uk 세션 대기열 |

## 이번에 만든 것(커밋 순)
- `b627911`·`32d506c` 첫 판(아랍어앱 복사)·회화 공통 원칙 R1 56턴(draft) — 이후 콘텐츠 생성 금지.
- `0b111f3`·`5ede9b5` Talkverse ID 로그인·평생 이용권(한자 앱 방식): `lib/data/account.dart`·`purchase.dart`·`entitlement.dart`, `screens/login_screen.dart`·`paywall_screen.dart`, 프로필 계정 칸, Android `CallbackActivity`(talkverse.my), iOS `Runner.entitlements` + pbxproj 3곳. `flutter_secure_storage ^10.3.4`(package_info_plus 8 과 충돌 회피). **잠근 콘텐츠 없음**(무엇을 유료로 할지 사용자 결정).
- `3df0220` 아이패드 두 화면 + 시안 02 리더(인도네시아어앱 1차 복제 기준): `core/pane.dart`, `services/dialogue_service.dart`(L1.json 을 읽기만), `learner_prefs`·`achievement_service`·`art_service`(art/my, 낱말 단위), `screens/dialogue_screen`·`dialogue_card_screen`, `widgets/episode_play_pane`·`achievement_desk`, `integration_test/dialogue_pane_test.dart`·`tools/pane_shots.py`.
- `68f125a` 글자 조립 시트: `services/my_script.dart`(음절 분리·조각 분류 표)·`widgets/glyph_sheet.dart`, 리더 미얀마어 글자 탭 → 시트, 「본 글자」 성과 기록. 겹자음(မင်္ဂ·ကိစ္စ·ဒုက္ခ)은 한 카드. A(학습자) 목소리 남자 고정(데이터 A 대사가 남성 말투 — 성별판 데이터가 생기면 프로필 성별로).
- `599d764` 스크린샷에서 찾은 것: 프로필 ListTile Material 단언, 템플릿 잔재 문구(¡Hola!·PRINCIPIANTE·Minjun & Lucía·Día·rr·turn), 빈 「핵심 동사」 카드 숨김.
- 절벽(공개 자막 텍스트 260만 줄 기준, 누적 50/60/70/80%): R1 1~47 · R2 48~60 · R3 61~122(누적 55/60/70%, 일본어 방식), 그 뒤 EXT(R3 밖 보충) — `app/docs/DIALOGUE_RULES_MY.md` §절벽.

## 사용자가 할 일 / 결정 대기
1. **Sign in with Apple capability** — 업로드된 IPA 서명에 `com.apple.developer.applesignin` 이 **빠져 있다**(프로파일에 없음 — 한자 앱과 같은 원인). 개발자 포털 → Identifiers → `com.talkverse.my` → Sign in with Apple 켜기(Services ID 는 "Group with existing primary"). 그 뒤 `bash app/tools/ios_release.sh` 다시(새 빌드 번호). 그 전 TestFlight 판에서 Apple 로그인은 실패, 구글·카카오·네이버·이메일은 정상.
2. TestFlight 내부 테스트 그룹에 이 앱 추가(처리 5~15분 뒤 보임).
3. GitHub `talkverselab/talkverse-my`(공개) 생성 여부 — 만들면 push + 리포 시크릿 `KEYSTORE_BASE64`·`KEYSTORE_PASSWORD`·`KEY_PASSWORD`·`KEY_ALIAS`(값은 Doppler) → 앱 안 「앱 업데이트」 동작.
4. 평생 이용권으로 잠글 범위(없음 / R2 이상) + 스토어 상품 등록(iOS `com.talkverse.my.lifetime` / Android `lang_my`).
5. 결제 화면 혜택 줄 「R2~R4」 → 「R2~R3」(사용자 결정 2026-11-03, 커밋됨 — 다음 빌드에 반영, 아직 Zealot·TestFlight 에는 옛 문구).
5-1. (해결) 그림 단어 level = R1~R3 + EXT.
6. 회화 작성 허가(④) — 풀리면 150편·R1~R3 상한 안에서(`app/docs/DIALOGUE_RULES_MY.md` §편수·레벨 상한), `LANG_APP_REPLICATE_PROMPT.md` §12 + Gemini 검수(DIALOGUE_RULES_MY.md).

## 다음 세션이 할 일
- **2026-11-04 일본어앱 8가지 변경 이식**(`LANG_APP_REPLICATE_PROMPT.md` §5-1, 원본 ja 9962316): ①오늘의 컷 띠 ②카드 앞면 한국어 ③레마 칩·`missing_lemmas.csv`(→ uk 세션) ④시작 때 그림 내려받기 ⑤`version.json` DB 번호 ⑥이름 묻기 ⑦`_f` 컷 코드 — 이 세션이 진행. **⑧ 조연 캐릭터 시트는 Grok 대기(사용자 지시 11-03)로 보류** — 풀리면 수수·메·코코·조 외 반복 조연(찻집 주인·택시 기사·상인 등)을 시트 2장으로 Grok 요청(한자 세션 경유, `chars_my_v1.jpg` 첨부).
- 위 1번이 끝나면 iOS 재업로드 → `security cms -D -i Payload/Runner.app/embedded.mobileprovision | grep applesignin` 확인.
- 장면 컷(편당 4장)은 회화 approved 뒤 — 한자 세션 경유 Grok 요청(캐릭터 시트 첨부, 말풍선·글자 없음).
- 남/여 말투 칩은 성별판 데이터가 생기면 켠다(지금 숨김).

## 공통 절차 메모
- M6 자원: 빌드 전 `pgrep -f flutter_tools.snapshot | wc -l` < 3, 시뮬레이터는 자기 것 1대만 켜고 끝나면 `xcrun simctl shutdown <UDID>`(이번엔 iPad Pro 11 M5 `ACEBB37E…`).
- 빌드 뒤 `app/linux|macos|windows` 의 플러그인 등록 파일 5개는 잡음 → `git checkout --`.
- Grok·그림 요청은 한자 세션 경유(그림만, 글 시안은 각 세션이 직접). 결과 이름은 글 파일과 겹치지 않게(`_img.md`).
- 사용자 결정이 필요하면 PushNotification(무엇을 정할지 + 보기).
