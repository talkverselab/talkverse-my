import '../core/embed_env.dart';

import 'dart:convert';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/services.dart' show rootBundle;

import '../data/db/app_database.dart';
import '../main.dart' show appDb;

/// 단어장(Drift `words` 표 = 절벽 1,500단어) 조회 — 문장 레마 칩용(2026-11-04, 일본어앱 `WordService.byLemmas` 의 미얀마어판).
/// 미얀마어는 활용이 없어 기본형 = 표면형이므로 `word` 칸과 그대로 맞춘다.
class WordService {
  WordService._();
  static final WordService instance = WordService._();

  /// 테스트에서 메모리 DB 를 꽂는 자리. 없으면 앱 전역 `appDb`.
  AppDatabase? dbOverride;
  AppDatabase get _db => dbOverride ?? appDb;

  Map<String, String>? _readings;

  /// 단어 → 라틴 읽기(번들 `freq/word_readings_my.json`, `tools/word_readings.py`). `words` 표에 읽기 칸이 없어 따로 둔다. 읽기 실패면 빈 맵.
  Future<Map<String, String>> readings() async {
    if (_readings != null) return _readings!;
    try {
      final j = json.decode(await rootBundle.loadString(assetPath('assets/data/freq/word_readings_my.json'))) as Map<String, dynamic>;
      return _readings = j.map((k, v) => MapEntry(k, '$v'));
    } catch (_) {
      return _readings = const {};
    }
  }

  /// 단어장 전체(순위 순). DB 가 아직 없으면 빈 목록.
  Future<List<WordRow>> all() async {
    try {
      return await (_db.select(_db.words)..orderBy([(w) => OrderingTerm.asc(w.rank)])).get();
    } catch (_) {
      return const [];
    }
  }

  /// 기본형 목록 → {기본형: 단어 행}. 같은 어형이 여럿이면 순위가 높은(작은) 것. DB 가 아직 없으면(테스트·초기화 전) 빈 맵.
  Future<Map<String, WordRow>> byLemmas(Iterable<String> bases) async {
    final keys = bases.where((b) => b.isNotEmpty).toSet().toList();
    if (keys.isEmpty) return const {};
    final List<WordRow> rows;
    try {
      rows = await (_db.select(_db.words)..where((w) => w.word.isIn(keys))).get();
    } catch (_) {
      return const {};
    }
    final out = <String, WordRow>{};
    for (final r in rows) {
      final prev = out[r.word];
      if (prev == null || r.rank < prev.rank) out[r.word] = r;
    }
    return out;
  }
}
