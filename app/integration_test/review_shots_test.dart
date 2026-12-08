// 심사 리뷰용 화면 찍기(uk 공지 12-08) — 실제 앱 화면을 차례로 열고 `SHOT:<이름>` 을 찍는다(호스트 tools/pane_shots.py 가 simctl 로 캡처).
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
import 'package:burmese_universe/screens/dialogue_screen.dart';
import 'package:burmese_universe/screens/gairaigo_screen.dart';
import 'package:burmese_universe/screens/grammar_lesson_screen.dart';
import 'package:burmese_universe/screens/l0_course_screen.dart';
import 'package:burmese_universe/screens/letter_chart_screen.dart';
import 'package:burmese_universe/screens/login_screen.dart';
import 'package:burmese_universe/screens/paywall_screen.dart';
import 'package:burmese_universe/screens/sense_course_screen.dart';
import 'package:burmese_universe/screens/sync_screen.dart';
import 'package:burmese_universe/screens/tone_drill_screen.dart';
import 'package:burmese_universe/screens/topic_vocab_screen.dart';
import 'package:burmese_universe/screens/ui_lang_select_screen.dart';
import 'package:burmese_universe/screens/word_flashcard_screen.dart';
import 'package:burmese_universe/screens/word_freq_screen.dart';
import 'package:burmese_universe/services/achievement_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/ko_reading.dart';
import 'package:burmese_universe/services/learner_prefs.dart';
import 'package:burmese_universe/services/pitch_coach.dart';
import 'package:burmese_universe/services/word_book.dart';
import 'package:burmese_universe/services/word_service.dart';
import 'package:burmese_universe/widgets/word_sheet.dart';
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
    await wait(t, 2500);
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

  Future<void> tab(WidgetTester t, String label, String name) => step(name, () async {
        await t.tap(rail(tr(label)).first);
        await wait(t, 1500);
        await shot(t, name);
      });

  // 화면을 그대로 띄워 찍고 닫는다(앱의 실제 화면 위젯 — 메뉴를 누른 것과 같은 화면).
  Future<void> page(WidgetTester t, String name, Widget w, {Future<void> Function()? then}) => step(name, () async {
        final nav = Navigator.of(t.element(find.byType(Scaffold).first), rootNavigator: true);
        nav.push(MaterialPageRoute(builder: (_) => w));
        await wait(t, 3000);
        if (find.text(tr('나중에')).evaluate().isNotEmpty) {
          await t.tap(find.text(tr('나중에')).first);
          await wait(t, 800);
        }
        await shot(t, name);
        if (then != null) await then();
        nav.popUntil((r) => r.isFirst);
        await wait(t, 1200);
      });

  Dialogue ep(String id) => DialogueService.instance.all.firstWhere((d) => d.id == id);

  testWidgets('review shots', timeout: const Timeout(Duration(minutes: 25)), (t) async {
    appDb = AppDatabase();
    await SeedLoader(appDb).seedIfNeeded();
    await KoReadingPrefs.load();
    // 앱(embed.dart)과 같게 — 화면 언어가 바뀌면 읽어 둔 원고를 버리고 새 언어로 다시 읽는다
    AppLangPrefs.onContentChange.add(() {
      SenseCourse.clear();
      L0Data.clear();
      PitchCoach.instance.clearData();
      WordBook.clear();
      VocabCatalog.instance.clear();
      DialogueService.instance.reloadGloss();
    });
    WordBook.introEnabled = false; // 편을 열면 본문이 바로 보이게(새 단어 화면은 따로 한 장)
    await AppLangPrefs.load();
    await AppLangPrefs.set(AppLang.of('ko'));
    await LearnerPrefs.load();
    await LearnerPrefs.setGender('male');
    await AchievementService.instance.load();
    await Purchase.configure(Entitlement.lang, Entitlement.plans); // 앱과 같게 — 시뮬레이터에서는 상품을 못 불러와 실패 안내가 뜬다
    await t.pumpWidget(const BurmeseUniverseApp());
    await wait(t, 3000);
    await DialogueService.instance.ensureLoaded();

    Future<void> core(String L, {bool full = true}) async {
      if (full) {
        // 첫 실행 두 화면(내려받기 → 화면 언어 고르기) — 앱이 쓰는 화면 그대로
        await step('00a_first_download_$L', () async {
          final nav = Navigator.of(t.element(find.byType(Scaffold).first), rootNavigator: true);
          SyncScreen.hold = true;
          nav.push(MaterialPageRoute(builder: (_) => const SyncScreen(next: Scaffold())));
          await wait(t, 1500);
          await shot(t, '00a_first_download_$L');
          SyncScreen.hold = false;
          nav.popUntil((r) => r.isFirst);
          await wait(t, 1200);
        });
        await page(t, '00b_first_language_$L', UiLangSelectScreen(first: true, onDone: () {}));
      }
      await tab(t, '홈', '01_home_$L');
      if (full) {
        await tab(t, '학습', '02_learn_$L');
        await tab(t, '달성률', '03_progress_$L');
        await tab(t, '프로필', '04_profile_$L');
        await step('04b_home_menu_$L', () async {
          await t.tap(rail(tr('홈')).first);
          await wait(t, 1200);
          await t.drag(find.byType(Scrollable).first, const Offset(0, -700));
          await shot(t, '04b_home_menu_$L');
          await t.drag(find.byType(Scrollable).first, const Offset(0, 900));
        });
        await page(t, '05_l0_sentences_$L', const L0CourseScreen());
        await page(t, '06_curriculum_$L', const CurriculumScreen());
      }
      await page(t, '07_dialogue_list_$L', const DialogueHomeScreen());
      await page(t, '08_old_episode_pictures_audio_$L', DialogueScreen(dialogue: ep('r1_survival_s1')));
      await page(t, '09_new_episode_n1_01_$L', DialogueScreen(dialogue: ep('n1_01')));
      await page(t, '10_cliff_words_$L', const WordFreqScreen());
      await page(t, '11_word_card_$L', const WordFlashcardScreen());
      // 낱말 풀이 창 — 회화 편에서 낱말 칩을 누르면 뜨는 창 그대로
      await step('11b_word_sheet_$L', () async {
        final d = ep('r1_survival_s1');
        final bases = [for (final tn in d.turns) for (final l in tn.lemmas) l.base];
        final found = await WordService.instance.byLemmas(bases);
        final base = bases.firstWhere(found.containsKey);
        final ctx = t.element(find.byType(Scaffold).first);
        showWordSheet(ctx, found[base]!);
        await wait(t, 1500);
        await shot(t, '11b_word_sheet_$L');
        Navigator.of(t.element(find.byType(Scaffold).last), rootNavigator: true).popUntil((r) => r.isFirst);
        await wait(t, 1200);
      });
      // 편 앞 「새 단어」 한 장
      WordBook.introEnabled = true;
      await page(t, '09b_new_words_$L', DialogueScreen(dialogue: ep('n1_02')));
      WordBook.introEnabled = false;
      await page(t, '12_topic_words_$L', const TopicVocabScreen());
      await page(t, '14_language_sense_$L', const SenseCourseScreen());
      await page(t, '15_grammar_$L', const GrammarHubScreen());
      if (full) {
        await page(t, '13_letters_pronunciation_$L', const LetterChartScreen());
        await page(t, '16_tone_drill_$L', const ToneDrillHubScreen());
        await page(t, '17_loanwords_$L', const GairaigoScreen());
        await page(t, '18_ui_language_pick_$L', const UiLangSelectScreen());
      }
      final locked = DialogueService.instance.all.firstWhere((d) => d.region == 'R2' && !d.free);
      await page(t, '19_locked_episode_${locked.id}_$L', DialogueScreen(dialogue: locked));
      await step('20_paywall_$L', () async {
        PaywallScreen.show(t.element(find.byType(Scaffold).first));
        await wait(t, 2000);
        // 상품 불러오기가 끝난 상태(돌림표 없음)에서 찍는다 — 시뮬레이터에서는 「스토어에 연결하지 못했습니다 · 다시 시도 / 닫기」
        for (var i = 0; i < 25 && Purchase.productsState.value == 'loading'; i++) {
          await wait(t, 1000);
        }
        await wait(t, 1000);
        await shot(t, '20_paywall_$L');
        await t.drag(find.byType(SingleChildScrollView).last, const Offset(0, -1500));
        await shot(t, '20b_paywall_bottom_$L');
        Navigator.of(t.element(find.byType(Scaffold).last), rootNavigator: true).popUntil((r) => r.isFirst);
        await wait(t, 1200);
      });
      await page(t, '21_login_$L', const LoginScreen());
    }

    await core('ko');
    await AppLangPrefs.set(AppLang.of('en'));
    await wait(t, 8000); // 회화·낱말 원고를 영어 뜻풀이로 다시 읽을 때까지
    await core('en', full: false);
    await AppLangPrefs.set(AppLang.of('ko'));
  });
}
