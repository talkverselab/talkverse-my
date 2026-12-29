import '../../core/embed_env.dart';
import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../../core/prefs.dart';

import '../../services/dialogue_service.dart';
import 'app_database.dart';

class SeedLoader {
  /// DB 업데이트 번호(2026-11-04, 일본어앱 방식): 번들 `assets/data/version.json` 의 `db` 와 저장된 번호가 다르면 단어·회화 DB 를 전부 다시 채운다.
  /// 데이터를 바꿀 때는 version.json 의 번호만 올린다. 옛 키(`db_seeded_v2`·`words_cliff_v1`)는 더 쓰지 않는다 —
  /// 옛 키만 있고 번호가 없는 설치는 "다시 채워야 함"으로 보고 옛 키를 지운다.
  static const kDbVersionKey = 'db_version';
  static const _legacyKeys = ['db_seeded_v2', 'words_cliff_v1'];

  final AppDatabase db;
  SeedLoader(this.db);

  Future<void> seedIfNeeded() async {
    final prefs = await Prefs.getInstance();
    final bundled = await bundledVersion();
    await _moveSpeakBest(prefs);
    if (prefs.getInt(kDbVersionKey) == bundled) return;

    // 한 트랜잭션 — 중간에 앱이 꺼지거나 실패하면 통째로 옛 상태로 남고 다음에 켤 때 다시 한다(mn 에서 옮김 12-29).
    await db.transaction(() async {
      await _seedWords();
      await _seedVerbs();
      await _seedTurns();
    });

    await prefs.setInt(kDbVersionKey, bundled);
    for (final k in _legacyKeys) {
      if (prefs.containsKey(k)) await prefs.remove(k);
    }
  }

  /// 번들 `assets/data/version.json` 의 `db`. 읽기 실패면 0.
  static Future<int> bundledVersion() async {
    try {
      final j = json.decode(await rootBundle.loadString(assetPath('assets/data/version.json'))) as Map<String, dynamic>;
      return (j['db'] as num).toInt();
    } catch (_) {
      return 0;
    }
  }

  static String? _s(dynamic v) {
    final t = '$v'.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _seedWords() async {
    final String raw;
    try {
      raw = await rootBundle.loadString(assetPath('assets/data/freq/lang_es_top.csv'));
    } catch (_) {
      return;
    }
    final rows = const CsvToListConverter(eol: '\n').convert(raw);
    final batch = <Insertable<WordRow>>[];
    // header: rank,word,pos,gender,ko,freq,cum_pct,region,cefr
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length < 9) continue;
      batch.add(WordsCompanion.insert(
        rank: Value(int.tryParse('${row[0]}') ?? 0),
        word: '${row[1]}',
        pos: Value(_s(row[2])),
        gender: Value(_s(row[3])),
        meaningKo: Value(_s(row[4])),
        freq: Value(double.tryParse('${row[5]}')),
        cumPct: Value(double.tryParse('${row[6]}')),
        region: Value(_s(row[7])),
        cefr: Value(_s(row[8])),
      ));
    }
    await db.delete(db.words).go(); // 옛 목록(손으로 만든 108개)이 남지 않게
    await db.batch((b) => b.insertAllOnConflictUpdate(db.words, batch));
  }

  Future<void> _seedVerbs() async {
    final Map<String, dynamic> data;
    try {
      final raw = await rootBundle.loadString(assetPath('assets/data/grammar/verbs_core.json'));
      data = json.decode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final verbs = (data['verbs'] as List?) ?? [];
    final batch = <Insertable<VerbRow>>[];
    for (final v in verbs.whereType<Map>()) {
      batch.add(VerbsCompanion.insert(
        infinitive: v['inf'] as String,
        group: v['group'] as String,
        meaningKo: Value(v['ko'] as String?),
        rank: Value(v['rank'] as int?),
        presentJson: Value(v['present'] != null ? json.encode(v['present']) : null),
        preteriteJson: Value(v['preterite'] != null ? json.encode(v['preterite']) : null),
      ));
    }
    await db.batch((b) => b.insertAllOnConflictUpdate(db.verbs, batch));
  }

  /// 회화 턴 시딩(2026-11-07 새 구조) — `DialogueService` 가 읽은 편 파일(`assets/data/dialogues/R*/<주제>/<편>.json`)을 Drift `turns` 에 넣는다.
  /// 「문장 말하기」·「문장 카드」·청크 검색·홈 「오늘의 학습」이 이 표를 쓴다(회화 리더는 DialogueService 를 직접 읽음).
  /// level = 구간(R1~R3), episodeId = 편 id, es = 미얀마어(`my`). 옛 L1.json 은 폐기.
  Future<void> _seedTurns() async {
    final all = await DialogueService.instance.readKo(); // 뜻은 한국어로 넣는다(화면 언어를 바꿔도 같은 값)
    final batch = <Insertable<TurnRow>>[];
    for (final d in all) {
      for (final t in d.turns) {
        batch.add(TurnsCompanion.insert(
          level: d.region,
          variety: const Value('my_MM'),
          episodeId: Value(d.id),
          num: t.num,
          speaker: t.speaker,
          es: t.tl,
          rd: Value(t.rd.isEmpty ? null : t.rd),
          ko: Value(t.ko.isEmpty ? null : t.ko),
          note: Value(t.note.isEmpty ? null : t.note),
          tagsJson: Value(t.tags.isEmpty ? null : json.encode(t.tags)),
        ));
      }
    }
    if (batch.isEmpty) return; // 편을 하나도 못 읽었으면 있던 턴·기록을 그대로 둔다
    // 다시 채우면 턴 id 가 새로 매겨진다 → 학습 기록을 (구간·편·턴 번호)로 기억했다가 새 id 에 되붙인다(사용자 12-26).
    // 한 트랜잭션이라 중간에 앱이 꺼지면 전부 옛 상태로 남는다.
    await db.transaction(() async {
      final saved = await _snapshotProgress();
      await db.delete(db.userProgress).go();
      await db.delete(db.turns).go();
      await db.batch((b) => b.insertAll(db.turns, batch));
      await _restoreProgress(saved);
    });
  }

  /// 자료를 다시 채워도 바뀌지 않는 턴 이름.
  static String turnKey(TurnRow t) => '${t.level}/${t.episodeId}/${t.num}';

  /// 「문장 말하기」 통과 단계 저장 키 — 턴 id 는 다시 채울 때 바뀌므로 쓰지 않는다.
  static String speakBestKey(TurnRow t) => '$_speakBest${turnKey(t)}';
  static const _speakBest = 'speak_best_';

  Future<Map<String, UserProgressRow>> _snapshotProgress() async {
    final byId = {for (final t in await db.select(db.turns).get()) t.id: t};
    return {
      for (final p in await db.select(db.userProgress).get())
        if (byId[p.turnId] != null) turnKey(byId[p.turnId]!): p,
    };
  }

  Future<void> _restoreProgress(Map<String, UserProgressRow> saved) async {
    if (saved.isEmpty) return;
    final rows = <UserProgressRow>[];
    for (final t in await db.select(db.turns).get()) {
      final p = saved[turnKey(t)];
      if (p != null) rows.add(p.copyWith(turnId: t.id)); // 없어진 턴의 기록만 버린다
    }
    await db.batch((b) => b.insertAll(db.userProgress, rows));
  }

  /// 옛 말하기 기록(`speak_best_<턴 id>`)을 [speakBestKey] 로 옮긴다 — 턴을 지우기 전에, 번호가 같은 켜기에서도. 옮길 것이 없으면 표를 읽지 않는다.
  Future<void> _moveSpeakBest(Prefs prefs) async {
    final old = <int, String>{};
    for (final k in prefs.getKeys()) {
      if (!k.startsWith(_speakBest)) continue;
      final id = int.tryParse(k.substring(_speakBest.length));
      if (id != null) old[id] = k;
    }
    if (old.isEmpty) return;
    for (final t in await db.select(db.turns).get()) {
      final k = old[t.id];
      if (k == null) continue;
      final v = prefs.getInt(k) ?? 0, to = speakBestKey(t);
      if (v > (prefs.getInt(to) ?? 0)) await prefs.setInt(to, v);
      await prefs.remove(k);
    }
  }

  Future<int> turnCount() => db.turns.count().getSingle();
  Future<int> verbCount() => db.verbs.count().getSingle();
  Future<int> wordCount() => db.words.count().getSingle();
}
