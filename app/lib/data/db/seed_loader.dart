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
    if (prefs.getInt(kDbVersionKey) == bundled) return;

    await _seedWords();
    await _seedVerbs();
    await _seedTurns();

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
    // 재시딩: 이전 버전 턴·진행 기록 제거 후 삽입 (turnId 재발급)
    await db.delete(db.userProgress).go();
    await db.delete(db.turns).go();
    if (batch.isNotEmpty) await db.batch((b) => b.insertAll(db.turns, batch));
  }

  Future<int> turnCount() => db.turns.count().getSingle();
  Future<int> verbCount() => db.verbs.count().getSingle();
  Future<int> wordCount() => db.words.count().getSingle();
}
