import 'package:burmese_universe/core/l10n.dart';
import 'package:burmese_universe/screens/ui_lang_select_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 첫 실행: 화면 언어 고르기가 홈 앞에 온다 — 고르면 홈, 두 번째부터는 바로 홈(uk 12-08).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('first run: language picker before home, then home', (t) async {
    await t.runAsync(AppLangPrefs.load);
    expect(AppLangPrefs.chosen, isFalse);
    await t.pumpWidget(const MaterialApp(home: FirstLangGate(next: Text('HOME'))));
    expect(find.text('HOME'), findsNothing);
    expect(find.byKey(const ValueKey('ui-lang-ko')), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('ui-lang-ko')));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await t.pump();
    expect(find.text('HOME'), findsOneWidget);
    expect(AppLangPrefs.chosen, isTrue);
  });

  testWidgets('second run goes straight to home', (t) async {
    SharedPreferences.setMockInitialValues({'my_app_lang': 'ko', 'my_migrated_v1': true});
    await t.runAsync(AppLangPrefs.load);
    expect(AppLangPrefs.chosen, isTrue);
    await t.pumpWidget(const MaterialApp(home: FirstLangGate(next: Text('HOME'))));
    expect(find.text('HOME'), findsOneWidget);
  });

  test('device default falls back to a listed language', () {
    expect(AppLang.values.contains(AppLangPrefs.deviceDefault()), isTrue);
  });
}
