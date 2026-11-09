# 심사 메모(App Review Notes) — 미얀마어유니버스 (2026-11-09)

> ⚠ 아직 제출하지 않는다(`release_readiness.md`, 출시 순서 = 지금은 한자앱만). 제출 때 실제 빌드에 맞춰 숫자·경로를 다시 확인한다.
> 판이 둘이다. **[A] 전부 무료판**(PRICING.md: 출시 때 잠금 없이 전부 무료 — 지금 코드 상태) / **[B] 결제창 출시판**(잠금을 정한 뒤). 제출하는 판의 메모만 붙인다. 4.3 문단은 두 판 공통.
> 데모 계정 비밀번호는 Doppler `keys/prd` `TALKVERSE_REVIEW_ACCOUNT` 에서 복사해 메모 칸에만 넣는다(이 파일에 쓰지 않는다).

## 공통 — 4.3 문단 (필수)
```
[Language-specific app — Guideline 4.3]
This app is one of a family of language-specific apps by Universal Talking Lab (Talkverse). Each app is built from scratch for one target language for Korean speakers and is NOT a re-skin: the Burmese app has its own script & pronunciation module (33 consonants, 13 vowel signs, 10 finals, 8 tones and 14 medials, each with IPA, a Korean approximation, a mouth cross-section of the place of articulation and a tone contour; plus a syllable builder that splits every syllable of a dialogue line into colored consonant / medial / vowel / final / tone pieces), its own grammar tools (the 10 most frequent Burmese markers ကို က မှာ နဲ့ · ပါ တယ် မယ် · လား လဲ တာ mapped to Korean particles and endings, with examples from the app's dialogues), 150 original conversation episodes (1,565 lines; recorded audio in production — the current build uses on-device speech synthesis) written for this language, and a vocabulary list measured from a Burmese conversation corpus (47 words = 55%, 122 words = 70% and 1,500 words = 89.0% of dialogue). Content, curriculum and UI flows differ between apps; we keep them separate because learners search for and buy one language at a time.
```

## [A] 전부 무료판
```
[Sign-in] Optional. Every learning feature works without an account; sign-in is only for sharing a pass across devices and Talkverse apps.
- Where: Profile tab → Account → Sign in (Sign in with Apple, Google, Naver, Kakao, or email sign-in for review).
- Demo account (email sign-in): review@talkverse.uk / password: <paste from Doppler>
- Account deletion: Profile tab → Account → Delete account (confirmation) → personal data is deleted on the server and all sessions are revoked.
[In-app purchases] Nothing is locked in this version. The pass sheet (Profile → Pass) is available for those who want to support the app; see the product list below.
[Terms/Privacy] Profile tab → Terms of Use / Privacy Policy, and links on the pass sheet and the sign-in screen.
[Network] Scene and word pictures are downloaded and cached; offline the app keeps working with what is cached. Sound uses the device's Burmese text-to-speech voice.
[Microphone / speech recognition] Used only in "Sentence speaking" (Learn tab) to check a spoken sentence; nothing is recorded or uploaded by us.
```
- [A] 로 내면서 IAP 를 등록하지 않으면 [In-app purchases] 줄을 "This version has no in-app purchases; everything is free." 로 바꾸고, 시트로 가는 프로필 행을 빌드에서 숨겨야 한다(상품이 없으면 시트 버튼이 「스토어에 연결하는 중…」으로 남아 2.1 반려 사유가 된다).

## [B] 결제창 출시판
```
[Sign-in] Optional; only needed to use a pass on other devices / other Talkverse apps. Demo account review@talkverse.uk (owns a pass). Account deletion: Profile → Account → Delete account.
[IAP] Pass sheet: Profile tab → Pass (and wherever locked content is tapped — to be filled in when the lock is decided).
Auto-renewable subscriptions: lang_my_1m (1 month), lang_my_3m (3 months), lang_my_1y (1 year), all_1y (all Talkverse language apps, 1 year).
Non-consumables: lang_my_life (lifetime, for as long as the service runs), all_life (all languages, lifetime).
The sheet shows price, period, auto-renewal and how to cancel (in the store, at least 24 h before renewal) next to the Buy button; nothing is preselected; it has Restore purchases, Terms of Use and Privacy Policy links. Works with Sandbox; sign-in is not required to buy or restore.
```

## 한국어 요약 (메모에 같이 적어도 됨)
언어별로 따로 만든 앱(4.3 — 글자 33·모음 부호 13·받침 10·성조 8·반모음 14, 글자 조립 시트, 문법 표지 10, 회화 150편·1,565턴, 절벽 단어 1,500) · 로그인 선택(프로필 → 계정) · 데모 계정 review@talkverse.uk · 계정 삭제 = 프로필 → 계정 → 계정 삭제 · 인앱 구입 6개(lang_my_1m·3m·1y·life, all_1y·all_life)와 시트 표기 · 그림은 내려받아 저장, 소리는 기기 음성.

## IAP 상품 심사 스크린샷
- 이용권 시트(상품 고르기 전 1장·고른 뒤 1장) — 상품 등록 화면 "심사 정보 → 스크린샷".

## 제출 전 확인
- `ios/Runner/PrivacyInfo.xcprivacy` 없음 — 수집 데이터(이메일·이름·사용자 ID·구매 내역, 추적 없음)와 UserDefaults 사유를 담은 매니페스트 추가.
- 개인정보처리방침 https://talkverse.uk/talkverse/my/privacy/ 에 마이크·음성 인식(문장 말하기) 항목이 있는지 uk 세션과 확인.
- 서버 `/me/purchases` 가 새 상품 ID 를 검증하는지(2026-11-09 `providers.purchases` = false).
