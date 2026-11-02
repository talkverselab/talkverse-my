import 'package:flutter/material.dart';

import 'account.dart';
import 'purchase.dart';
import '../screens/paywall_screen.dart';

/// 무료/유료 구분 — 한자 앱(hanja-app lib/data/entitlement.dart) 방식, 2026-11-02.
/// `premium` = Talkverse 계정 이용권(lang 'my', auth.talkverse.uk) OR 이 기기에서 산·복원한 평생 이용권(스토어).
/// 지금은 잠근 콘텐츠가 없다(초급 R1 전부 무료) — 무엇을 잠글지는 사용자 결정(HANDOFF.md).
class Entitlement {
  Entitlement._();
  static const lang = 'my';
  static const iosProduct = 'com.talkverse.my.lifetime';
  static const androidProduct = 'lang_my';
  /// 스토어 가격을 못 받았을 때 보이는 참고가(원). 실제 가격은 스토어 콘솔.
  static const lifetimePriceKrw = 14900;

  static bool get premium => Account.has(lang) || Purchase.owns(lang);

  /// 잠금 안내 + 평생 이용권 구매·복원.
  static Future<void> showPaywall(BuildContext context) => PaywallScreen.show(context);
}
