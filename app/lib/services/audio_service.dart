import '../core/embed_env.dart';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../core/platform.dart';

class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final AudioPlayer _player = AudioPlayer();
  Map<String, String> _wordMap = const {};
  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    if (isIOS) {
      // 무음 스위치에서도 학습 음성이 나오게
      await AudioPlayer.global.setAudioContext(AudioContext(
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {AVAudioSessionOptions.duckOthers},
        ),
        android: const AudioContextAndroid(),
      ));
    }
    try {
      final raw = await rootBundle.loadString(assetPath('assets/data/audio_manifest.json'));
      final data = json.decode(raw) as Map<String, dynamic>;
      final words = (data['words'] as Map<String, dynamic>?) ?? {};
      _wordMap = words.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      _wordMap = const {};
    }
    _loaded = true;
  }

  bool hasWord(String word) {
    return _wordMap.containsKey(word);
  }

  Future<bool> playWord(String word) async {
    await ensureLoaded();
    final path = _wordMap[word];
    if (path == null) return false;
    // AudioCache 는 기본 접두 'assets/' 를 붙인다 — 통합 앱이면 접두 없는 캐시로 `packages/burmese_universe/assets/…` 전체 경로를 준다(2026-11-09)
    final full = path.startsWith('assets/') ? path : 'assets/$path';
    final rel = embedded ? assetPath(full) : full.substring('assets/'.length);
    if (embedded && _player.audioCache.prefix.isNotEmpty) _player.audioCache = AudioCache(prefix: '');
    try {
      await _player.stop();
      await _player.play(AssetSource(rel));
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> stop() => _player.stop();

  Future<void> dispose() async {
    await _player.dispose();
  }
}
