// 아이패드 두 화면 + 만화책 읽기형 회화 확인용 스크린샷 흐름 — 2026-11-03(일본어앱·인도네시아어앱 dialogue_pane_test 를 옮김).
// 실행: python3 tools/pane_shots.py <아이패드 UDID> <출력폴더> integration_test/dialogue_pane_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/core/l10n.dart';
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/data/db/seed_loader.dart';
import 'package:burmese_universe/main.dart';
import 'package:burmese_universe/services/achievement_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/ko_reading.dart';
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

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 2000);
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 3000);
  }

  Finder rail(String label) => find.descendant(of: find.byType(NavigationRail), matching: find.text(label));

  testWidgets('dialogue pane', timeout: const Timeout(Duration(minutes: 10)), (t) async {
    appDb = AppDatabase();
    await SeedLoader(appDb).seedIfNeeded();
    await KoReadingPrefs.load();
    await AppLangPrefs.load();
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    await t.pumpWidget(const BurmeseUniverseApp());  // syncFirst=false — 그림 내려받기 화면은 실기기에서 확인
    await wait(t, 1500);
    await shot(t, '01_home_wide');

    await t.tap(rail('학습'));
    await wait(t, 1000);
    await t.tap(find.descendant(of: find.byType(ListTile), matching: find.text('회화')).first);
    await wait(t, 2500);
    await shot(t, '02_dialogue_home_right');

    // 첫 편(정렬 R1 → 주제 순서 → id)의 주제·제목으로 — 편 파일은 작가 세션이 계속 더하므로 이름을 고정하지 않는다(2026-11-07)
    await DialogueService.instance.ensureLoaded();
    final first = DialogueService.instance.all.first;
    await t.tap(find.text(tr(DialogueService.islandKo[first.island] ?? first.island)).first);
    await wait(t, 1200);
    await shot(t, '03_topic_list');

    await t.tap(find.text(first.title).first);
    await wait(t, 1500);
    // 이름이 비어 있으면 회화를 열 때 이름·성별 창(2026-11-04 ⑥) — 찍고 「나중에」
    if (find.text('나중에').evaluate().isNotEmpty) {
      await shot(t, '04a_name_dialog');
      await t.tap(find.text('나중에').first);
      await wait(t, 600);
    }
    await shot(t, '04_reader');

    await t.tap(find.text('재생').first);
    await wait(t, 6000);
    await shot(t, '05_reader_playing');

    await t.tap(find.byTooltip('그림 카드(글자 없이)'));
    await wait(t, 1500);
    await shot(t, '06_card_front');
    await t.tap(find.text('이 말을 미얀마어로 해 보세요'));  // 앞면 = 그림 + 한국어 뜻(2026-11-04 ②), 탭 → 뒷면
    await wait(t, 800);
    await shot(t, '07_card_back');
    await t.pageBack();
    await wait(t, 1200);

    await t.tap(rail('진행'));
    await wait(t, 1500);
    await shot(t, '08_progress_achievements');

    await t.tap(rail('프로필'));
    await wait(t, 1500);
    await shot(t, '09_profile');

    // 레일 맨 아래 「앱 소개」 → 오른쪽 칸(2026-11-07)
    await t.tap(rail('앱 소개'));
    await wait(t, 1500);
    await shot(t, '10_about');

    // 학습 → 절벽 단어: 20어 단원 · 네모 타일
    await t.tap(rail('학습'));
    await wait(t, 1000);
    await t.tap(find.descendant(of: find.byType(ListTile), matching: find.text('절벽 단어')).first);
    await wait(t, 2500);
    await shot(t, '11_word_tiles');
  });
}
