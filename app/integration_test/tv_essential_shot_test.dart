// 토크버스 필수 회화 확인 컷(12-14 TV_ESSENTIAL_ROLLOUT 6번) — 회화 목록 맨 위 줄에 필수 5편·★필수 뱃지.
// 실행: tools/tv_shot.sh <UDID> <출력폴더>  (flutter test -d 로 돌리며 SHOT: 줄마다 simctl 로 찍는다)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/core/l10n.dart';
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/data/db/seed_loader.dart';
import 'package:burmese_universe/main.dart';
import 'package:burmese_universe/screens/dialogue_screen.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/learner_prefs.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  testWidgets('tv essential row', timeout: const Timeout(Duration(minutes: 10)), (t) async {
    appDb = AppDatabase();
    await SeedLoader(appDb).seedIfNeeded();
    await AppLangPrefs.load();
    await AppLangPrefs.set(AppLang.of('ko'));
    await LearnerPrefs.load();
    await t.pumpWidget(const BurmeseUniverseApp());
    await wait(t, 3000);
    await DialogueService.instance.ensureLoaded();
    Navigator.of(t.element(find.byType(Scaffold).first), rootNavigator: true).push(MaterialPageRoute(builder: (_) => const DialogueHomeScreen()));
    await wait(t, 3000);
    final row = find.byKey(const ValueKey('essential-row'));
    if (row.evaluate().isNotEmpty) await t.ensureVisible(row);
    await wait(t, 1500);
    // ignore: avoid_print
    print('ESSENTIAL:${DialogueService.instance.essentials.map((d) => d.id).join(',')} badges:${find.textContaining('★').evaluate().length}');
    // ignore: avoid_print
    print('SHOT:tv_essential_row');
    await wait(t, 6000);
  });
}
