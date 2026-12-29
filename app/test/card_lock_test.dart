// 문장 카드·문장 찾기의 잠금과 「소리 없음」 안내(12-29).
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/data/db/seed_loader.dart';
import 'package:burmese_universe/data/entitlement.dart';
import 'package:burmese_universe/main.dart';
import 'package:burmese_universe/screens/sentence_flashcard_screen.dart';
import 'package:burmese_universe/services/chunk_index_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/tts_service.dart';
import 'package:burmese_universe/widgets/no_audio_notice.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    appDb = AppDatabase.forTesting(NativeDatabase.memory());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    await SeedLoader(appDb).seedIfNeeded();
    await DialogueService.instance.ensureLoaded();
  });
  tearDown(() => Entitlement.testPremium = null);
  tearDownAll(() => appDb.close());

  Future<int> cards(WidgetTester t) async {
    await t.runAsync(() async {
      await t.pumpWidget(MaterialApp(home: SentenceFlashcardScreen(key: UniqueKey())));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await t.pump();
    final s = t.widgetList<Text>(find.byType(Text)).map((x) => RegExp(r'^\d+ ?/ ?(\d+)').firstMatch(x.data ?? '')).nonNulls.first;
    return int.parse(s[1]!);
  }

  testWidgets('문장 카드 — 이용권이 없으면 잠긴 편의 문장은 빠지고, 있으면 모두 나온다', (t) async {
    final turns = (await t.runAsync(() => appDb.select(appDb.turns).get()))!;
    Entitlement.testPremium = false;
    final open = turns.where((x) => Entitlement.idOpen(x.episodeId!)).length;
    expect(open, inExclusiveRange(0, turns.length));
    expect(await cards(t), open);
    Entitlement.testPremium = true;
    expect(await cards(t), turns.length);
  });

  test('문장 찾기 — 잠긴 편의 문장은 이용권이 있을 때만', () async {
    final s = ChunkIndexService.instance;
    await s.ensureLoaded();
    Entitlement.testPremium = true;
    final all = s.search('커피').single.sentences;
    Entitlement.testPremium = false;
    final free = s.search('커피').expand((h) => h.sentences).toList();
    expect(free.length, lessThan(all.length));
    expect(free.every((x) => x.row == null || Entitlement.idOpen(x.row!.episodeId!)), isTrue);
  });

  testWidgets('기기에 미얀마어 음성이 없을 때 누르면 한 줄로 알리고 사라진다', (t) async {
    final calls = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async {
      calls.add(c.method);
      return c.method == 'isLanguageAvailable' ? false : 1;
    });
    await t.pumpWidget(MaterialApp(builder: (_, c) => NoAudioNotice(child: c!), home: const Scaffold(body: SizedBox())));
    expect(find.byKey(const ValueKey('no-audio')), findsNothing);
    await TtsService.instance.speak('ရေ');
    await t.pump();
    expect(find.byKey(const ValueKey('no-audio')), findsOneWidget);
    expect(calls, isNot(contains('speak')));
    await t.pump(const Duration(seconds: 3));
    expect(find.byKey(const ValueKey('no-audio')), findsNothing);
  });
}
