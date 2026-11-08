// 2026-11-08 「글자와 발음」 기초 메뉴 — 격자·시트가 아이패드(1024×1366)·폰(390×844)에서 넘치지 않는지, 로마자 기본 감춤.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';

import 'package:burmese_universe/core/theme.dart';
import 'package:burmese_universe/screens/letter_chart_screen.dart';
import 'package:burmese_universe/services/my_letters.dart';
import 'package:burmese_universe/services/my_particles.dart';
import 'package:burmese_universe/widgets/letter_sound_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final ttsCalls = <String>[];

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (call) async {
      if (call.method == 'speak') ttsCalls.add(call.arguments.toString());
      return 1;
    });
  });

  const sizes = [Size(1024, 1366), Size(390, 844)];

  Future<void> pumpAt(WidgetTester t, Size size, Widget child) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: child));
    await t.pump();
  }

  test('자음 33자, 그룹 데이터', () {
    final cons = consonantRows.expand((r) => r.items).map((l) => l.glyph).toList();
    expect(cons.length, 33);
    expect(cons.join(), 'ကခဂဃငစဆဇဈညဋဌဍဎဏတထဒဓနပဖဗဘမယရလဝသဟဠအ');
    for (final l in [...consonantRows, ...vowelRows, ...finalRows, ...toneRows, ...medialRows].expand((r) => r.items)) {
      expect(l.ipa, isNotEmpty);
      expect(l.hangul, isNotEmpty);
      expect(l.similar, isNotEmpty);
      expect(l.diff, isNotEmpty);
    }
  });

  test('문법 표지 10 — JSON 10개, 각 예문 2개 이상(회화 턴에서)', () {
    final raw = File('assets/data/letters/particles_my.json').readAsStringSync();
    final d = ParticleSet.parse(raw);
    expect(d.items.map((p) => p.p).toList(), ['ကို', 'က', 'မှာ', 'နဲ့', 'ပါ', 'တယ်', 'မယ်', 'လား', 'လဲ', 'တာ']);
    expect(d.mnemonicRd, isNotEmpty);
    // 예문은 기존 편 파일의 턴 그대로
    final turns = <String>{};
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
      final j = json.decode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final t in (j['turns'] as List? ?? const [])) {
        turns.add((t as Map<String, dynamic>)['my'] as String);
      }
    }
    for (final p in d.items) {
      expect(p.examples.length, greaterThanOrEqualTo(2), reason: p.p);
      for (final e in p.examples) {
        expect(turns.contains(e.my), isTrue, reason: e.my);
        expect(e.my.split(' ').length, lessThanOrEqualTo(5));
        expect(e.my, contains(p.p));
      }
      for (final w in p.inWords) {
        expect(w.w, isNot(p.p));
      }
    }
  });

  for (final size in sizes) {
    testWidgets('문법 표지 10 — 넘침 없음, 외우는 말·예문 탭 = 소리 (${size.width.toInt()})', (t) async {
      await pumpAt(t, size, const LetterChartScreen());
      await t.tap(find.byKey(const ValueKey('chip-particles')));
      await t.pump();
      for (var i = 0; i < 50 && find.byKey(const ValueKey('particle-list')).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
      expect(find.byKey(const ValueKey('particle-list')), findsOneWidget);
      expect(t.takeException(), isNull);
      ttsCalls.clear();
      await t.tap(find.byKey(const ValueKey('particle-mnemonic')));
      await t.pump();
      expect(ttsCalls.single, contains('ကို'));
      // 끝까지 내리며 넘침 확인
      for (var i = 0; i < 20; i++) {
        await t.drag(find.byKey(const ValueKey('particle-list')), const Offset(0, -500));
        await t.pump();
        expect(t.takeException(), isNull);
      }
      expect(find.text('같은 글자가 낱말 안에도 쓰인다'), findsOneWidget);
    });

    testWidgets('격자 — 넘침 없음, 로마자 기본 감춤 (${size.width.toInt()})', (t) async {
      await pumpAt(t, size, const LetterChartScreen());
      expect(find.text('က'), findsOneWidget);
      expect(find.text('ka'), findsNothing); // 기본 감춤
      await t.tap(find.byKey(const ValueKey('roman-toggle')));
      await t.pump();
      expect(find.text('ka'), findsOneWidget);
      // 그룹 칩을 모두 돌며 넘침 확인
      for (final label in ['모음 부호', '받침', '성조', '반모음', '자음']) {
        await t.tap(find.textContaining(label).first);
        await t.pump();
        expect(t.takeException(), isNull);
      }
      expect(t.takeException(), isNull);
    });

    testWidgets('시트 — 넘침 없음, 1초 뒤 자동 재생, 다시 듣기 (${size.width.toInt()})', (t) async {
      await pumpAt(t, size, const LetterChartScreen());
      ttsCalls.clear();
      await t.tap(find.text('သ'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byType(LetterSoundSheet), findsOneWidget);
      expect(find.text('IPA [θa̰]'), findsOneWidget);
      expect(find.textContaining('따(θ)'), findsWidgets);
      expect(ttsCalls, isEmpty);
      await t.pump(const Duration(milliseconds: 800));
      expect(ttsCalls, ['သ']);
      await t.tap(find.byKey(const ValueKey('letter-replay')));
      await t.pump();
      expect(ttsCalls.length, 2);
      expect(t.takeException(), isNull);
    });

    testWidgets('시트 — 성조·모음 칸 (${size.width.toInt()})', (t) async {
      await pumpAt(t, size, const Scaffold(body: SizedBox()));
      final ctx = t.element(find.byType(SizedBox));
      showLetterSoundSheet(ctx, letter: toneRows.first.items[2], color: AppColors.beni);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('IPA [kʰá]'), findsOneWidget);
      await t.drag(find.byType(ListView).last, const Offset(0, -600));
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
    });
  }
}
