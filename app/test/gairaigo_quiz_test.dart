import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/screens/gairaigo_quiz_screen.dart';
import 'package:burmese_universe/screens/gairaigo_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('틀린 표기 보기 — 실제 단어와 겹치지 않고 셋 이상', () {
    final m = gairaigoMisspellings('ဖုန်း', {'ဖုန်း', 'ဖုန်'});
    expect(m, isNot(contains('ဖုန်း')));
    expect(m, isNot(contains('ဖုန်')));
    expect(m, contains('ပုန်း'));
    expect(m.length, greaterThanOrEqualTo(3));
    expect(gairaigoMisspellings('ကော်ဖီ', {'ကော်ဖီ'}).length, greaterThanOrEqualTo(3));
  });

  test('뜻이 겹치는 낱말은 보기에 같이 나오지 않는다', () {
    expect(sharesMeaning('차 · 버스', '버스'), isTrue);
    expect(sharesMeaning('안녕 (헤어질 때)', '여보세요 · 안녕'), isTrue);
    expect(sharesMeaning('소파 (긴 의자)', '킬로 (무게)'), isFalse);
  });

  testWidgets('퀴즈 복습 — 보기 4개, 10문제 뒤 결과, 폭 320 넘침 없음', (t) async {
    t.view.physicalSize = const Size(320, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final words = [
      for (final w in const [
        ('ဖုန်း', 'phone', '휴대폰'), ('ကော်ဖီ', 'coffee', '커피'), ('ဟိုတယ်', 'hotel', '호텔'), ('တက္ကစီ', 'taxi', '택시'),
        ('ဗီဒီယို', 'video', '영상'), ('ဒေတာ', 'data', '데이터'), ('ကွန်ပျူတာ', 'computer', '컴퓨터'), ('ကင်မရာ', 'camera', '카메라'),
        ('ဂိမ်း', 'game', '게임'), ('ပါတီ', 'party', '파티'), ('ဒေါ်လာ', 'dollar', '달러'), ('ကီလို', 'kilo', '킬로'),
      ])
        GQWord(w.$1, w.$2, w.$3),
    ];
    await t.pumpWidget(MaterialApp(home: GairaigoQuizScreen(words: words, seed: 7)));
    await t.pumpAndSettle();
    for (var i = 0; i < kGairaigoQuizSize; i++) {
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('gq-opt-3')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('gq-opt-0')));
      await t.pump();
      await t.ensureVisible(find.byKey(const ValueKey('gq-next')));
      await t.tap(find.byKey(const ValueKey('gq-next')));
      await t.pump();
    }
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('gq-again')), findsOneWidget);
  });

  for (final w in const [320.0, 900.0]) {
    testWidgets('외국어 단어 화면 폭 $w — 규칙 먼저, 단계 바꾸기, 줄기 타일', (t) async {
      t.view.physicalSize = Size(w, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(home: GairaigoScreen(rulesFirst: true)));
      for (var i = 0; i < 100 && find.textContaining('받침 기호').evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump();
      }
      expect(t.takeException(), isNull);
      expect(find.textContaining('받침 기호'), findsWidgets);
      await t.tap(find.byKey(const ValueKey('gairaigo-stage-3')));
      await t.pump();
      await t.tap(find.textContaining('끝 자음 닫기'));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('ဖုန်း')), findsOneWidget);
    });
  }
}
