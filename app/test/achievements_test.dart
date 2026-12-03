import 'package:burmese_universe/screens/l0_course_screen.dart';
import 'package:burmese_universe/services/achievements.dart';
import 'package:burmese_universe/widgets/achievement_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('연속 일수 — 오늘 안 했어도 어제까지 이어졌으면 끊기지 않음', () {
    final now = DateTime(2026, 12, 3);
    expect(Achieve.streakOf({}, now), 0);
    expect(Achieve.streakOf({'2026-12-03'}, now), 1);
    expect(Achieve.streakOf({'2026-12-02', '2026-12-01'}, now), 2);
    expect(Achieve.streakOf({'2026-12-03', '2026-12-02', '2026-11-30'}, now), 2);
    expect(Achieve.streakOf({'2026-12-01'}, now), 0);
  });

  testWidgets('달성률 — 갈래 넷 · 배지 20개, L0 한 묶음을 마치면 %와 배지가 오른다', (t) async {
    SharedPreferences.setMockInitialValues({});
    final a = (await t.runAsync(() => Achieve.snapshot()))!;
    expect(a.areas.length, 4);
    expect(a.badges.length, 20);
    expect({for (final b in a.badges) b.id}.length, 20);
    expect(a.percent, 0);
    expect(a.earned, 0);
    await t.runAsync(() async {
      await L0Progress.markUnit(1);
      await Achieve.touch(now: DateTime(2026, 12, 3));
    });
    final b = (await t.runAsync(() => Achieve.snapshot(now: DateTime(2026, 12, 3))))!;
    expect(b.areas.first.done, 1);
    expect(b.badges.firstWhere((x) => x.id == 'l0d1').earned, isTrue);
    expect(b.percent, greaterThan(0));
    expect(b.streak, 1);
    t.view.physicalSize = const Size(420, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: AchievementPanel()))));
    for (var i = 0; i < 8 && find.byKey(const ValueKey('ach-percent')).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await t.pump();
    }
    expect(find.byKey(const ValueKey('ach-percent')), findsOneWidget);
    expect(find.byKey(const ValueKey('ach-badge-all')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
