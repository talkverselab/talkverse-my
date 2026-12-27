import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import 'content_sync.dart';
import 'dialogue_service.dart';
import 'learner_prefs.dart';
import 'tts_service.dart';

/// 회화 턴의 녹음 음성(Azure → `tools/tts/pack.py` → R2 `audio/my/<편>/<턴>_<m|f>.mp4`) — 있으면 녹음, 없으면 기기 TTS.
/// 사용자 지시 2026-11-22(uk 경유) 「음성이 없는 건 TTS 로」 — 일본어앱 `DialogueAudio` 를 줄여 옮김— 기기에 받아 둔 파일이 있으면 파일로, 없으면 주소로 재생(12-27).
///
/// 목록 = `GET /art/my/audio/manifest` → items[{episode, turn, voice(m·f), key, ms, text}], `ContentSync` 가 켤 때 받아 기기에도 남긴다.
/// 서버 목록에 없는 턴, 대사가 바뀌어 목록의 `text` 와 지금 턴의 미얀마어가 다른 턴, 재생 실패 → 기기 TTS.
/// 기기에 미얀마어(my-MM) TTS 음성이 없으면 TTS 줄은 소리 없이 넘어간다 — 리더 위에 안내 한 줄(`TtsService.available`).
class DialogueAudio {
  DialogueAudio._();
  static final DialogueAudio instance = DialogueAudio._();

  AudioPlayer? _player;
  Completer<void>? _wait;
  int _gen = 0;

  static String _norm(String s) =>
      // 철자만 바로잡은 줄(အံ့သြ → အံ့ဩ, 12-26)은 소리가 같으므로 옛 녹음을 그대로 쓴다
      s.replaceAll('အံ့သြ', 'အံ့ဩ').replaceAll(RegExp(r'\([^)]*\)|（[^）]*）|\{[a-z_]+\}'), '').replaceAll(RegExp(r'[\s…။၊!?.,~♪「」' "'" r'"]'), '');

  /// 이 턴에 쓸 녹음(없거나 대사가 바뀌었으면 null).
  Future<AudioLine?> line(String episodeId, DialogueTurn t) => lineOf(episodeId, t.num, t.tl);

  /// 편·턴 번호·대사로 찾기 — 회화 턴이 아닌 녹음(성조연습 낱말 = 편 `tone_drill`)도 같은 목록에서 찾는다.
  Future<AudioLine?> lineOf(String episodeId, int num, String tl) async {
    await ContentSync.instance.ensureAudio();
    final v = ContentSync.instance.audioIndex[episodeId]?[num];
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
        final url = '${ContentSync.instance.base}/${l.key}';
        final f = ContentSync.instance.localFile(url); // 기기에 받아 둔 것이 있으면 그것(12-27)
        await p.play(f != null ? DeviceFileSource(f.path) : UrlSource(url)).timeout(const Duration(seconds: 12));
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
