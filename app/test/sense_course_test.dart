import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/data/entitlement.dart';
import 'package:burmese_universe/screens/sense_course_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 과정 데이터가 커서 에셋 읽기가 실제 비동기로 돈다 — pumpAndSettle 대신 실제 시간으로 기다린다.
Future<void> settle(WidgetTester t, Finder until) async {
  for (var i = 0; i < 100 && until.evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump();
  }
  await t.pump(const Duration(milliseconds: 300));
}

String plain(String s) => s.replaceAllMapped(RegExp(r'\{([^|}]+)\|\d+\}'), (m) => m.group(1)!);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('외울 문장·참고 예문은 회화 편의 턴과 글자 하나까지 같다(src)', () {
    final d = json.decode(File('assets/data/grammar/sense_course.json').readAsStringSync()) as Map<String, dynamic>;
    final turns = <String, Map<String, dynamic>>{};
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
      final ep = json.decode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final t in (ep['turns'] as List).cast<Map<String, dynamic>>()) {
        turns['${ep['id']}#${t['num']}'] = t;
      }
    }
    var n = 0;
    for (final lv in (d['levels'] as List).cast<Map<String, dynamic>>()) {
      for (final ls in (lv['lessons'] as List).cast<Map<String, dynamic>>()) {
        final items = [
          ...((ls['sentences'] as List?) ?? const []).cast<Map<String, dynamic>>(),
          for (final p in ((ls['points'] as List?) ?? const []).cast<Map<String, dynamic>>()) ...(p['sentences'] as List).cast<Map<String, dynamic>>(),
        ];
        for (final s in items) {
          final src = s['src'] as Map<String, dynamic>;
          final t = turns['${src['ep']}#${src['num']}'];
          expect(t, isNotNull, reason: '$src');
          expect(plain(s['my'] as String), t!['my'], reason: '$src');
          expect(s['ko'], t['ko'], reason: '$src');
          n++;
        }
      }
    }
    expect(n, greaterThan(100));
  });

  for (final w in const [320.0, 900.0]) {
    testWidgets('언어감각 목록 폭 $w — 10급, 암기 회차 + 참고, L3 은 외국어 단어 버튼', (t) async {
      t.view.physicalSize = Size(w, 6000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(home: SenseCourseScreen()));
      await settle(t, find.text('1단계  조사 익히기'));
      expect(find.text('1단계  조사 익히기'), findsOneWidget); // 화면 이름은 「N단계」(uk 리뷰 12-08: S1 같은 개발용 이름 금지), 내부 id 는 L
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('sense-L1-talk')), findsOneWidget);
      expect(find.byKey(const ValueKey('sense-L1-ref')), findsOneWidget);
      expect(find.byKey(const ValueKey('sense-L10-talk')), findsOneWidget);
      expect(find.byKey(const ValueKey('sense-L3-ref')), findsOneWidget);
      expect(find.text('외국어 단어 익히기 메뉴 열기'), findsOneWidget);
      expect(find.text('0/10회 마침'), findsOneWidget);
      expect(find.text('참고'), findsNWidgets(9));
    });
  }

  testWidgets('암기 회차 — 색 뜻·장면 제목, 표시 글자가 안 남음, 마침 → 참고를 건너뛰고 L2 대화', (t) async {
    Entitlement.testPremium = true; // L2(언어감각 2급)는 이용권 — 이 시험은 이어 가기를 본다
    addTearDown(() => Entitlement.testPremium = null);
    t.view.physicalSize = const Size(320, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: SenseLessonScreen(index: 0)));
    await settle(t, find.byKey(const ValueKey('sense-finish')));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('legend-1')), findsOneWidget);
    expect(find.textContaining('몽힝가가 정치보다 격하다'), findsOneWidget);
    expect(find.textContaining('{', findRichText: true), findsNothing);
    expect(plainMarked('ဆိုင် {မှာ|3}'), 'ဆိုင် မှာ');
    await t.tap(find.byKey(const ValueKey('sense-finish')));
    await settle(t, find.textContaining('서술어 끝'));
    expect(await SenseCourse.done(), contains('L1-talk'));
    expect(find.textContaining('서술어 끝'), findsWidgets);
  });

  testWidgets('참고 — 닫기는 기록 안 함', (t) async {
    t.view.physicalSize = const Size(320, 8000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: SenseLessonScreen(index: 1)));
    await settle(t, find.text('닫기'));
    expect(t.takeException(), isNull);
    expect(find.textContaining('ကို  ~을/를'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('sense-finish')));
    await t.pump(const Duration(milliseconds: 300));
    expect(await SenseCourse.done(), isNot(contains('L1-ref')));
  });
}
