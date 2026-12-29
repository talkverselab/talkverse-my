import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../core/platform.dart';

/// flutter_tts 기반 — 시스템 de-DE voice 사용.
///
/// 화자별 음성: 기기에 남/여 de 보이스가 있으면 voice 전환,
/// 없으면 피치(남 0.72 / 여 1.12)로 구분한다.
class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  static const String locale = 'my-MM';

  /// 눌렀는데 이 기기에 미얀마어 음성이 없을 때 하나씩 늘어난다 — 앱 틀이 듣고 한 줄로 알린다(mn 에서 옮김 12-29).
  static final noAudio = ValueNotifier<int>(0);

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  String? _speaking;

  Map<String, String>? _maleVoice;
  Map<String, String>? _femaleVoice;
  bool _voicesScanned = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    if (isIOS) {
      // 무음 스위치가 켜져 있어도 재생되게, 다른 앱 소리는 잠시 줄이게
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.duckOthers,
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        ],
        IosTextToSpeechAudioMode.spokenAudio,
      );
    }
    await _tts.setLanguage(locale);
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    _tts.setCompletionHandler(() => _speaking = null);
    _tts.setCancelHandler(() => _speaking = null);
    _tts.setErrorHandler((msg) => _speaking = null);
    _initialized = true;
  }

  /// de 보이스 중 이름에 male/female 힌트가 있는 것을 1회 스캔.
  Future<void> _scanVoices() async {
    if (_voicesScanned) return;
    _voicesScanned = true;
    try {
      final voices = await _tts.getVoices;
      if (voices is! List) return;
      for (final v in voices) {
        if (v is! Map) continue;
        final name = (v['name'] ?? '').toString();
        final vLocale = (v['locale'] ?? '').toString();
        if (!vLocale.toLowerCase().startsWith('my')) continue;
        final lower = name.toLowerCase();
        final voice = {'name': name, 'locale': vLocale};
        // 안드로이드는 이름에 male/female 이 들어 있고, iOS 는 gender 필드로 준다.
        final gender = (v['gender'] ?? '').toString().toLowerCase();
        final isFemale = gender == 'female' || lower.contains('female');
        final isMale = gender == 'male' ||
            (lower.contains('male') && !lower.contains('female'));
        if (_maleVoice == null && isMale) _maleVoice = voice;
        if (_femaleVoice == null && isFemale) _femaleVoice = voice;
      }
    } catch (_) {
      // 보이스 목록 실패 시 피치 폴백만 사용
    }
  }

  bool? _available;

  /// 기기에 미얀마어(my-MM) TTS 음성이 있는가(앱 실행마다 한 번 확인). 없으면 TTS 줄은 소리가 나지 않는다.
  Future<bool> available() async {
    if (_available == true) return true; // 없다는 답은 기억하지 않는다 — 음성을 깔고 돌아오면 바로 소리가 난다
    try {
      final r = await _tts.isLanguageAvailable(locale);
      _available = r == true || r == 1;
    } catch (_) {
      _available = true; // 확인할 수 없으면 안내를 띄우지 않는다
    }
    return _available!;
  }

  bool isSpeaking(String text) => _speaking == text;

  Future<void> speak(String text) async {
    if (!await available()) {
      noAudio.value++;
      return;
    }
    await _speakWith(text, null, 1.0);
  }

  /// 화자 성별에 맞춰 읽기. gender: 'male' | 'female'
  /// rate: 말 속도(기본 0.45) — 회화 재생 패널의 속도 칩이 바꾼다.
  Future<void> speakAs(String text, {required String gender, double? rate}) async {
    // 속도 없이 부르는 곳 = 사람이 누른 듣기. 회화 연속 재생(rate 있음)은 재생 화면이 따로 안내한다.
    if (rate == null && !await available()) {
      noAudio.value++;
      return;
    }
    await _scanVoices();
    final male = gender == 'male';
    final voice = male ? _maleVoice : _femaleVoice;
    final pitch = voice != null ? 1.0 : (male ? 0.72 : 1.12);
    await _speakWith(text, voice, pitch, rate: rate);
  }

  Future<void> _speakWith(
      String text, Map<String, String>? voice, double pitch, {double? rate}) async {
    await _ensureInit();
    await _tts.stop();
    await _tts.setSpeechRate(rate ?? 0.45);
    if (voice != null) {
      await _tts.setVoice(voice);
    } else {
      await _tts.setLanguage(locale);
    }
    await _tts.setPitch(pitch);
    _speaking = text;
    // `{name}`·`{city}` 같은 자리표시(회화 편 파일의 학습자 변수)는 읽지 않는다
    await _tts.speak(text.contains('{') ? text.replaceAll(RegExp(r'\s?\{[a-z_]+\}'), '').trim() : text);
  }

  Future<void> stop() async {
    await _tts.stop();
    _speaking = null;
  }
}
