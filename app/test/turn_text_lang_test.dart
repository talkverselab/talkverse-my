// DB 문장의 뜻(12-26): 문장 카드·문장 말하기·문장 찾기가 다른 화면 언어에서 한국어로 나오지 않고, 자기 말로 찾을 수 있는지.
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/core/l10n.dart';
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/data/db/seed_loader.dart';
import 'package:burmese_universe/main.dart';
import 'package:burmese_universe/screens/sentence_flashcard_screen.dart';
import 'package:burmese_universe/services/chunk_index_service.dart';
import 'package:burmese_universe/services/turn_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final han = RegExp('[가-힣]');

  void use(String code) {
    Map<String, String> m(Map j) => {for (final e in j.entries) if (e.value is String) '${e.key}': '${e.value}'};
    AppLangPrefs.debugSet(AppLang.of(code), m(json.decode(File('assets/data/i18n/$code.json').readAsStringSync())['s'] as Map),
        content: m(json.decode(File('assets/data/i18n/content_$code.json').readAsStringSync()) as Map));
    ChunkIndexService.instance.markStale();
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    appDb = AppDatabase.forTesting(NativeDatabase.memory());
    await SeedLoader(appDb).seedIfNeeded();
  });
  tearDownAll(() async {
    AppLangPrefs.debugSet(AppLang.of('ko'), const {});
    await appDb.close();
  });

  test('20개 화면 언어 — 모든 문장의 뜻과 메모에 한국어가 남지 않는다', () async {
    final turns = await appDb.select(appDb.turns).get();
    expect(turns.length, greaterThan(1000));
    for (final f in Directory('assets/data/i18n').listSync().whereType<File>().where((f) => f.uri.pathSegments.last.startsWith('content_'))) {
      final code = f.uri.pathSegments.last.replaceAll('content_', '').replaceAll('.json', '');
      use(code);
      expect([for (final t in turns) if (han.hasMatch(t.koShown) || han.hasMatch(t.noteShown)) t.ko], isEmpty, reason: code);
    }
  });

  test('문장 찾기 — 화면 언어로 찾고, 언어를 바꾸면 새 언어로 찾는다', () async {
    final s = ChunkIndexService.instance;
    use('en');
    await s.ensureLoaded();
    expect(s.search('COFFEE').single.sentences, isNotEmpty);
    expect(s.search('COFFEE').single.sentences.every((x) => x.ko.toLowerCase().contains('coffee')), isTrue);
    use('de');
    await s.ensureLoaded();
    expect(s.search('kaffee').single.sentences, isNotEmpty);
    AppLangPrefs.debugSet(AppLang.of('ko'), const {});
    s.markStale();
    await s.ensureLoaded();
    expect(s.search('커피').single.sentences, isNotEmpty);
    expect(s.search('ကော်ဖီ'), isNotEmpty);
    expect(s.search('zzzz'), isEmpty);
  });

  testWidgets('문장 카드 — 영어 화면의 앞면이 영어', (t) async {
    use('en');
    await t.runAsync(() async {
      await t.pumpWidget(const MaterialApp(home: SentenceFlashcardScreen()));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await t.pump();
    final shown = [for (final w in t.widgetList<Text>(find.byType(Text))) w.data ?? ''];
    expect(shown.where(han.hasMatch), isEmpty);
    final first = (await t.runAsync(() => appDb.select(appDb.turns).get()))!.first;
    expect(shown, contains(first.koShown));
  });
}
