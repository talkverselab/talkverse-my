// 자료 번호가 올라 회화 표를 다시 채워도 학습 기록이 남는지(사용자 12-26).
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/core/prefs.dart';
import 'package:burmese_universe/data/db/app_database.dart';
import 'package:burmese_universe/data/db/seed_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('다시 채운 뒤에도 배운 문장·즐겨찾기·복습 횟수·말하기 기록이 같은 문장에 남는다', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final loader = SeedLoader(db);
    await loader.seedIfNeeded();
    final prefs = await Prefs.getInstance();
    final bundled = await SeedLoader.bundledVersion();

    final before = await db.select(db.turns).get();
    final a = before[3], b = before[before.length ~/ 2];
    final when = DateTime(2026, 12, 1, 9);
    await db.into(db.userProgress).insert(UserProgressCompanion.insert(
        turnId: Value(a.id), learned: const Value(true), favorite: const Value(true), lastReviewed: Value(when), reviewCount: const Value(4)));
    await db.into(db.userProgress).insert(UserProgressCompanion.insert(turnId: Value(b.id), reviewCount: const Value(1)));
    // 새 자료에 없는 턴
    final gone = await db.into(db.turns).insert(TurnsCompanion.insert(level: 'R1', episodeId: const Value('gone'), num: 1, speaker: 'A', es: 'x'));
    await db.into(db.userProgress).insert(UserProgressCompanion.insert(turnId: Value(gone), learned: const Value(true)));
    // 옛 말하기 기록(턴 id 키)
    await prefs.setInt('speak_best_${a.id}', 3);

    await prefs.setInt(SeedLoader.kDbVersionKey, bundled - 1);
    await loader.seedIfNeeded();

    final after = {for (final t in await db.select(db.turns).get()) SeedLoader.turnKey(t): t};
    expect(after.length, before.length);
    final a2 = after[SeedLoader.turnKey(a)]!, b2 = after[SeedLoader.turnKey(b)]!;
    expect(a2.id, isNot(a.id)); // id 는 정말 바뀐다
    final got = {for (final p in await db.select(db.userProgress).get()) p.turnId: p};
    expect(got.keys.toSet(), {a2.id, b2.id}); // 없어진 턴 것만 버림
    expect(got[a2.id], UserProgressRow(turnId: a2.id, learned: true, favorite: true, lastReviewed: when, reviewCount: 4));
    expect(got[b2.id]!.reviewCount, 1);
    expect(prefs.getInt(SeedLoader.speakBestKey(a2)), 3);
    expect(prefs.containsKey('speak_best_${a.id}'), isFalse);

    // 한 번 더 채워도 그대로
    await prefs.setInt(SeedLoader.kDbVersionKey, bundled - 1);
    await loader.seedIfNeeded();
    expect((await db.select(db.userProgress).get()).length, 2);
    expect(prefs.getInt(SeedLoader.speakBestKey(a2)), 3);
  });

  test('자료 번호가 그대로여도 옛 말하기 기록을 옮기고, 더 높은 단계를 남긴다', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final loader = SeedLoader(db);
    await loader.seedIfNeeded();
    final prefs = await Prefs.getInstance();
    final t = (await db.select(db.turns).get()).first;
    await prefs.setInt('speak_best_${t.id}', 1);
    await prefs.setInt(SeedLoader.speakBestKey(t), 2);
    await loader.seedIfNeeded();
    expect(prefs.getInt(SeedLoader.speakBestKey(t)), 2);
    expect(prefs.containsKey('speak_best_${t.id}'), isFalse);
  });
}
