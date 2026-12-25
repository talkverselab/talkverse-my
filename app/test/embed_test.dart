// 통합 앱(Talkverse) 연결 — 에셋 경로 패키지 접두, 저장 키 my_ 접두와 단독 앱 옛 키·파일 1회 이전(2026-11-09, EMBED_GUIDE).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/core/embed_env.dart';
import 'package:burmese_universe/core/prefs.dart';
import 'package:burmese_universe/data/account.dart';
import 'package:burmese_universe/services/dialogue_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => setEmbedded(false));

  test('에셋 경로 — 단독은 그대로, 통합은 packages/burmese_universe/ 접두', () {
    expect(assetPath('assets/data/version.json'), 'assets/data/version.json');
    expect(unpackAsset('assets/data/version.json'), 'assets/data/version.json');
    setEmbedded(true);
    expect(assetPath('assets/data/version.json'), 'packages/burmese_universe/assets/data/version.json');
    expect(assetPath('packages/burmese_universe/assets/x.json'), 'packages/burmese_universe/assets/x.json'); // 두 번 붙이지 않음
    expect(unpackAsset('packages/burmese_universe/assets/data/version.json'), 'assets/data/version.json');
    expect(unpackAsset('packages/japanese_universe/assets/data/version.json'), isNull); // 다른 언어 패키지 에셋은 무시
    expect(unpackAsset('assets/data/version.json'), isNull); // 통합 앱 자체 에셋도 무시
  });

  test('회화 편 목록 — 통합 앱 매니페스트 키에서 접두를 떼고 우리 것만', () {
    setEmbedded(true);
    final keys = DialogueService.episodeKeysFrom([
      'packages/burmese_universe/assets/data/dialogues/R1/friends/b2.json',
      'packages/burmese_universe/assets/data/dialogues/R1/friends/b1.json',
      'packages/japanese_universe/assets/data/dialogues/R1/friends/x.json',
      'packages/burmese_universe/assets/data/version.json',
    ]);
    expect(keys, ['assets/data/dialogues/R1/friends/b1.json', 'assets/data/dialogues/R1/friends/b2.json']);
    expect(assetPath(keys.first), 'packages/burmese_universe/assets/data/dialogues/R1/friends/b1.json');
  });

  test('계정 client_id — 단독 my, 통합 talkverse (콜백 스킴은 talkverse.my 그대로)', () {
    expect(Account.clientId, 'my');
    setEmbedded(true);
    expect(Account.clientId, 'talkverse');
    expect(Account.scheme, 'talkverse.my');
  });

  test('단독 앱 — 옛 키(접두 없음)를 my_ 로 한 번 옮기고, 두 번째는 건드리지 않음', () async {
    SharedPreferences.setMockInitialValues({'achievements_v1': '{"x":1}', 'reading_aid': true, 'db_version': 3, 'memo:a:1': 'hi', 'learner_name': 'Mina'});
    final p = await Prefs.getInstance();
    final raw = await SharedPreferences.getInstance();
    expect(raw.getString('my_achievements_v1'), '{"x":1}');
    expect(raw.getBool('my_reading_aid'), true);
    expect(raw.getInt('my_db_version'), 3);
    expect(raw.containsKey('achievements_v1'), isFalse);
    expect(p.getString('learner_name'), 'Mina');
    expect(p.getKeys(), {'achievements_v1', 'reading_aid', 'db_version', 'memo:a:1', 'learner_name'});
    await raw.setString('other_lang_key', 'keep'); // 이전이 끝난 뒤 생긴 접두 없는 키(다른 언어 등)는 그대로
    await Prefs.getInstance();
    expect(raw.getString('other_lang_key'), 'keep');
    await p.clear(); // 우리 키만 지운다
    expect(raw.getString('other_lang_key'), 'keep');
    expect(p.getKeys(), isEmpty);
  });

  test('통합 앱 — 접두 없는 키(다른 패키지 것)는 옮기지 않고 my_ 키만 쓴다', () async {
    setEmbedded(true);
    SharedPreferences.setMockInitialValues({'achievements_v1': 'other', 'ja_achievements_v1': 'ja'});
    final p = await Prefs.getInstance();
    await p.setString('achievements_v1', 'mine');
    final raw = await SharedPreferences.getInstance();
    expect(raw.getString('achievements_v1'), 'other');
    expect(raw.getString('ja_achievements_v1'), 'ja');
    expect(raw.getString('my_achievements_v1'), 'mine');
  });

  test('단독 앱 — 옛 DB 파일·그림 폴더를 my_ 위치로 옮김(통합 앱은 안 옮김)', () async {
    final dir = Directory.systemTemp.createTempSync('mymig');
    addTearDown(() => dir.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    resetDataDirCache();
    File('${dir.path}/burmese_universe.sqlite').writeAsStringSync('db');
    Directory('${dir.path}/art').createSync();
    File('${dir.path}/art/index.json').writeAsStringSync('{}');

    setEmbedded(true);
    await migrateLegacyFiles();
    expect(File('${dir.path}/burmese_universe.sqlite').existsSync(), isTrue);

    setEmbedded(false);
    await migrateLegacyFiles();
    expect(dbName, 'my_burmese_universe');
    expect(File('${dir.path}/my_burmese_universe.sqlite').readAsStringSync(), 'db');
    expect(File('${dir.path}/burmese_universe.sqlite').existsSync(), isFalse);
    expect(File('${dir.path}/my/art/index.json').existsSync(), isTrue);
    expect(Directory('${dir.path}/art').existsSync(), isFalse);
    resetDataDirCache();
  });

  test('그림·자료 경로에 assetPath 가 빠진 곳이 없다(빠지면 통합 앱에서만 빈다)', () {
    final bad = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (RegExp(r'Image\.asset\(|AssetImage\(|rootBundle\.load').hasMatch(lines[i]) && !lines[i].contains('assetPath(')) bad.add('${f.path}:${i + 1}');
      }
    }
    expect(bad, isEmpty);
  });
}
