// 2026-11-09 새 가격표 이용권 시트 — 6개 상품, 미리 선택 없음, 갱신·해지 안내, 약관 링크.
// 아이패드(1024×1366)·폰(390×844)에서 넘치지 않는지.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'package:burmese_universe/core/theme.dart';
import 'package:burmese_universe/data/entitlement.dart';
import 'package:burmese_universe/data/purchase.dart';
import 'package:burmese_universe/screens/paywall_screen.dart';

void main() {
  const sizes = [Size(1024, 1366), Size(390, 844)];

  setUp(() {
    Purchase.plans = Entitlement.plans;
    Purchase.products.value = const {};
    Purchase.owned.value = const {};
  });

  test('상품 ID·가격 = PRICING.md (앱 가격), 옛 ID 없음', () {
    final ids = Entitlement.plans.map((p) => p.id).toList();
    expect(ids, ['lang_my_1m', 'lang_my_3m', 'lang_my_1y', 'lang_my_life', 'all_1y', 'all_life']);
    expect(Entitlement.plans.map((p) => p.krw).toList(), [3900, 9000, 19900, 65000, 79000, 329000]);
    expect(Entitlement.plans.map((p) => p.regular).toList(), [5500, 12900, 28500, 92900, 112900, null]);
    expect(ids.any((id) => id.contains('lifetime') || id == 'lang_my'), isFalse);
  });

  test('이용권: 언어 상품·종합 상품 모두 premium, 만료된 구독은 아님', () {
    final now = DateTime.now().millisecondsSinceEpoch;
    expect(Purchase.owns('my'), isFalse);
    Purchase.owned.value = {'all_1y': now + 100000};
    expect(Purchase.owns('my'), isTrue);
    Purchase.owned.value = {'lang_my_1m': now - 1000};
    expect(Purchase.owns('my'), isFalse);
    Purchase.owned.value = {'lang_my_life': 0};
    expect(Purchase.owns('my'), isTrue);
    Purchase.owned.value = {'lang_ja_life': 0};
    expect(Purchase.owns('my'), isFalse);
  });

  for (final size in sizes) {
    testWidgets('이용권 시트 ${size.width.toInt()}×${size.height.toInt()}', (t) async {
      // 스토어 가격을 받은 상품만 보인다(외부 리뷰 12-13) — 시험용 스토어 가격 「P<id>」
      Purchase.products.value = {
        for (final p in Entitlement.plans) p.id: ProductDetails(id: p.id, title: p.id, description: '', price: 'P${p.id}', rawPrice: 1, currencyCode: 'KRW'),
      };
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: Builder(builder: (c) => Center(child: TextButton(onPressed: () => PaywallScreen.show(c), child: const Text('open'))))),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();

      // 6개 상품, 아무것도 고르지 않은 상태
      for (final p in Entitlement.plans) {
        expect(find.byKey(ValueKey('plan_${p.id}')), findsOneWidget);
      }
      expect(find.byIcon(Icons.radio_button_checked), findsNothing);
      expect(find.byIcon(Icons.radio_button_off), findsNWidgets(6));
      expect(find.text('이용권을 골라 주세요'), findsOneWidget);
      final buy = find.ancestor(of: find.text('이용권을 골라 주세요'), matching: find.byType(FilledButton));
      expect(t.widget<FilledButton>(buy).onPressed, isNull);

      // 가격은 스토어 값만(PAYWALL_SPEC §3) — 코드의 원화·할인 표시 없음
      expect(find.textContaining('₩'), findsNothing);
      for (final p in Entitlement.plans) {
        expect(find.text('P${p.id}'), findsOneWidget);
      }
      expect(find.byTooltip('닫기'), findsOneWidget); // 오른쪽 위 닫기(외부 리뷰 12-13)
      // 혜택 = 유료 목록
      expect(find.text('토크버스 커리큘럼 2단계 이상'), findsOneWidget);
      // 갱신·해지 안내
      expect(find.text('매달 자동 갱신 · 언제든 해지'), findsOneWidget);
      expect(find.text('한 번 결제 · 자동 갱신 없음'), findsNWidgets(2));
      expect(find.textContaining('자동 갱신되며 언제든 해지할 수 있습니다'), findsOneWidget);
      expect(find.textContaining('구독 해지:'), findsOneWidget);
      expect(find.text('평생 이용권(서비스 운영 기간 동안)'), findsOneWidget);
      // 복원·약관
      await t.scrollUntilVisible(find.text('개인정보처리방침'), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text('이전 구매 복원'), findsOneWidget);
      expect(find.text('이용약관'), findsOneWidget);
      expect(find.text('개인정보처리방침'), findsOneWidget);
      // 사이트 가격은 안내하지 않는다
      for (final site in ['₩2,900', '₩4,100', '₩14,900', '₩39,000', '₩249,000']) {
        expect(find.text(site), findsNothing);
      }
      expect(t.takeException(), isNull);

      // 고르면 그 상품의 가격·갱신 안내가 버튼 위에
      await t.scrollUntilVisible(find.byKey(const ValueKey('plan_lang_my_3m')), -200, scrollable: find.byType(Scrollable).last);
      await t.tap(find.byKey(const ValueKey('plan_lang_my_3m')));
      await t.pump();
      expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
      expect(find.textContaining('3개월 · Plang_my_3m · 기간이 끝나면 같은 가격으로 자동 갱신됩니다'), findsOneWidget);
      expect(find.text('구매 · Plang_my_3m'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('스토어 가격이 없으면 상품·묶음 제목·구매 단추를 그리지 않는다', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: Builder(builder: (c) => Center(child: TextButton(onPressed: () => PaywallScreen.show(c), child: const Text('open'))))),
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    for (final p in Entitlement.plans) {
      expect(find.byKey(ValueKey('plan_${p.id}')), findsNothing);
    }
    expect(find.text('종합 패키지 — Talkverse 모든 언어 앱'), findsNothing);
    expect(find.text('이용권을 골라 주세요'), findsNothing);
    expect(find.text('이전 구매 복원'), findsOneWidget);
    expect(find.byTooltip('닫기'), findsOneWidget);
  });
}
