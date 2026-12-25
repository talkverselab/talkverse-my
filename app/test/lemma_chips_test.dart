// 문장 레마 ↔ 단어장(2026-11-04): 편 파일의 `lemmas` 읽기(tools/add_lemmas.py 를 안 돌린 편은 비어 있음 → 합성 턴으로), WordService.byLemmas(메모리 DB), LemmaChips·카드 뒷면이 아이패드·폰 폭에서 넘치지 않는지.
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

  test('편 파일 턴의 lemmas(있으면) — 기본형은 표면형(어절) 안의 조각, 표면형 = 문장의 어절', () {
    final turns = DialogueService.instance.all.expand((d) => d.turns).toList();
    expect(turns, isNotEmpty);
    for (final t in turns.where((t) => t.lemmas.isNotEmpty)) {
      for (final l in t.lemmas) {
        expect(l.surface.contains(l.base), isTrue, reason: '기본형이 어절 밖: ${l.base} ∉ ${l.surface}');
        expect(l.base.contains(RegExp(r'[။၊…\s]')), isFalse, reason: '문장부호가 토큰에 남음: ${l.base}');
      }
      final words = t.tl.replaceAll(RegExp(r'\{[a-z_]+\}'), ' ').replaceAll(RegExp(r'[။၊…?!,.;:()"]'), ' ').split(RegExp(r'\s+')).where((w) => w.isNotEmpty && RegExp(r'[\u1000-\u109F]').hasMatch(w)).toList();
      // 어절마다 lemmas 가 조각 수만큼 같은 표면형으로 이어진다 — 이어진 중복을 합친 열이 어절 열(같은 처리)과 같아야 한다
      List<String> squeeze(Iterable<String> xs) {
        final out = <String>[];
        for (final x in xs) {
          if (out.isEmpty || out.last != x) out.add(x);
        }
        return out;
      }
      expect(squeeze(t.lemmas.map((l) => l.surface)), squeeze(words), reason: t.tl);
      expect(t.lemmas.map((l) => l.surface).toSet(), words.toSet(), reason: t.tl);
    }
    // lemmas 가 없는 턴(작가 세션이 add_lemmas.py 를 돌리기 전)은 빈 목록 — 리더·카드는 문장만 보인다
    expect(turns.every((t) => t.lemmas.isEmpty || t.lemmas.every((l) => l.surface.isNotEmpty && l.base.isNotEmpty)), isTrue);
  });

  test('문장에 맞는 뜻(넷째 칸) — 「~하지 마」의 နဲ့ 는 「~와/과」가 아니고, 한 낱말은 나누지 않는다', () {
    final turns = DialogueService.instance.all.expand((d) => d.turns).toList();
    final neg = [for (final t in turns) for (final l in t.lemmas) if (l.base == 'နဲ့' && l.surface.startsWith('မ') && l.surface.endsWith('နဲ့')) l];
    expect(neg, isNotEmpty);
    expect(neg.where((l) => l.sense != '~하지 마(금지)').map((l) => l.surface), isEmpty);
    expect(turns.expand((t) => t.lemmas).where((l) => l.base == 'ဆူး' && l.surface.startsWith('ဆူးလေ')), isEmpty);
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
      // 어절이 가장 많은 턴 + 단어장에 있는 말이 든 턴. 편 파일에 lemmas 가 아직 없으면(add_lemmas.py 전) 합성 턴으로
      final real = DialogueService.instance.all.expand((d) => d.turns).toList()..sort((a, b) => b.lemmas.length.compareTo(a.lemmas.length));
      final (longest, withHit) = _withLemmas(real);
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
      final src = DialogueService.instance.all.firstWhere((x) => x.turns.contains(withHit), orElse: () => DialogueService.instance.all.first);
      final d = Dialogue(id: src.id, region: src.region, island: src.island, title: src.title, emoji: src.emoji, scene: src.scene, speakers: src.speakers, genders: src.genders, expressions: src.expressions, turns: [withHit]);
      await pumpAt(t, size, DialogueCardScreen(dialogue: d));
      expect(find.text('이 말을 미얀마어로 해 보세요'), findsOneWidget);
      await t.tap(find.text('탭해서 확인'));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byType(LemmaChips), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}

/// (어절이 가장 많은 턴, 단어장 조각 ကို·ဘယ်လောက်လဲ 가 든 턴). 데이터에 없으면 합성 턴(2026-11-07 편 파일은 작가 세션이 add_lemmas.py 를 돌리기 전까지 lemmas 가 없다).
(DialogueTurn, DialogueTurn) _withLemmas(List<DialogueTurn> sorted) {
  const synth = DialogueTurn(
    num: 1,
    speaker: 'B',
    tl: 'ဒီ လုံချည် ဘယ်လောက်လဲ။ ကို ပေးပါ။',
    gloss: '',
    rd: '디 롱지 밸라욱레. 꼬 베바.',
    ko: '이 론지 얼마예요?',
    note: '',
    tags: [],
    lemmas: [Lemma('ဒီ', 'ဒီ', 'di'), Lemma('လုံချည်', 'လုံချည်', 'longyi'), Lemma('ဘယ်လောက်လဲ', 'ဘယ်လောက်လဲ', 'be lauk le'), Lemma('ကို', 'ကို', 'ko'), Lemma('ပေးပါ', 'ပေး', 'pay'), Lemma('ပေးပါ', 'ပါ', 'pa')],
  );
  final longest = sorted.isNotEmpty && sorted.first.lemmas.isNotEmpty ? sorted.first : synth;
  final hit = sorted.where((x) => x.lemmas.any((l) => l.base == 'ကို' || l.base == 'ဘယ်လောက်လဲ')).firstOrNull ?? synth;
  return (longest, hit);
}

