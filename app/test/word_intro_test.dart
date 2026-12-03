import 'package:burmese_universe/screens/dialogue_screen.dart';
import 'package:burmese_universe/data/entitlement.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/word_book.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Entitlement.testPremium = true;
    WordBook.introEnabled = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
  });

  test('낱말 사전 — 909개 가운데 뜻 있는 것, 새 단어는 L0 밖·겹침 없이 12개까지', () async {
    final m = await WordBook.load();
    expect(m.length, greaterThan(800));
    await DialogueService.instance.ensureLoaded();
    final d = DialogueService.instance.all.firstWhere((x) => x.id == 'r1_survival_s1');
    final w = await WordBook.newWordsOf(d);
    expect(w, isNotEmpty);
    expect(w.length, lessThanOrEqualTo(12));
    expect({for (final x in w) x.my}.length, w.length);
    for (final x in w) {
      expect(m[x.my]!.$1, greaterThan(WordBook.l0End));
      expect(x.ko, isNotEmpty);
    }
  });

  testWidgets('편을 처음 열면 새 단어가 먼저, 건너뛰면 회화 — 두 번째부터는 바로 회화', (t) async {
    t.view.physicalSize = const Size(1080, 2200);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.runAsync(() => DialogueService.instance.ensureLoaded());
    final d = DialogueService.instance.all.firstWhere((x) => x.id == 'r1_survival_s1');
    await t.pumpWidget(MaterialApp(home: DialogueScreen(dialogue: d)));
    for (var i = 0; i < 10 && find.byKey(const ValueKey('ep-word-intro')).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    expect(find.byKey(const ValueKey('ep-word-intro')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('l0-word-skip')));
    await t.pump();
    expect(find.byKey(const ValueKey('ep-word-intro')), findsNothing);
    expect(find.byKey(const ValueKey('ep-new-words')), findsOneWidget);
    expect(await t.runAsync(() => WordBook.seen(d.id)), isTrue);
  });
}
