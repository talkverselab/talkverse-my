// 문장 레마 ↔ 단어장(2026-11-04): L1.json 의 `lemmas` 읽기, WordService.byLemmas(메모리 DB), LemmaChips·카드 뒷면이 아이패드·폰 폭에서 넘치지 않는지.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/core/theme.dart';
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/screens/dialogue_card_screen.dart';
import 'package:burmese_universe/services/achievement_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/learner_prefs.dart';
import 'package:burmese_universe/services/word_service.dart';
import 'package:burmese_universe/widgets/lemma_chips.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    await DialogueService.instance.ensureLoaded();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.batch((b) => b.insertAll(db.words, [
          WordsCompanion.insert(rank: const Value(1), word: 'ကို', pos: const Value('particle'), meaningKo: const Value('~을/를(목적격), ~에게'), region: const Value('R1')),
          WordsCompanion.insert(rank: const Value(2), word: 'က', pos: const Value('particle'), meaningKo: const Value('~이/가(주격)'), region: const Value('R1')),
          WordsCompanion.insert(rank: const Value(40), word: 'ဘယ်လောက်လဲ', pos: const Value('phrase'), meaningKo: const Value('얼마예요'), region: const Value('R1')),
          WordsCompanion.insert(rank: const Value(900), word: 'ဘယ်လောက်လဲ', pos: const Value('phrase'), meaningKo: const Value('중복(낮은 순위)'), region: const Value('R3')),
        ]));
    WordService.instance.dbOverride = db;
  });

  tearDownAll(() async {
    WordService.instance.dbOverride = null;
    await db.close();
  });

  test('L1.json 턴에 lemmas 가 있고 기본형은 표면형(어절) 안의 조각', () {
    final turns = DialogueService.instance.all.expand((d) => d.turns).toList();
    expect(turns.every((t) => t.lemmas.isNotEmpty), isTrue);
    for (final l in turns.expand((t) => t.lemmas)) {
      expect(l.surface.contains(l.base), isTrue, reason: '기본형이 어절 밖: ${l.base} ∉ ${l.surface}');
      expect(l.base.contains(RegExp(r'[။၊…\s]')), isFalse, reason: '문장부호가 토큰에 남음: ${l.base}');
    }
    final first = DialogueService.instance.all.first.turns.first;
    expect(first.lemmas.map((l) => l.surface).toSet().toList(), first.tl.replaceAll(RegExp(r'[။၊…]'), ' ').split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList());
  });

  test('WordService.byLemmas — 있는 말만, 중복은 순위 높은 것', () async {
    final r = await WordService.instance.byLemmas(['ကို', 'ဘယ်လောက်လဲ', 'မင်္ဂလာပါ', '']);
    expect(r.keys.toSet(), {'ကို', 'ဘယ်လောက်လဲ'});
    expect(r['ဘယ်လောက်လဲ']!.rank, 40);
    expect(await WordService.instance.byLemmas(const []), isEmpty);
  });

  test('WordService.byLemmas — DB 가 없으면 빈 맵(예외 없음)', () async {
    WordService.instance.dbOverride = null;
    expect(await WordService.instance.byLemmas(['ကို']), isEmpty);
    WordService.instance.dbOverride = db;
  });

  Future<void> pumpAt(WidgetTester t, Size size, Widget child) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: child));
    await t.pump(const Duration(milliseconds: 600));
  }

  for (final size in const [Size(1024, 1366), Size(390, 844)]) {
    testWidgets('LemmaChips·카드 뒷면 넘침 없음 ${size.width.toInt()}x${size.height.toInt()}', (t) async {
      // 어절이 가장 많은 턴 + 단어장에 있는 말이 든 턴
      final turns = DialogueService.instance.all.expand((d) => d.turns).toList()..sort((a, b) => b.lemmas.length.compareTo(a.lemmas.length));
      final longest = turns.first;
      final withHit = turns.firstWhere((x) => x.lemmas.any((l) => l.base == 'ကို' || l.base == 'ဘယ်လောက်လဲ'));
      await pumpAt(
        t,
        size,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LemmaChips(turn: longest),
              const SizedBox(height: 12),
              LemmaChips(turn: withHit, compact: true),
            ]),
          ),
        ),
      );
      expect(find.byType(LemmaChip), findsWidgets);
      // 단어장에 있는 칩을 누르면 단어 시트
      final hitLabel = withHit.lemmas.firstWhere((l) => l.base == 'ကို' || l.base == 'ဘယ်လောက်လဲ').base;
      await t.tap(find.widgetWithText(LemmaChip, hitLabel).first);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text(hitLabel), findsWidgets);
      await t.tapAt(const Offset(10, 10)); // 시트 닫기
      await t.pump(const Duration(milliseconds: 500));

      // 카드 앞면(한국어 뜻) → 뒷면(어절 칩)
      final d = DialogueService.instance.all.firstWhere((x) => x.turns.contains(withHit));
      await pumpAt(t, size, DialogueCardScreen(dialogue: d));
      expect(find.text('이 말을 미얀마어로 해 보세요'), findsOneWidget);
      await t.tap(find.text('탭해서 확인'));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byType(LemmaChips), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
