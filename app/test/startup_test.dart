// 켤 때(2026-12-25): 서버가 답하지 않아도 첫 화면이 바로 그려지고, 정한 시간 뒤 앱이 열리며, 늦게 온 서버 원고도 반영된다 — 단독·통합 앱 둘 다.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/core/embed_env.dart';
import 'package:burmese_universe/core/l10n.dart';
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/embed.dart';
import 'package:burmese_universe/screens/dialogue_screen.dart';
import 'package:burmese_universe/screens/main_screen.dart';
import 'package:burmese_universe/screens/start_screen.dart';
import 'package:burmese_universe/screens/ui_lang_select_screen.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/script_sync.dart';

const _ep = 'dialogues/R1/friends/zz_late.json';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// 통합 앱 흉내 — 에셋이 `packages/burmese_universe/` 아래에만 있다.
  void packageAssets() {
    const prefix = 'packages/$packageName/';
    messenger.setMockMessageHandler('flutter/assets', (msg) async {
      final key = Uri.decodeFull(utf8.decode(msg!.buffer.asUint8List(msg.offsetInBytes, msg.lengthInBytes)));
      ByteData? file(String k) {
        final f = File('${Platform.environment['UNIT_TEST_ASSETS']}/$k');
        return f.existsSync() ? ByteData.sublistView(f.readAsBytesSync()) : null;
      }

      if (key == 'AssetManifest.bin') {
        final m = const StandardMessageCodec().decodeMessage(file(key)!) as Map;
        return const StandardMessageCodec().encodeMessage({for (final e in m.entries) '$prefix${e.key}': e.value});
      }
      if (key.startsWith(prefix)) return file(key.substring(prefix.length));
      return key.startsWith('assets/') ? null : file(key); // 접두를 빠뜨리면 못 읽는다
    });
  }

  Future<void> run(WidgetTester t, {required bool embed}) async {
    final dir = Directory.systemTemp.createTempSync('mystart');
    addTearDown(() => dir.deleteSync(recursive: true));
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    SharedPreferences.setMockInitialValues(embed ? {'my_app_lang': 'ko'} : {});
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    rootBundle.clear();
    resetDataDirCache();
    resetEmbedForTest();
    if (embed) packageAssets();
    addTearDown(() => messenger.setMockMessageHandler('flutter/assets', null));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    openDb = () => db;
    final server = Completer<void>(); // 서버가 답하지 않는 상태
    late String late_;
    final src = Directory('assets/data/dialogues/R1/friends').listSync().whereType<File>().firstWhere((f) => f.path.endsWith('.json') && !f.path.contains('_f.'));
    late_ = json.encode((json.decode(src.readAsStringSync()) as Map)
      ..['id'] = 'zz_late'
      ..remove('gender'));
    final base = json.decode(File('assets/data/script_rev.json').readAsStringSync()) as Map<String, dynamic>;
    ScriptSync.instance = ScriptSync.forTest(
      dir: Directory('${dir.path}/script'),
      baseline: base,
      fetch: (u) async {
        await server.future;
        if (!u.endsWith('/index.json')) return late_;
        return json.encode({
          'rev': 9999,
          'files': {...base['files'] as Map, _ep: sha1.convert(utf8.encode(late_)).toString().substring(0, 12)},
        });
      },
    );

    await t.runAsync(() async {
      final w = Stopwatch()..start();
      await embedInit(embedded: embed);
      expect(w.elapsed, lessThan(ScriptSync.startupWait), reason: 'embedInit 이 서버를 기다리면 안 된다');
    });
    await t.pumpWidget(embedApp());
    expect(find.byType(StartScreen), findsOneWidget);
    expect(find.byType(MainScreen), findsNothing);

    final next = embed ? find.byType(MainScreen) : find.byType(UiLangSelectScreen);
    for (var i = 0; i < 100 && next.evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(next, findsOneWidget, reason: '서버가 답하지 않아도 앱이 열린다');
    expect(find.byType(StartScreen), findsNothing);
    final ko = await t.runAsync(() => db.select(db.turns).get());
    expect(ko, hasLength(greaterThan(1000)));
    expect(ko!.take(50).any((r) => RegExp('[가-힣]').hasMatch(r.ko ?? '')), isTrue, reason: 'DB 의 뜻은 화면 언어와 상관없이 한국어');

    // 늦게 온 서버 원고도 이번 실행에 반영된다
    final svc = DialogueService.instance;
    svc.ensureLoaded().ignore(); // 홈이 가짜 시계에서 이미 읽는 중일 수 있어 기다리지 않고 pump 로 돌린다
    for (var i = 0; i < 5000 && !svc.isLoaded; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
      await t.pump();
    }
    expect(svc.isLoaded, isTrue);
    expect(svc.all.any((d) => d.id == 'zz_late'), isFalse);
    // 열려 있는 편 목록도 그 자리에서 늘어난다
    await t.pumpWidget(const MaterialApp(home: DialogueListScreen(region: 'R1', island: 'friends')));
    int shown() => t.widget<ListView>(find.byType(ListView)).semanticChildCount!;
    final before = shown();
    server.complete();
    for (var i = 0; i < 5000 && !svc.all.any((d) => d.id == 'zz_late'); i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
      await t.pump();
    }
    expect(svc.all.any((d) => d.id == 'zz_late'), isTrue);
    await t.pump();
    expect(shown(), before + 1);

    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500))); // 남은 읽기가 끝나게(메모리 DB 라 닫지 않는다)
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    setEmbedded(false);
  }

  testWidgets('시작 화면은 아무 준비 없이 그려진다', (t) async {
    await t.pumpWidget(const StartScreen());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('서버 원고는 3초, 그림 목록은 5초까지만 기다린다', () {
    expect(ScriptSync.startupWait, const Duration(seconds: 3));
    expect(artWait, const Duration(seconds: 5));
    expect(AppLang.values, isNotEmpty);
  });

  testWidgets('단독 앱 — 서버가 답하지 않아도 열린다', (t) => run(t, embed: false));
}
