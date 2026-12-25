import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:burmese_universe/data/purchase.dart';

/// 안드로이드에서 구독을 바꿀 때 옛 구독을 넘기는가(이중 구독 방지, 2026-12-25).
GooglePlayPurchaseDetails _p(String id, {int time = 0, PurchaseStateWrapper state = PurchaseStateWrapper.purchased}) =>
    GooglePlayPurchaseDetails.fromPurchase(PurchaseWrapper(
        orderId: 'o_$id', packageName: 'p', purchaseTime: time, purchaseToken: 't_$id', signature: 's', products: [id],
        isAutoRenewing: true, originalJson: '{}', isAcknowledged: true, purchaseState: state)).first;

String? _r(String id, List<GooglePlayPurchaseDetails> live) => Purchase.subToReplace(id, live)?.productID;

void main() {
  setUp(() => Purchase.lang = 'my');

  test('월 → 연: 처음 산 지 오래된(자동 갱신된) 구독도 넘긴다', () {
    expect(_r('lang_my_1y', [_p('lang_my_1m', time: DateTime(2025, 1, 1).millisecondsSinceEpoch)]), 'lang_my_1m');
  });

  test('종합으로 올릴 때는 이 언어 구독을 넘긴다', () {
    expect(_r('all_1y', [_p('lang_my_1m')]), 'lang_my_1m');
  });

  test('넘기지 않는 것 — 같은 상품·다른 언어·종합을 가진 채 언어 구독·평생·결제 대기', () {
    expect(_r('lang_my_1y', const []), isNull);
    expect(_r('lang_my_1y', [_p('lang_my_1y')]), isNull);
    expect(_r('lang_my_1y', [_p('lang_id_1m'), _p('all_1y'), _p('lang_my_life')]), isNull);
    expect(_r('all_1y', [_p('lang_id_1m')]), isNull);
    expect(_r('lang_my_1y', [_p('lang_my_1m', state: PurchaseStateWrapper.pending)]), isNull);
    expect(_r('lang_my_life', [_p('lang_my_1m')]), isNull);
  });

  test('둘이면 가장 최근 것', () {
    expect(_r('lang_my_1y', [_p('lang_my_1m', time: 1), _p('lang_my_3m', time: 2)]), 'lang_my_3m');
  });
}
