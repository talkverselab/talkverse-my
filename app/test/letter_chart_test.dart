// 2026-11-08 「글자와 발음」 기초 메뉴 — 격자·시트가 아이패드(1024×1366)·폰(390×844)에서 넘치지 않는지, 로마자 기본 감춤.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';

import 'package:burmese_universe/core/theme.dart';
import 'package:burmese_universe/screens/letter_chart_screen.dart';
import 'package:burmese_universe/services/my_letters.dart';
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

  for (final size in sizes) {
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
