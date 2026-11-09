import 'package:flutter/material.dart';

import 'account.dart';
import 'purchase.dart';
import '../screens/paywall_screen.dart';

/// 무료/유료 구분 — 한자 앱(hanja-app lib/data/entitlement.dart) 방식, 2026-11-02 · 새 가격표 2026-11-09(`talkverse/PRICING.md`).
/// `premium` = Talkverse 계정 이용권(lang 'my' 또는 종합 'all', auth.talkverse.uk)
///   OR 이 기기에서 산·복원한 이용권(lang_my_1m·_3m·_1y·_life, all_1y·all_life — 구독은 기한 안).
/// **출시 때는 잠금 없이 전부 무료**(사용자 2026-11-09) — 지금 잠근 콘텐츠가 없다. 무엇을 잠글지는 사용자 결정.
class Entitlement {
  Entitlement._();
  static const lang = 'my';

  /// 판매 상품 — 가격·상품 ID = Talkverse 공통(`talkverse/PRICING.md`, 2026-11-09 사용자 확정). iOS·Android 같은 ID.
  /// 가격은 앱 안 가격(할인가, 정가)만. 스토어 등록은 사용자(docs/STORE_PRODUCTS.md).
  static const plans = [
    Plan('lang_my_1m', 1, 3900, regular: 5500),
    Plan('lang_my_3m', 3, 9000, regular: 12900),
    Plan('lang_my_1y', 12, 19900, regular: 28500),
    Plan('lang_my_life', 0, 49000, regular: 69900),
    Plan('all_1y', 12, 79000, regular: 112900, bundle: true),
    Plan('all_life', 0, 329000, bundle: true), // 할인 없음 — 가격 하나만
  ];

  static bool get premium => Account.has(lang) || Account.has('all') || Purchase.owns(lang);

  /// 이용권 고르기 + 구매·복원 시트.
  static Future<void> showPaywall(BuildContext context) => PaywallScreen.show(context);
}
