// DB 업데이트 번호(version.json `db`) — 번들 번호와 저장 번호가 다르면 단어·회화를 전부 다시 채우고, 옛 키(db_seeded_v2·words_cliff_v1)는 지운다.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/core/prefs.dart';
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/data/db/seed_loader.dart';
import 'package:burmese_universe/services/dialogue_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('번들 version.json 의 db 번호를 읽는다', () async {
    expect(await SeedLoader.bundledVersion(), greaterThanOrEqualTo(1));
  });

  test('옛 키만 있는 설치 → 번호 없음 → 다시 채우고 옛 키 제거, 같은 번호면 건너뜀', () async {
    SharedPreferences.setMockInitialValues({'db_seeded_v2': true, 'words_cliff_v1': true});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final loader = SeedLoader(db);
    final bundled = await SeedLoader.bundledVersion();

    await loader.seedIfNeeded();
    final prefs = await Prefs.getInstance(); // my_ 접두 저장(2026-11-09) — 옛 키는 이전된 뒤 SeedLoader 가 지운다
    expect(prefs.getInt(SeedLoader.kDbVersionKey), bundled);
    expect(prefs.containsKey('db_seeded_v2'), isFalse);
    expect(prefs.containsKey('words_cliff_v1'), isFalse);
    final words = await loader.wordCount();
    final turns = await loader.turnCount();
    expect(words, 1497); // 절벽 1,500 + uk 세션 보충 19(rank 3001~) − 뺀 22(비속어·깎아내리는 말·겹친 낱말, 12-25·12-26)
    // 회화 턴 = 편 파일 전부(dialogues/R*/, 2026-11-07) — 편 수는 작가 세션이 늘리므로 DialogueService 와 같은지만
    await DialogueService.instance.ensureLoaded();
    expect(turns, DialogueService.instance.turnTotal);
    expect(turns, greaterThanOrEqualTo(6 * 6));
    final rows = await db.select(db.turns).get();
    expect(rows.map((r) => r.level).toSet(), DialogueService.instance.regions.toSet());
    expect(rows.map((r) => r.episodeId).toSet(), DialogueService.instance.all.map((d) => d.id).toSet());
    expect(rows.every((r) => r.es.isNotEmpty && (r.ko ?? '').isNotEmpty), isTrue);

    // 번호가 다르면(앱 업데이트) 전부 다시 — 중복 없이 같은 수
    await prefs.setInt(SeedLoader.kDbVersionKey, bundled - 1);
    await loader.seedIfNeeded();
    expect(await loader.wordCount(), words);
    expect(await loader.turnCount(), turns);
    expect(prefs.getInt(SeedLoader.kDbVersionKey), bundled);

    // 같은 번호면 건너뜀(표를 비워 두고 불러도 그대로)
    await db.delete(db.words).go();
    await loader.seedIfNeeded();
    expect(await loader.wordCount(), 0);
  });
}
