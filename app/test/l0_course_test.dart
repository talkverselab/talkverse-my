import 'dart:convert';
import 'dart:io';

import 'package:burmese_universe/screens/l0_course_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('자료 — 200문장 안팎, 번호 연속, 칸이 다 차 있고 독음은 한글', () {
    final j = json.decode(File('assets/data/l0_sentences.json').readAsStringSync()) as Map<String, dynamic>;
    final s = (j['sentences'] as List).cast<Map<String, dynamic>>();
    expect(s.length, inInclusiveRange(150, 260));
    expect([for (final x in s) x['n']], [for (var i = 1; i <= s.length; i++) i]);
    expect({for (final x in s) x['my']}.length, s.length);
    for (final x in s) {
      expect((x['my'] as String).endsWith('။'), isTrue, reason: '${x['id']}');
      expect(RegExp(r'[가-힣]').hasMatch(x['rd'] as String) && !RegExp(r'[က-႟A-Za-z]').hasMatch(x['rd'] as String), isTrue, reason: '${x['id']} ${x['rd']}');
      expect((x['ko'] as String).isNotEmpty, isTrue);
    }
  });

  testWidgets('목록 → 1일차 → 다 봤어요 → 기록, 2일차는 복습부터', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(420, 5000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() => L0Data.load());
    await t.pumpWidget(const MaterialApp(home: L0CourseScreen()));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('l0-day-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('l0-day-11')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('l0-day-1')));
    await t.pumpAndSettle();
    expect(find.byType(L0Card), findsNWidgets(20));
    await t.tap(find.byKey(const ValueKey('l0-done')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    expect(await t.runAsync(L0Progress.days), {'1'});
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const ValueKey('l0-day-2')));
    await t.pumpAndSettle();
    expect(find.byType(L0ReviewScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('l0-open')), findsOneWidget);
  });
}
