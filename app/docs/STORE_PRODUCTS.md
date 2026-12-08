# 스토어 상품 등록 목록 — 미얀마어유니버스 (2026-11-09, 평생 가격 12-08 PRICING.md 에 맞춤)

가격·ID 규칙 = Talkverse 공통(`~/talkverse/PRICING.md`, 사용자 확정 2026-11-09). **등록은 사용자가** App Store Connect·Google Play Console 에서 한다. iOS·Android 같은 ID. 앱은 아래 ID 로 상품을 찾고(`lib/data/entitlement.dart` `Entitlement.plans` → `Purchase.configure`), 못 찾으면 버튼이 「스토어에 연결하는 중…」으로 남는다. 앱 안에서는 사이트 가격을 안내·유도하지 않는다.

| 상품 ID | 이름(한국어 표시) | 종류 | 기간 | 앱 할인가 | 앱 정가 |
|---|---|---|---|---|---|
| `lang_my_1m` | 미얀마어 1개월 | 자동 갱신 구독 | 1개월 | 3,900 | 5,500 |
| `lang_my_3m` | 미얀마어 3개월 | 자동 갱신 구독 | 3개월 | 9,000 | 12,900 |
| `lang_my_1y` | 미얀마어 1년 | 자동 갱신 구독 | 1년 | 19,900 | 28,500 |
| `lang_my_life` | 미얀마어 평생 이용권(서비스 운영 기간 동안) | 비소모성 | — | 65,000 | 92,900 |
| `all_1y` | 종합 패키지 1년 — 모든 언어 | 자동 갱신 구독 | 1년 | 79,000 | 112,900 |
| `all_life` | 종합 패키지 평생 — 모든 언어(서비스 운영 기간 동안) | 비소모성 | — | 329,000 | (할인 없음) |

- 시트는 할인가(스토어 가격)와 줄 그은 정가를 함께 보인다. 정가 기간에 스토어 가격을 정가로 바꾸면 줄 그은 정가는 자동으로 사라진다. `all_life` 는 가격 하나만.
- App Store: 구독 3개는 구독 그룹 하나(「미얀마어유니버스」). `all_1y` 는 모든 언어앱 공용 ID — 그룹 운영은 uk·서버와 맞춘다. 앱 정보에 이용약관(EULA) `https://talkverse.uk/terms/`, 개인정보처리방침 `https://talkverse.uk/talkverse/my/privacy/`.
- Google Play: 정기 결제 상품마다 기본 요금제 1개(자동 갱신), 인앱 상품(일회성) 2개.
- 옛 ID `com.talkverse.my.lifetime`(iOS)·`lang_my`(Android)는 등록하지 않는다(만들었다면 판매 중지). 앱은 복원 때 오면 `lang_my_life` 로 친다.
- **출시 때는 잠금 없이 전부 무료**(PRICING.md) — 지금 잠긴 콘텐츠 없음. 시트는 프로필 → 이용권에서만 열린다.
- 서버 `/me/purchases` 가 새 ID 를 알아야 한다(2026-11-09 `auth.talkverse.uk/providers` 의 `purchases` = ios·android 모두 false). 계정 이용권은 `Account.has('my')` 또는 `Account.has('all')`.
