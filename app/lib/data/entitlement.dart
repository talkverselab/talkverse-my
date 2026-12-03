import 'package:flutter/material.dart';


import '../services/curriculum_service.dart';
import '../services/dialogue_service.dart';
import 'account.dart';
import 'purchase.dart';
import '../screens/paywall_screen.dart';

/// 무료/유료 구분 — 한자 앱(hanja-app lib/data/entitlement.dart) 방식, 2026-11-02 · 새 가격표 2026-11-09(`talkverse/PRICING.md`).
/// `premium` = Talkverse 계정 이용권(lang 'my' 또는 종합 'all', auth.talkverse.uk)
///   OR 이 기기에서 산·복원한 이용권(lang_my_1m·_3m·_1y·_life, all_1y·all_life — 구독은 기한 안).
/// 잠금(사용자 11-23 「1 2 모두 진행」, 범위 = `~/talkverse/PAYWALL_SPEC.md` §2 uk 정함): 무료 = 커리큘럼 1단계·회화 R0·R1·문법 1~2스텝·언어감각 S1~S5(서버 freeSenseLevels = 5, 사용자 11-29 「무료는 s5까지 일단 통일」)·글자·단어,
/// 유료 = 그 밖. 단계·한도 값은 커리큘럼 JSON(서버) 이 준다. 잠긴 곳은 숨기지 않고 자물쇠 → [showPaywall].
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

  /// 시험용 — 이용권 있음으로 친다.
  @visibleForTesting
  static bool? testPremium;
  static bool get _paid => testPremium ?? premium;

  /// 회화 편 — 편 파일에 `free` 가 붙은 편만 무료(L1 절반 · L2·L3 여행 다섯 편씩, 사용자 12-03 · 베트남어 기준).
  static bool dialogueOpen(Dialogue d) => _paid || d.free;

  /// 편 id 로 — 번들·서버 원고에 없는 id(내가 만든 대화)는 열린 것으로.
  static bool idOpen(String id) {
    final d = DialogueService.instance.byId(id);
    return d == null || dialogueOpen(d);
  }
  /// 커리큘럼 단계(서버 free, 없으면 1단계만).
  static bool stageOpen(String lv) => _paid || CurriculumService.instance.stageFree(lv);
  /// 문법 스텝 n(1부터) — freeSteps 까지 무료.
  static bool grammarStepOpen(int n) => _paid || n <= CurriculumService.instance.freeSteps;
  /// 언어감각 급 순서 i(1부터) — freeSenseLevels 까지 무료.
  static bool senseLevelOpen(int i) => _paid || i <= CurriculumService.instance.freeSenseLevels;

  /// 잠긴 곳을 눌렀을 때: 열려 있으면 true, 아니면 결제 화면을 띄우고 false.
  static Future<bool> gate(BuildContext context, bool open) async {
    if (open) return true;
    await showPaywall(context);
    return false;
  }

  /// 이용권 고르기 + 구매·복원 시트.
  static Future<void> showPaywall(BuildContext context) => PaywallScreen.show(context);
}
