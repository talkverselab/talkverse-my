// 2026-11-07 단어·메뉴 개편 — 절벽 단어 타일, 앱 소개, 메뉴·프로필, 문장 레마 탭/길게 누름, 읽기 보조(기본 미표시).
import 'package:burmese_universe/services/word_book.dart';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/core/theme.dart';
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/data/db/seed_loader.dart';
import 'package:burmese_universe/main.dart';
import 'package:burmese_universe/screens/about_screen.dart';
import 'package:burmese_universe/screens/dialogue_card_screen.dart';
import 'package:burmese_universe/screens/dialogue_screen.dart';
import 'package:burmese_universe/screens/main_screen.dart';
import 'package:burmese_universe/screens/profile_screen.dart';
import 'package:burmese_universe/screens/word_freq_screen.dart';
import 'package:burmese_universe/services/achievement_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/learner_prefs.dart';
import 'package:burmese_universe/services/word_service.dart';
import 'package:burmese_universe/widgets/episode_play_pane.dart';
import 'package:burmese_universe/widgets/glyph_sheet.dart';
import 'package:burmese_universe/widgets/learner_setup_dialog.dart';
import 'package:burmese_universe/widgets/lemma_sentence.dart';
import 'package:burmese_universe/widgets/word_sheet.dart';

void main() {
  WordBook.introEnabled = false; // 새 단어 화면은 word_intro_test 에서 본다
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late Set<String> known;

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    SharedPreferences.setMockInitialValues({});
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    await DialogueService.instance.ensureLoaded();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await SeedLoader(db).seedIfNeeded();
    rootBundle.clear(); // 없는 자산 읽기 실패가 캐시에 남아 다른 테스트로 번지지 않게
    known = (await db.select(db.words).get()).map((w) => w.word).toSet();
    WordService.instance.dbOverride = db;
    appDb = db;
  });

  tearDownAll(() async {
    WordService.instance.dbOverride = null;
    await db.close();
  });

  setUp(rootBundle.clear); // 앞 테스트(가짜 시계)에서 캐시된 Future 는 다음 테스트에서 끝나지 않는다
  tearDown(() => LearnerPrefs.setReadingAid(false));

  /// 메모리 DB 조회는 실제 시간이 필요하다(가짜 시계 pump 만으로는 끝나지 않음).
  Future<void> settle(WidgetTester t) async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await t.pump(const Duration(milliseconds: 100));
  }

  Future<void> pumpAt(WidgetTester t, Size size, Widget child) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: child));
    await t.pump(const Duration(milliseconds: 600));
    await settle(t);
  }

  /// 절벽 단어 화면이 다 읽힐 때까지.
  Future<void> pumpWords(WidgetTester t, Size size) async {
    await pumpAt(t, size, const WordFreqScreen());
    for (var i = 0; i < 100 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
      await settle(t);
    }
  }

  Future<void> pumpReader(WidgetTester t, Size size, Dialogue d) async {
    resetLearnerPromptForTest();
    await pumpAt(t, size, DialogueScreen(dialogue: d));
    if (find.text('나중에').evaluate().isNotEmpty) {
      await t.tap(find.text('나중에'));
      await t.pump(const Duration(milliseconds: 400));
    }
    await settle(t);
  }

  /// 단어장에 있는 조각이 든 첫 턴과 그 조각. 편 파일에 lemmas 가 아직 없으면(작가 세션이 add_lemmas.py 를 돌리기 전) 첫 편에 합성 턴을 끼운다.
  (Dialogue, DialogueTurn, Lemma) firstHit() {
    for (final d in DialogueService.instance.all) {
      for (final t in d.turns) {
        for (final p in LemmaSentence.split(LearnerPrefs.fill(t.tl), t.lemmas)) {
          if (p.lemma != null && known.contains(p.lemma!.base)) return (d, t, p.lemma!);
        }
      }
    }
    final src = DialogueService.instance.all.first;
    const synth = DialogueTurn(num: 1, speaker: 'B', tl: 'ဒီဟာ ကို ပေးပါ။', gloss: '', rd: '디하 꼬 베바.', ko: '이거 주세요.', note: '', tags: [],
        lemmas: [Lemma('ဒီဟာ', 'ဒီဟာ', 'di ha'), Lemma('ကို', 'ကို', 'ko'), Lemma('ပေးပါ', 'ပေး', 'pay'), Lemma('ပေးပါ', 'ပါ', 'pa')]);
    final d = Dialogue(id: src.id, region: src.region, island: src.island, title: src.title, emoji: src.emoji, scene: src.scene, speakers: src.speakers, genders: src.genders, expressions: src.expressions, turns: [synth, ...src.turns.skip(1)]);
    expect(known, contains('ကို'));
    return (d, synth, synth.lemmas[1]);
  }

  group('데이터', () {
    test('회화 단어 = rank 3001~ 만, 인물 이름 없음, 등장 횟수순', () async {
      final j = json.decode(File('assets/data/freq/conv_words_my.json').readAsStringSync()) as Map<String, dynamic>;
      final words = (j['words'] as List).cast<Map<String, dynamic>>();
      final rows = {for (final w in await db.select(db.words).get()) w.word: w};
      expect(words, isNotEmpty);
      for (final w in words) {
        expect(rows[w['word']]!.rank, greaterThanOrEqualTo(3001));
        expect(w['ko'], isNotEmpty);
      }
      expect(words.map((w) => w['word']).toSet().intersection({'စုစု', 'မင်းသူ', 'မေ', 'ကိုကို', 'ဇော်'}), isEmpty);
      final counts = words.map((w) => w['n'] as int).toList();
      expect(counts, List.of(counts)..sort((a, b) => b.compareTo(a)));
    });

    test('읽기표가 단어장 전체를 덮는다', () async {
      final r = await WordService.instance.readings();
      expect(known.difference(r.keys.toSet()), isEmpty);
    });

    test('레마 조각을 이어 붙이면 문장 그대로', () {
      for (final t in DialogueService.instance.all.expand((d) => d.turns)) {
        final text = LearnerPrefs.fill(t.tl);
        final ps = LemmaSentence.split(text, t.lemmas);
        expect(ps.map((p) => p.text).join(), text);
      }
    });

    test('한 어절의 여러 줄은 조각으로 나뉜다', () {
      const lemmas = [Lemma('လာတာလဲ', 'လာ', 'la'), Lemma('လာတာလဲ', 'တာ', 'ta'), Lemma('လာတာလဲ', 'လဲ', 'le')];
      final ps = LemmaSentence.split('ဘယ်က လာတာလဲ။', lemmas);
      expect(ps.map((p) => p.text).toList(), ['ဘယ်က ', 'လာ', 'တာ', 'လဲ', '။']);
      expect(ps.first.lemma, isNull);
      expect(ps[2].lemma!.reading, 'ta');
    });
  });

  group('절벽 단어', () {
    for (final size in const [Size(1024, 1366), Size(390, 844)]) {
      testWidgets('타일·단원 머리줄 ${size.width.toInt()}x${size.height.toInt()}', (t) async {
        await pumpWords(t, size);
        expect(find.text('1단원 · #1-20 · L0'), findsOneWidget);
        expect(find.text('ကို'), findsOneWidget); // 1위 타일
        expect(find.text('~을/를(목적격), ~에게'), findsOneWidget);
        expect(find.text('ko'), findsNothing); // 읽기 보조 꺼짐 → 라틴 읽기 없음
        await t.tap(find.text('독').first);
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text('ko'), findsOneWidget);
        expect(find.text('힘들어도 독음을 보지 않고 익혀보세요'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('구간 칩·회화 단어 포함', (t) async {
      await pumpWords(t, const Size(1024, 1366)); // 시험 글꼴은 넓어 폰 폭이면 칩이 화면 밖
      expect(find.text('회화 단어 포함 (+19)'), findsOneWidget);
      expect(find.textContaining('L0A'), findsNothing); // L0A·L0B 구분은 화면에 없다(사용자 12-03)
      expect(find.textContaining('L0B'), findsNothing);
      await t.tap(find.text('L0 · 1-60'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('3단원 · #41-60 · L0'), findsOneWidget);
      await t.tap(find.text('보충'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('1단원 · #122-141 · 보충'), findsOneWidget);
      expect(find.text('회화'), findsNothing);
      await t.tap(find.text('회화 단어 포함 (+19)'));
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(find.text('회화').first);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('1단원 · #1-19 · 회화'), findsOneWidget);
      expect(find.text('ဒီနေ့'), findsOneWidget);
      await t.tap(find.text('절벽구간 단어만'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('1단원 · #1-20 · L0'), findsOneWidget); // 회화 구간에서 빠져나오면 전체로
      expect(t.takeException(), isNull);
    });
  });

  group('앱 소개·메뉴', () {
    for (final size in const [Size(1024, 1366), Size(390, 844), Size(320, 640)]) {
      testWidgets('앱 소개 넘침 없음 ${size.width.toInt()}x${size.height.toInt()}', (t) async {
        await pumpAt(t, size, const AboutScreen());
        expect(find.text('1-60'), findsOneWidget);
        expect(find.textContaining('L0A'), findsNothing);
        expect(find.text('누적 89.0%'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('학습 메뉴 순서 · 회화 노트 없음', (t) async {
      await pumpAt(t, const Size(390, 1400), const LearnScreen());
      expect(find.text('회화 노트'), findsNothing);
      final y = [for (final s in ['기초', '문법', '회화', '단어']) t.getTopLeft(find.text(s).first).dy];
      expect(y, List.of(y)..sort());
      expect(find.text('절벽 단어'), findsOneWidget);
      expect(find.text('문장 말하기'), findsOneWidget);
      expect(find.text('한글 보고 미얀마어로'), findsOneWidget);
    });

    for (final size in const [Size(390, 844), Size(1024, 1366)]) {
      testWidgets('프로필 ${size.width.toInt()}', (t) async {
        await pumpAt(t, size, const ProfileScreen());
        for (final gone in ['앱 업데이트', 'TTS 음성', '테마', 'Stack', '변종']) {
          expect(find.text(gone), findsNothing);
        }
        await t.scrollUntilVisible(find.text('앱 소개'), 200, scrollable: find.byType(Scrollable).first);
        expect(find.text('읽기 보조'), findsOneWidget);
        expect(find.text('학습 기록 초기화'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('넓은 화면 레일 맨 아래 앱 소개 → 오른쪽 칸', (t) async {
      await pumpAt(t, const Size(1024, 768), const MainScreen());
      t.takeException(); // 시험 글꼴은 글자가 네모라 홈 인사말 줄이 넘친다(실제 미얀마 글꼴에서는 아님)
      await t.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('앱 소개')));
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(AboutScreen), findsOneWidget);
      expect(find.byType(NavigationRail), findsOneWidget); // 전체 화면이 아니라 칸 안
    });
  });

  group('문장 레마', () {
    testWidgets('조각 탭 → 단어 시트, 그 밖 탭 → 바깥, 길게 → 글자 시트 콜백', (t) async {
      var row = 0, long = 0, word = 0;
      await pumpAt(
        t,
        const Size(390, 844),
        Scaffold(
          body: InkWell(
            onTap: () => row++,
            child: LemmaSentence(
              text: 'ကို ဇဇဇ။',
              lemmas: const [Lemma('ကို', 'ကို', 'ko'), Lemma('ဇဇဇ', 'ဇဇဇ', '')],
              style: const TextStyle(fontSize: 20),
              onLongPress: () => long++,
              onWord: () => word++,
            ),
          ),
        ),
      );
      await t.tap(find.text('ဇဇဇ')); // 단어장에 없는 조각 → 줄로
      await t.pump(const Duration(milliseconds: 400));
      expect((row, word), (1, 0));
      await t.longPress(find.text('ဇဇဇ'));
      await t.pump(const Duration(milliseconds: 400));
      expect((row, long), (1, 1));
      await t.tap(find.text('ကို'));
      await t.pump(const Duration(milliseconds: 500));
      expect((row, word), (1, 1));
      expect(find.byType(WordSheet), findsOneWidget);
      expect(find.text('ko'), findsOneWidget); // 레마 읽기
    });

    for (final size in const [Size(1024, 1366), Size(390, 844)]) {
      testWidgets('리더 ${size.width.toInt()}: 탭 → 단어 시트, 길게 → 글자 조립 시트', (t) async {
        final (d, turn, l) = firstHit();
        await pumpReader(t, size, d);
        final piece = find.descendant(of: find.byType(LemmaSentence), matching: find.text(l.base));
        await t.ensureVisible(piece.first);
        await t.pump(const Duration(milliseconds: 200));
        await t.tap(piece.first);
        await t.pump(const Duration(milliseconds: 500));
        expect(find.byType(WordSheet), findsOneWidget, reason: '턴 ${turn.num} ${l.base}');
        await t.tapAt(const Offset(10, 10));
        await t.pump(const Duration(milliseconds: 500));
        expect(find.byType(WordSheet), findsNothing);
        await t.longPress(piece.first);
        await t.pump(const Duration(milliseconds: 500));
        expect(find.byType(GlyphSheet), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('카드 뒷면: 조각 탭 → 단어 시트(뒤집히지 않음)', (t) async {
      final (d, turn, l) = firstHit();
      await pumpAt(t, const Size(390, 844), DialogueCardScreen(
        dialogue: Dialogue(id: d.id, region: d.region, island: d.island, title: d.title, emoji: d.emoji, scene: d.scene, speakers: d.speakers, genders: d.genders, expressions: d.expressions, turns: [turn]),
      ));
      await t.tap(find.text('탭해서 확인'));
      await t.pump(const Duration(milliseconds: 600));
      await settle(t);
      await t.tap(find.descendant(of: find.byType(LemmaSentence), matching: find.text(l.base)).first);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(WordSheet), findsOneWidget);
    });
  });

  group('읽기 보조', () {
    test('기본 false', () => expect(LearnerPrefs.readingAid.value, isFalse));

    testWidgets('리더: 기본 독음 숨김, 앱바 「독」·독음 칩이 같은 값', (t) async {
      final d = DialogueService.instance.all.first;
      final rd = LearnerPrefs.fill(d.turns.first.rd, ko: true);
      await pumpReader(t, const Size(1024, 1366), d);
      expect(find.byType(EpisodePlayPane), findsOneWidget);
      expect(find.text(rd), findsNothing);
      await t.tap(find.text('독'));
      await t.pump(const Duration(milliseconds: 300));
      expect(LearnerPrefs.readingAid.value, isTrue);
      expect(find.text(rd), findsWidgets);
      expect(find.text('힘들어도 독음을 보지 않고 익혀보세요'), findsOneWidget);
      await t.tap(find.text('독음')); // 자막 칩으로 끄기
      await t.pump(const Duration(milliseconds: 300));
      expect(LearnerPrefs.readingAid.value, isFalse);
      expect(find.text(rd), findsNothing);
      await t.pump(const Duration(seconds: 4));
    });

    testWidgets('폰 편 화면·카드 뒷면도 독음 숨김', (t) async {
      final d = DialogueService.instance.all.first;
      final rd = LearnerPrefs.fill(d.turns.first.rd, ko: true);
      await pumpReader(t, const Size(390, 844), d);
      expect(find.text(rd), findsNothing);
      await pumpAt(t, const Size(390, 844), DialogueCardScreen(dialogue: d));
      await t.tap(find.text('탭해서 확인'));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text(rd), findsNothing);
      await LearnerPrefs.setReadingAid(true);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text(rd), findsOneWidget);
    });
  });
}
