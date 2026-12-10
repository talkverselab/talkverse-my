// 영어 화면 네 곳 확인(uk 12-10 EN_SCREEN_CHECK) — 언어감각·문법 표지·커리큘럼·글자 설명 + 한국어로 켠 뒤 영어로 바꾼 홈(NOTICES 16:40).
// 컷마다 화면에 남은 한글을 HANGUL: 줄로 찍는다(한국어 화면 전용 칸은 숨겨져야 하므로 영어 화면에서는 0 이 맞다).
// 원본: 심사 리뷰용 화면 찍기(uk 공지 12-08) — 실제 앱 화면을 차례로 열고 `SHOT:<이름>` 을 찍는다(호스트 tools/pane_shots.py 가 simctl 로 캡처).
// 실행: python3 tools/pane_shots.py <아이패드 UDID> <출력폴더> integration_test/review_shots_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/core/l10n.dart';
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/data/entitlement.dart';
import 'package:burmese_universe/data/purchase.dart';
import 'package:burmese_universe/data/db/seed_loader.dart';
import 'package:burmese_universe/main.dart';
import 'package:burmese_universe/screens/curriculum_screen.dart';
import 'package:burmese_universe/screens/grammar_lesson_screen.dart';
import 'package:burmese_universe/screens/l0_course_screen.dart';
import 'package:burmese_universe/screens/letter_chart_screen.dart';
import 'package:burmese_universe/screens/sense_course_screen.dart';
import 'package:burmese_universe/screens/tone_drill_screen.dart';
import 'package:burmese_universe/screens/topic_vocab_screen.dart';
import 'package:burmese_universe/services/achievement_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/ko_reading.dart';
import 'package:burmese_universe/services/learner_prefs.dart';
import 'package:burmese_universe/services/pitch_coach.dart';
import 'package:burmese_universe/services/word_book.dart';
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

  final han = RegExp('[가-힣]');
  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 2500);
    final left = <String>{};
    for (final e in find.byType(Text).evaluate()) {
      final w = e.widget as Text;
      final s = w.data ?? w.textSpan?.toPlainText() ?? '';
      if (han.hasMatch(s)) left.add(s.replaceAll('\n', ' '));
    }
    for (final e in find.byType(RichText).evaluate()) {
      final s = (e.widget as RichText).text.toPlainText();
      if (han.hasMatch(s)) left.add(s.replaceAll('\n', ' '));
    }
    // ignore: avoid_print
    for (final s in left) {
      // ignore: avoid_print
      print('HANGUL:$name:$s');
    }
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 5000); // 호스트가 SHOT 줄을 늦게 받는 일이 있어(12-08 1차: 07·08 이 다음 화면으로 찍힘) 넉넉히 둔다
  }

  Finder rail(String label) {
    final r = find.descendant(of: find.byType(NavigationRail), matching: find.text(label));
    return r.evaluate().isNotEmpty ? r : find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
  }

  Future<void> step(String name, Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e) {
      // ignore: avoid_print
      print('SKIP:$name $e');
    }
  }

  Future<bool> tapFirst(WidgetTester t, Finder f, String what) async {
    if (f.evaluate().isEmpty) {
      // ignore: avoid_print
      print('SKIP:$what');
      return false;
    }
    await t.ensureVisible(f.first);
    await wait(t, 400);
    await t.tap(f.first, warnIfMissed: false);
    await wait(t, 2500);
    return true;
  }

  Future<void> down(WidgetTester t) async {
    final sc = find.byType(Scrollable);
    if (sc.evaluate().isEmpty) return;
    try {
      await t.drag(sc.last, const Offset(0, -900), warnIfMissed: false);
    } catch (_) {}
    await wait(t, 800);
  }

  Future<void> closeAll(WidgetTester t) async {
    Navigator.of(t.element(find.byType(Scaffold).first), rootNavigator: true).popUntil((r) => r.isFirst);
    await wait(t, 1200);
  }

  Future<void> open(WidgetTester t, Widget w) async {
    Navigator.of(t.element(find.byType(Scaffold).first), rootNavigator: true).push(MaterialPageRoute(builder: (_) => w));
    await wait(t, 3500);
  }

  testWidgets('en check', timeout: const Timeout(Duration(minutes: 20)), (t) async {
    appDb = AppDatabase();
    await SeedLoader(appDb).seedIfNeeded();
    await KoReadingPrefs.load();
    AppLangPrefs.onContentChange.add(() {
      SenseCourse.clear();
      L0Data.clear();
      PitchCoach.instance.clearData();
      WordBook.clear();
      VocabCatalog.instance.clear();
      DialogueService.instance.reloadGloss();
    });
    WordBook.introEnabled = false;
    await AppLangPrefs.load();
    await AppLangPrefs.set(AppLang.of('ko'));
    await LearnerPrefs.load();
    await LearnerPrefs.setGender('male');
    await AchievementService.instance.load();
    await Purchase.configure(Entitlement.lang, Entitlement.plans);
    await t.pumpWidget(const BurmeseUniverseApp());
    await wait(t, 3000);
    await DialogueService.instance.ensureLoaded();

    // 0 한국어로 켠 뒤 앱을 끄지 않고 영어로 — 홈 메뉴가 영어로 바뀌는가(NOTICES 16:40)
    await step('en0_home_switched', () async {
      await t.tap(rail(tr('홈')).first);
      await wait(t, 1200);
      await AppLangPrefs.set(AppLang.of('en'));
      await wait(t, 8000);
      await t.tap(rail(tr('홈')).first);
      await wait(t, 1200);
      await shot(t, 'en0_home_switched');
      await t.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await shot(t, 'en0b_home_menu_switched');
      await t.drag(find.byType(Scrollable).first, const Offset(0, 900));
    });

    // 1 언어감각: 목록 → 회차 본문
    await step('en1_sense', () async {
      await open(t, const SenseCourseScreen());
      await shot(t, 'en1_sense_list');
      await down(t);
      await shot(t, 'en1b_sense_list_down');
      await t.drag(find.byType(Scrollable).last, const Offset(0, 900), warnIfMissed: false);
      await wait(t, 800);
      if (await tapFirst(t, find.textContaining(trf('{0}회', [1])), 'sense session 1')) {
        await shot(t, 'en2_sense_lesson');
        await down(t);
        await shot(t, 'en2b_sense_lesson_down');
      }
      await closeAll(t);
    });

    // 2 어근·접사 자리: 문법 표지(글자 화면 안) + 문법 강의 하나
    await step('en3_markers', () async {
      await open(t, const LetterChartScreen());
      if (await tapFirst(t, find.textContaining(tr('문법 표지')), 'markers')) {
        await shot(t, 'en3_grammar_markers');
        await down(t);
        await shot(t, 'en3b_grammar_markers_down');
      }
      await closeAll(t);
      await open(t, const GrammarHubScreen());
      await shot(t, 'en4_grammar_list');
      if (await tapFirst(t, find.byType(ListTile), 'grammar lesson')) {
        await shot(t, 'en4b_grammar_lesson');
        await down(t);
        await shot(t, 'en4c_grammar_lesson_down');
      }
      await closeAll(t);
    });

    // 3 커리큘럼: 단계 이름·설명 → 단계 고른 뒤 「N편」
    await step('en5_curriculum', () async {
      await open(t, const CurriculumScreen());
      await shot(t, 'en5_curriculum');
      if (await tapFirst(t, find.text(trf('{0}단계', [1])), 'stage 1')) {
        await shot(t, 'en5b_curriculum_stage');
        await down(t);
        await shot(t, 'en5c_curriculum_down');
      }
      await closeAll(t);
    });

    // 4 글자·소리: 글자표 → 글자 한 장
    await step('en6_letters', () async {
      await open(t, const LetterChartScreen());
      await shot(t, 'en6_letter_chart');
      if (await tapFirst(t, find.text('က'), 'letter ka')) {
        await shot(t, 'en6b_letter_sheet');
        await down(t);
        await shot(t, 'en6c_letter_sheet_down');
      }
      await closeAll(t);
      await open(t, const ToneDrillHubScreen());
      await shot(t, 'en7_tone_drill');
      await closeAll(t);
    });
    await AppLangPrefs.set(AppLang.of('ko'));
  });
}
