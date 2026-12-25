import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import 'dialogue_service.dart';
import 'learner_prefs.dart';
import 'tts_service.dart';

/// 회화 턴의 녹음 음성(Azure → `tools/tts/pack.py` → R2 `audio/my/<편>/<턴>_<m|f>.mp4`) — 있으면 녹음, 없으면 기기 TTS.
/// 사용자 지시 2026-11-22(uk 경유) 「음성이 없는 건 TTS 로」 — 일본어앱 `DialogueAudio` 를 줄여 옮김(기기에 내려받지 않고 주소로 재생).
///
/// 목록 = `GET /art/my/audio/manifest` → items[{episode, turn, voice(m·f), key, ms, text}], 앱 실행마다 처음 한 번 받는다.
/// 서버 목록에 없는 턴, 대사가 바뀌어 목록의 `text` 와 지금 턴의 미얀마어가 다른 턴, 재생 실패 → 기기 TTS.
/// 기기에 미얀마어(my-MM) TTS 음성이 없으면 TTS 줄은 소리 없이 넘어간다 — 리더 위에 안내 한 줄(`TtsService.available`).
class DialogueAudio {
  DialogueAudio._();
  static final DialogueAudio instance = DialogueAudio._();

  static const manifestUrl = 'https://auth.talkverse.uk/art/my/audio/manifest';

  String _base = 'https://auth.talkverse.uk/art/';
  Map<String, Map<int, Map<String, ({String key, int ms, String text})>>> _index = {};
  Future<void>? _loading;
  AudioPlayer? _player;
  Completer<void>? _wait;
  int _gen = 0;

  static String _norm(String s) =>
      // 철자만 바로잡은 줄(အံ့သြ → အံ့ဩ, 12-26)은 소리가 같으므로 옛 녹음을 그대로 쓴다
      s.replaceAll('အံ့သြ', 'အံ့ဩ').replaceAll(RegExp(r'\([^)]*\)|（[^）]*）|\{[a-z_]+\}'), '').replaceAll(RegExp(r'[\s…။၊!?.,~♪「」' "'" r'"]'), '');

  Future<void> _load() => _loading ??= () async {
        try {
          final r = await http.get(Uri.parse('$manifestUrl?t=${DateTime.now().millisecondsSinceEpoch ~/ 600000}'),
              headers: {'User-Agent': 'talkverse-my-app'}).timeout(const Duration(seconds: 10));
          if (r.statusCode != 200) return;
          final m = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          _base = (m['base'] as String?) ?? _base;
          final idx = <String, Map<int, Map<String, ({String key, int ms, String text})>>>{};
          for (final it in (m['items'] as List? ?? const [])) {
            final e = it as Map<String, dynamic>;
            idx.putIfAbsent('${e['episode']}', () => {}).putIfAbsent((e['turn'] as num).toInt(), () => {})['${e['voice']}'] =
                (key: '${e['key']}', ms: (e['ms'] as num?)?.toInt() ?? 4000, text: '${e['text'] ?? ''}');
          }
          _index = idx;
        } catch (e) {
          debugPrint('DialogueAudio: 목록 실패 $e');
          _loading = null; // 다음에 다시
        }
      }();

  /// 이 턴에 쓸 녹음(없거나 대사가 바뀌었으면 null).
  Future<({String key, int ms, String text})?> line(String episodeId, DialogueTurn t) => lineOf(episodeId, t.num, t.tl);

  /// 편·턴 번호·대사로 찾기 — 회화 턴이 아닌 녹음(성조연습 낱말 = 편 `tone_drill`)도 같은 목록에서 찾는다.
  Future<({String key, int ms, String text})?> lineOf(String episodeId, int num, String tl) async {
    await _load();
    final v = _index[episodeId]?[num];
    final l = v?[LearnerPrefs.gender.value == 'female' ? 'f' : 'm'] ?? v?['m'] ?? v?['f'];
    if (l == null) return null;
    if (l.text.isNotEmpty && _norm(l.text) != _norm(tl)) return null;
    return l;
  }

  /// 녹음을 끝까지 재생. 녹음이 없거나 실패하면 false(부르는 쪽이 TTS 로).
  Future<bool> play(String episodeId, DialogueTurn t, {double rate = 1.0}) => playOf(episodeId, t.num, t.tl, rate: rate);

  Future<bool> playOf(String episodeId, int num, String tl, {double rate = 1.0}) async {
    final my = ++_gen;
    final l = await lineOf(episodeId, num, tl);
    if (l == null || my != _gen) return false;
    try {
      await TtsService.instance.stop();
      final p = _player ??= AudioPlayer();
      await p.stop();
      _wait?.complete();
      final done = _wait = Completer<void>();
      final sub = p.onPlayerComplete.listen((_) {
        if (!done.isCompleted) done.complete();
      });
      try {
        await p.setPlaybackRate(rate);
        await p.play(UrlSource('$_base${l.key}')).timeout(const Duration(seconds: 12));
        if (my != _gen) return true;
        await p.setPlaybackRate(rate);
        await done.future.timeout(Duration(milliseconds: (l.ms / rate).round() + 6000), onTimeout: () {});
      } finally {
        await sub.cancel();
      }
      return true;
    } catch (e) {
      debugPrint('DialogueAudio: 재생 실패 $episodeId/$num $e');
      return false;
    }
  }

  Future<void> stop() async {
    _gen++;
    final w = _wait;
    if (w != null && !w.isCompleted) w.complete();
    try {
      await _player?.stop();
    } catch (_) {}
    await TtsService.instance.stop();
  }
}

/// 턴 하나 읽기: 녹음이 있으면 녹음, 없으면 기기 TTS(화자 성별).
Future<void> speakTurn(Dialogue d, DialogueTurn t, {double rate = 1.0}) async {
  if (await DialogueAudio.instance.play(d.id, t, rate: rate)) return;
  final s = t.tl.replaceAll(RegExp(r'\([^)]*\)'), '').replaceAll(RegExp(r'\{[a-z_]+\}'), '').trim();
  await TtsService.instance.speakAs(s, gender: d.voiceGender(t.speaker), rate: rate * 0.45);
}
