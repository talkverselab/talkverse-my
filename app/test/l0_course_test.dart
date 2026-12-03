import 'dart:convert';
import 'dart:io';

import 'package:burmese_universe/screens/l0_course_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // 기기 음성 채널 — 시험에서는 아무것도 하지 않게
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => c.method == 'getVoices' || c.method == 'getLanguages' ? <dynamic>[] : 1);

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

  test('묶음 — 12문장 이하, 문장을 빠짐없이 한 번씩, 새 단어는 묶음끼리 겹치지 않고, 문법 예문은 그 묶음 문장', () {
    final d = L0Data.parse(json.decode(File('assets/data/l0_sentences.json').readAsStringSync()) as Map<String, dynamic>);
    expect(d.units.length, greaterThan(15));
    expect([for (final u in d.units) ...u.items.map((x) => x.id)], [for (final x in d.items) x.id]);
    final seen = <String>{};
    for (final u in d.units) {
      expect(u.items.length, inInclusiveRange(1, 12), reason: u.title);
      expect(u.grammar.length, lessThanOrEqualTo(3));
      for (final w in u.words) {
        expect(seen.add(w.my), isTrue, reason: '${u.title} ${w.my}');
        expect(w.ko.isNotEmpty, isTrue);
      }
      for (final g in u.grammar) {
        expect(g.ex, isNotEmpty);
        expect(g.ex.every(u.items.contains), isTrue);
      }
    }
    expect(L0Data.before(d, d.units[2]).length, d.units[0].items.length + d.units[1].items.length);
  });

  test('묶음 표가 없는 옛 원고도 열린다(perDay 씩) · 옛 「일차」 기록은 그 문장이 다 든 묶음을 마친 것으로', () async {
    final j = json.decode(File('assets/data/l0_sentences.json').readAsStringSync()) as Map<String, dynamic>;
    final old = L0Data.parse({'perDay': 20, 'sentences': j['sentences']});
    expect(old.units.length, (old.items.length / 20).ceil());
    expect(old.units.first.words, isEmpty);
    SharedPreferences.setMockInitialValues({'my_l0_days_v1': ['1'], 'l0_days_v1': ['1']});
    final d = L0Data.parse(j);
    final done = await L0Progress.units(d);
    expect(done, {for (final u in d.units) if (u.items.every((x) => x.n <= 20)) u.n});
    expect(done, isNotEmpty);
  });

  testWidgets('목록 → 1묶음: 새 단어 → 문법 한 장 → 문장 → 다 봤어요 → 기록, 2묶음은 복습부터', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(420, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final d = (await t.runAsync(() => L0Data.load()))!;
    await t.pumpWidget(const MaterialApp(home: L0CourseScreen()));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('l0-day-1')), findsOneWidget);
    expect(find.byKey(ValueKey('l0-day-${d.units.length}')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('l0-day-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('l0-words')), findsOneWidget); // 새 단어부터
    await t.tap(find.byKey(const ValueKey('l0-word-skip')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('l0-grammar-note')), findsOneWidget); // 「외우지 마세요」
    await t.tap(find.byKey(const ValueKey('l0-grammar-next')));
    await t.pumpAndSettle();
    expect(find.byType(L0Card), findsNWidgets(d.units.first.items.length));
    expect(find.byKey(const ValueKey('l0-to-cards')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('l0-done')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    expect(await t.runAsync(() => L0Progress.units(d)), {1});
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const ValueKey('l0-day-2')));
    await t.pumpAndSettle();
    expect(find.byType(L0ReviewScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('l0-open')), findsOneWidget);
  });
}
