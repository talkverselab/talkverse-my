import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/data/purchase.dart';
import 'package:burmese_universe/core/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 저장된 이용권 셋(옛 키·언어 키·종합 공통 키)을 합칠 때 더 긴 기한·평생이 남는다(크메르어·필리핀어앱에서 옮김, 12-27).
/// 전에는 나중에 읽은 값이 덮어, 짧은 기한이 남을 수 있었다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('더 긴 기한과 평생이 남는다', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    await p.setString('all_entitlement_v1', jsonEncode({'all_1y': 100, 'all_life': 5}));
    final own = jsonEncode({'all_1y': 900, 'all_life': 0, 'lang_my_1y': 700});
    await (await Prefs.getInstance()).setString('entitlement_v1', own);
    Purchase.configure('my', const []).ignore();
    for (var i = 0; i < 50 && Purchase.owned.value.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(Purchase.owned.value, {'all_1y': 900, 'all_life': 0, 'lang_my_1y': 700});
  });
}
