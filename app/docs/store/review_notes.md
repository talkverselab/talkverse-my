# 심사 메모(App Review Notes) — 미얀마어유니버스 (2026-12-13, 빌드 37 기준으로 다시 씀)

> 제출 때 실제 빌드와 숫자·경로를 한 번 더 맞춘다. 데모 계정 비밀번호는 Doppler `keys/prd` `TALKVERSE_REVIEW_ACCOUNT` 에서 복사해 메모 칸에만 넣는다(이 파일에 쓰지 않는다).
> 옛 「[A] 전부 무료판」은 없어졌다 — 지금 앱은 무료 범위와 이용권 잠금이 있다.

## 4.3 문단 (필수)
```
[Language-specific app — Guideline 4.3]
This app is one of a family of language-specific apps by Universal Talking Lab (Talkverse). Each app is built for one target language for Korean speakers and is NOT a re-skin: the Burmese app has its own script & pronunciation module (33 consonants, 13 vowel signs, 10 finals, 8 tones and 14 medials, each with IPA, a mouth cross-section of the place of articulation and a tone contour; plus a syllable builder that splits every syllable of a dialogue line into colored consonant / medial / vowel / final / tone pieces), its own grammar tools (the 10 most frequent Burmese markers mapped to Korean particles and endings, with examples from the app's dialogues), 200 original conversation episodes (2,085 lines, each with recorded synthetic speech) written for this language, and a vocabulary list measured from Burmese conversation. Content, curriculum and UI flows differ between apps; we keep them separate because learners search for and buy one language at a time.
```

## 메모 본문
```
[Sign-in] Optional. Learning works without an account; sign-in shares a pass across devices and Talkverse apps, and is required only for "Custom dialogue" (the server checks the pass on the account).
- Where: Profile tab → Account → Sign in (Apple, Google, Naver, Kakao). The last button, "Sign in with the review demo account", opens email sign-in for review.
- Demo account: review@talkverse.uk / password: <paste from Doppler>
- Account deletion: Profile tab → Account → Delete account (confirmation; it says subscriptions must be cancelled in the store) → personal data is deleted on the server and all sessions are revoked.
[Free vs paid] Free: curriculum stage 1, half of the stage-1 dialogues and five dialogues each at stages 2 and 3, letters & sounds, words, grammar, Language Sense S1–S5. Tapping any locked item opens the pass sheet.
[IAP] Auto-renewable subscriptions: lang_my_1m, lang_my_3m, lang_my_1y, all_1y (all Talkverse language apps). Non-consumables: lang_my_life, all_life.
The sheet shows price, period, auto-renewal and how to cancel next to the Buy button; nothing is preselected; it has a close button, Restore purchases, Terms of Use and Privacy Policy links. Buying and restoring do not need sign-in.
[Terms/Privacy] Profile tab → Terms of Use / Privacy Policy, and links on the pass sheet and the sign-in screen.
[Network] On first launch the app asks before downloading scene and word pictures ("Download now" / "Later"). Dialogue sound streams from our server and is cached.
[Microphone / speech recognition] Used only in "Sentence speaking" to check a spoken sentence on the device; nothing is recorded or uploaded by us. If the device has no Burmese speech recognition, the screen says so.
```

## 한국어 요약
언어별로 따로 만든 앱(4.3) · 로그인 선택(맞춤 회화만 필요) · 데모 계정 review@talkverse.uk · 계정 삭제 = 프로필 → 계정 → 계정 삭제 · 무료 범위와 잠금 · 인앱 구입 6개와 결제창 표기 · 그림은 묻고 받기 · 소리는 서버 녹음.

## IAP 상품 심사 스크린샷
- 이용권 시트(상품 고르기 전 1장·고른 뒤 1장) — 상품 등록 화면 "심사 정보 → 스크린샷".

## 제출 전 확인(남은 것 — `release_readiness.md`)
- `ios/Runner/PrivacyInfo.xcprivacy` 없음.
- 맞춤 회화가 보내는 값(기기 식별값·상황·이름)이 개인정보처리방침에 있는지 uk 와 확인.
- 스토어 상품 6개 등록, 서버 `/me/purchases` 검증.
