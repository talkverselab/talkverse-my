import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import '../core/prefs.dart';

import 'content_sync.dart';
import 'learner_prefs.dart';

/// 단어 그림(talkverse.uk 공용 그림 저장소) — 2026-11-03.
///
/// talkverse.uk 세션이 Cloudflare 에 올린 공개 API(인증 없음) — 일본어앱에서 옮김(2026-11-03). 미얀마어 세트는 아직 0장(그림 없으면 이모지 장면 카드):
/// - 목록 `GET https://auth.talkverse.uk/art/my/manifest?level=R1` (level 생략 = 전체)
///   → `{lang, level, count, base, items:[{id, rank, level, word, reading, ko, en, pos, key_1024, key_512}]}`
/// - 그림 = `base + key` (512·1024 webp, 1년 캐시). 
/// 매니페스트는 Prefs 에 하루 캐시하고, 없으면 그림 없이 카드가 그대로 나온다(실패해도 화면은 멀쩡해야 한다).
/// 장면 컷(2026-11-04): `GET /art/my/scene/manifest?episode=<편id>` → `{base, items:[{episode, cut, key_1168, key_584}]}`, 턴 → 컷은 [cutNo].
/// 시작 때 `ContentSync` 가 받아 둔 전체 장면 색인을 먼저 보고, 없을 때만 편 단위로 네트워크. 학습자가 여자면 `<편id>_f` 컷을 먼저 찾는다.
class ArtService {
  ArtService._();
  static final ArtService instance = ArtService._();

  static const manifestUrl = 'https://auth.talkverse.uk/art/my/manifest';
  static const sceneManifestUrl = 'https://auth.talkverse.uk/art/my/scene/manifest';
  final Map<String, Map<int, String>> _scene = {}; // 편id(:L) → {컷 → 주소}
  final Map<String, Future<void>> _sceneLoading = {};
  static const _prefKey = 'art_manifest_my_v1';
  static const _prefAt = 'art_manifest_my_at';
  static const _ttl = Duration(hours: 24);

  String _base = '';
  final Map<String, String> _byWord = {}; // word → key_512
  /// 단어표에서 철자를 바로잡은 낱말 → 서버 그림 목록에 있는 옛 철자(12-26).
  static const _oldSpelling = {'တစ်ခုခု': 'တခုခု', 'ဥက္ကဋ္ဌ': 'ဥက္ကဌ'};
  Future<void>? _loading;
  bool get isLoaded => _byWord.isNotEmpty;

  /// 단어(표제어)가 정확히 맞는 512px 그림 주소. 없으면 null.
  /// 순위로는 찾지 않는다 — 그림 목록의 순위가 낱말표와 달라 엉뚱한 그림이 붙는다(ကို → 모힝가, uk 12-26).
  Future<String?> urlFor(String word) async {
    await _ensure();
    final key = _byWord[word] ?? _byWord[_oldSpelling[word]];
    if (key == null || _base.isEmpty) return null;
    return _base.endsWith('/') ? '$_base$key' : '$_base/$key';
  }

  /// 문장 안에 들어 있는 그림 단어 중 가장 긴 것의 그림. 핵심 단어에 그림이 없을 때의 보조.
  Future<MapEntry<String, String>?> urlInText(String text) async {
    await _ensure();
    if (_base.isEmpty || text.isEmpty) return null;
    String? best;
    // 미얀마 문자 — 우리 데이터는 낱말 사이를 띄어 쓰므로 낱말 단위로 맞춘다(부분 문자열이면 짧은 음절이 긴 낱말에 걸린다).
    final words = text.split(RegExp(r'[\s။၊?!.,(){}"]+')).where((w) => w.isNotEmpty).toSet();
    for (final w in _byWord.keys) {
      if (w.runes.length < 2 || !words.contains(w)) continue;
      if (best == null || w.length > best.length) best = w;
    }
    if (best == null) return null;
    final key = _byWord[best]!;
    return MapEntry(best, _base.endsWith('/') ? '$_base$key' : '$_base/$key');
  }

  /// 대사 [turnNum](1부터)에 보일 컷 번호 — 대사 [total]줄을 컷 [cuts]장으로 고르게 나눈다(모든 앱 같은 규칙, 12-26).
  /// 그림은 대화 전체를 넷으로 나눠 그렸다. 두 줄에 한 컷씩 넘기면 12줄짜리 편은 그림이 대사보다 앞서간다. 8줄·4컷은 두 줄에 한 컷 그대로.
  static int cutNo(int turnNum, int total, int cuts) => total < 1 ? 1 : ((turnNum - 1) * cuts ~/ total + 1).clamp(1, cuts);

  /// [cuts](컷 번호 → 주소) 가운데 이 대사의 것. 빠진 번호면 가장 가까운 컷, 하나도 없으면 null.
  static String? pickCut(Map<int, String> cuts, int turnNum, int total) {
    if (cuts.isEmpty) return null;
    final n = cutNo(turnNum, total, cuts.keys.reduce((a, b) => a > b ? a : b));
    return cuts[n] ?? cuts[cuts.keys.reduce((a, b) => (a - n).abs() <= (b - n).abs() ? a : b)];
  }

  /// 편의 장면 컷 — [total] = 그 편의 대사 줄 수. 편에 컷이 하나도 없으면 null.
  /// 학습자 성별이 여자면 여자판 컷(`<편id>_f`)을 먼저(컷 수도 여자판 것으로) — 없으면 기본 컷.
  Future<String?> sceneCut(String episodeId, int turnNum, {required int total, bool large = false}) async {
    if (LearnerPrefs.isFemale) {
      final f = pickCut(await _sceneCuts('${episodeId}_f', large: large), turnNum, total);
      if (f != null) return f;
    }
    return pickCut(await _sceneCuts(episodeId, large: large), turnNum, total);
  }

  Future<Map<int, String>> _sceneCuts(String episodeId, {bool large = false}) async {
    final key = '$episodeId${large ? ':L' : ''}';
    if (_scene.containsKey(key)) return _scene[key]!;
    // 시작 때 받아 둔 전체 장면 매니페스트(ContentSync) — 편마다 네트워크를 타지 않는다
    final idx = ContentSync.instance.sceneIndex[episodeId];
    if (idx != null && idx.isNotEmpty) {
      final b = ContentSync.instance.base;
      return _scene[key] = {for (final e in idx.entries) e.key: '$b/${e.value}'};
    }
    await (_sceneLoading[key] ??= () async {
      final out = <int, String>{};
      try {
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
        try {
          final req = await client.getUrl(Uri.parse('$sceneManifestUrl?episode=${Uri.encodeQueryComponent(episodeId)}'));
          req.headers.set(HttpHeaders.userAgentHeader, 'talkverse-my/0.1');
          final res = await req.close().timeout(const Duration(seconds: 12));
          if (res.statusCode == 200) {
            final j = json.decode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
            final base = (j['base'] as String? ?? '').replaceAll(RegExp(r'/$'), '');
            for (final it in (j['items'] as List? ?? const [])) {
              final m = it as Map<String, dynamic>;
              final k = (large ? m['key_1168'] : m['key_584']) as String? ?? m['key_1168'] as String?;
              final cut = m['cut'];
              if (k != null && cut is int && base.isNotEmpty) out[cut] = '$base/$k';
            }
          }
        } finally {
          client.close(force: true);
        }
      } catch (e) {
        debugPrint('ArtService: scene manifest 실패 $episodeId $e');
      }
      _scene[key] = out;
    }());
    return _scene[key] ?? const {};
  }

  /// 로드 없이 즉시 조회(이미 받아 둔 경우만).
  String? urlForSync(String word) {
    final key = _byWord[word] ?? _byWord[_oldSpelling[word]];
    if (key == null || _base.isEmpty) return null;
    return _base.endsWith('/') ? '$_base$key' : '$_base/$key';
  }

  Future<void> _ensure() => _loading ??= _load();

  Future<void> _load() async {
    final prefs = await Prefs.getInstance();
    final at = prefs.getInt(_prefAt) ?? 0;
    final cached = prefs.getString(_prefKey);
    final fresh = DateTime.now().millisecondsSinceEpoch - at < _ttl.inMilliseconds;
    if (cached != null && fresh && _apply(cached)) return;
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final req = await client.getUrl(Uri.parse(manifestUrl));
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        if (_apply(body)) {
          await prefs.setString(_prefKey, body);
          await prefs.setInt(_prefAt, DateTime.now().millisecondsSinceEpoch);
          client.close();
          return;
        }
      }
      client.close();
    } catch (e) {
      debugPrint('ArtService: manifest 실패 $e');
    }
    if (cached != null) _apply(cached); // 오래된 캐시라도 쓴다
  }

  /// 시험용 — 그림 목록을 바로 넣는다.
  @visibleForTesting
  void setForTest(String manifest) {
    _apply(manifest);
    _loading = Future.value();
  }

  bool _apply(String body) {
    try {
      final j = json.decode(body) as Map<String, dynamic>;
      final base = j['base'] as String? ?? '';
      final items = j['items'] as List<dynamic>? ?? const [];
      if (base.isEmpty || items.isEmpty) return false;
      _base = base;
      _byWord.clear();
      for (final it in items) {
        final m = it as Map<String, dynamic>;
        final key = m['key_512'] as String? ?? m['key_1024'] as String?;
        if (key == null) continue;
        final w = m['word'] as String?;
        if (w != null && w.isNotEmpty) _byWord[w] = key;
      }
      return _byWord.isNotEmpty;
    } catch (e) {
      debugPrint('ArtService: manifest 파싱 실패 $e');
      return false;
    }
  }
}
