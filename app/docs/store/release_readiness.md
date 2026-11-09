# 출시 준비 점검 — 미얀마어유니버스 (2026-11-09, 정직한 목록)

기준: `~/talkverse/STORE_DIFFERENTIATION.md` §출시 원칙 — "준비 중" 화면·빈 메뉴·임시 콘텐츠가 남아 있으면 내지 않는다(지침 2.1). 지금 출시 = 한자유니버스만, 언어앱은 완성된 앱부터 하나씩(다음 후보 일본어 → 중국어 → 한국어).

## 결론
**출시 불가.** 회화 150편이 전부 draft(교차 검수·원어민 검수 없음), 음성 녹음이 없고(기기 음성 합성에 의존 — 미얀마어 음성이 없는 폰은 소리가 안 남), 「글자와 발음」의 조음 그림이 임시, 문법 메뉴가 사실상 1강뿐이다. Zealot·TestFlight 로만 쓴다. 미얀마어는 다음 후보 목록에도 아직 없다.

## 막는 것(Blockers)

### 콘텐츠
1. **회화 150편 전부 `status: draft`** (R1 70·R2 50·R3 30, 1,565턴) — `assets/data/dialogues/R*/*/*.json`.
2. **Grok·Gemini 교차 검수 미실시** — `docs/review/2026-11-02_result_grok.md`·`_gemini.md` 가 "아직 없음". 150편 기준 프롬프트도 다시 만들어야 함(`tools/make_review_prompts.py`).
3. **원어민 검수 미실시** — 끝나기 전에는 draft 유지(CLAUDE.md §3).
4. **음성 없음** — `assets/data/audio_manifest.json` 의 `words` 비어 있음, 회화 음성은 제작 전(`docs/DIALOGUE_AUDIO_MY.md`, PC 작업은 uk 세션 「지금 시작」 뒤). 지금은 기기 TTS(`my-MM`) — 대부분 폰에 미얀마어 음성이 없어 무음일 수 있다. 스토어 문안·4.3 문단에 "recorded audio" 를 쓰지 말 것.
5. **조음 위치 그림이 임시** — `lib/widgets/articulation_painter.dart` 머리 주석 "임시 그림 … 출시 전 공용 그림으로 바뀐다". 스크린샷 1번 화면이라 특히 중요.
6. **문법 메뉴가 얇다** — 학습 → 문법 = 강의 1개(「회화 속 표현 포인트」, 단계 1·패턴 7, `assets/data/grammar/lesson1.json`). 강의가 0이면 「아직 문법 강의가 없습니다.」 빈 화면 문구가 뜨는 구조(`grammar_lesson_screen.dart`). 「문법 표지 10」은 글자와 발음 안에 따로 있음.
7. **주제별 단어 그림 칸 비어 있음** — 127단어 전부 `ic: ""`(`assets/data/vocab/travel_words.json`).
8. **절벽 숫자 불일치** — 앱 소개 화면은 47어 55%·60어 60%·122어 70%·1,500어 89.0% 인데, `assets/data/freq/lang_es_top.csv` 의 `cum_pct` 는 47위 52.65%·60위 57.09%·122위 66.89%·1,500위 85.31%, 행 수도 1,519(「1,500단어」와 다름). 스토어 숫자를 쓰기 전에 어느 쪽이 맞는지 정해 하나로 맞출 것.
9. **성별판(여성 말투) 없음** — 학습자 A 가 남녀 공용 대사로 고정(`dialogue_service.dart` TODO). 결함은 아니지만 일본어앱과 다른 점.
10. **콘텐츠 생성 금지 상태**(CLAUDE.md §3, 사용자 2026-11-02) — 위 1~7 중 콘텐츠를 새로 만들어야 하는 항목은 사용자가 금지를 풀어야 진행 가능.

### 화면·코드 잔재
11. **동사 활용 화면** `lib/screens/verb_screen.dart` — 데이터(`grammar/verbs_core.json`) 없음, 메뉴에서 닿지 않는 죽은 파일(스페인어 템플릿). 출시 전 삭제 권장.
12. **앱 안 APK 업데이트 잔재** — `update_screen.dart`·`update_service.dart` 와 `MainActivity.kt` 의 `installApk`(알 수 없는 앱 설치 설정 화면 열기). 설치 패키지 권한은 이번에 뺐지만 코드가 남아 있으면 Play 정책 검토에 걸릴 수 있다 → 삭제.
13. **로그인 「준비 중」 문구** — `login_screen.dart` 는 서버에 없는 제공자를 누르면 "… 로그인은 준비 중입니다" 를 띄운다. 2026-11-09 서버는 google·kakao·naver·apple·이메일 모두 제공 → 지금은 안 보이지만, 출시 전 실제 기기에서 네 가지 로그인 확인.
14. 템플릿 이름 잔재(`spanish_decor.dart`, Drift 칸 `es`·`tx`·`tl`)는 화면에 안 보임 — 문제 아님.

### 결제·스토어
15. **이용권 상품 미등록** — 6개(`lang_my_1m`·`_3m`·`_1y`·`_life`·`all_1y`·`all_life`, `docs/STORE_PRODUCTS.md`). 등록 전에는 시트 버튼이 「스토어에 연결하는 중…」으로 남는다 → [A] 전부 무료판으로 내면서 IAP 를 안 넣으면 프로필 「이용권」 행을 숨길 것.
16. **서버가 새 상품을 아직 모름** — `auth.talkverse.uk/providers` `purchases` = ios·android false. `/me/purchases` 가 새 ID·구독 만료를 처리해야 계정 이용권이 된다.
17. **`ios/Runner/PrivacyInfo.xcprivacy` 없음** — 개인정보 매니페스트 추가.
18. **개인정보처리방침에 마이크·음성 인식 항목 확인** — 「문장 말하기」가 씀(iOS 권한 문구 유지, 지우면 크래시).
19. **App Store Connect** — TestFlight 업로드는 됨(2026-11-03), Apple 로그인 권한 설정 대기. GitHub 저장소 `talkverselab/talkverse-my` 는 있음(공개 여부·CI 시크릿 확인).
20. **스크린샷 미촬영** — 위 5(임시 그림)·1~3(draft) 해결 뒤 `screenshots.md` 순서로.

## 이미 된 것
- 글자와 발음(자음 33·모음 부호 13·받침 10·성조 8·반모음 14, 로마자 기본 감춤), 글자 조립 시트, 문법 표지 10(회화 예문), 회화 150편 리더·낱말 단어 창, 절벽 단어, 문장 말하기·문장/단어 카드·청크 검색.
- 새 가격표 이용권 시트(미선택·기간·자동 갱신·해지 방법·복원·약관/개인정보처리방침), 출시 때 잠금 없음, 계정 삭제 경로, 로그인 동의 안내, 아이콘 버튼 레이블(듣기·지우기·새로 고침), 설치 패키지 권한 제거 — 2026-11-09.
- 4.3 차별화 문안: `listing_ko.md`·`listing_en.md`·`review_notes.md`·`screenshots.md`.
