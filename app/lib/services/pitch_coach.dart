import '../core/l10n.dart';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:talkverse_pitch/talkverse_pitch.dart';

import '../core/embed_env.dart';
import '../core/prefs.dart';
import 'my_letters.dart' show MyTone;
import 'pcm_recorder.dart';

/// 성조 글자(자료의 l·h·c·s) → [MyTone].
MyTone toneOf(String k) => switch (k) { 'h' => MyTone.high, 'c' => MyTone.creaky, 's' => MyTone.stopped, _ => MyTone.low };

/// 목표 성조의 대표 모양(평소 음높이 기준 반음, 20점) — 그림과 참고 점수에 같이 쓴다.
/// 낮은 = 낮고 평평하게 길게 · 높은 = 높게 길게, 끝이 내려감 · 삐걱 = 높게 시작해 짧게 뚝 떨어짐 · 막힌 = 높게 아주 짧게.
List<double> idealTone(MyTone t) {
  final k = switch (t) {
    MyTone.low => [-3.0, -3.5, -3.5],
    MyTone.high => [3.5, 3.5, 3.0, 0.5],
    MyTone.creaky => [4.0, 3.0, 0.0],
    MyTone.stopped => [4.5, 4.0],
  };
  return [
    for (var i = 0; i < 20; i++)
      () {
        final p = i / 19 * (k.length - 1), j = p.floor().clamp(0, k.length - 2);
        return k[j] + (k[j + 1] - k[j]) * (p - j);
      }()
  ];
}

/// 목표 길이(초, 어림) — 낮은·높은은 길고, 삐걱은 짧고, 막힌은 가장 짧다. 그래프 너비와 길이 안내에 쓴다.
double idealSeconds(MyTone t) => switch (t) { MyTone.low => 0.30, MyTone.high => 0.32, MyTone.creaky => 0.16, MyTone.stopped => 0.10 };

/// 성조연습 자료 한 낱말(tools/build_tone_drill.py → assets/data/tone_drill.json).
class DrillWord {
  DrillWord(this.n, this.my, this.rd, this.ko, this.tones);

  /// 낱말 번호 — 본보기 녹음(편 `tone_drill`)의 턴 번호.
  final int n;
  final String my, rd, ko;

  /// 음절별 성조.
  final List<MyTone> tones;
  String get cell => tones.map((t) => t.name[0]).join('-');
  factory DrillWord.fromJson(Map<String, dynamic> j) => DrillWord(j['n'], j['my'], j['rd'] ?? '', j['ko'], [for (final t in j['t']) toneOf(t as String)]);
}

class DrillSentence {
  DrillSentence(this.ep, this.turn, this.my, this.rd, this.ko, this.ref);
  final String ep, my, rd, ko;
  final int turn;

  /// 기준 음성 곡선(가운뎃값 기준 반음 50점).
  final Contour ref;
  factory DrillSentence.fromJson(Map<String, dynamic> j) => DrillSentence(j['ep'], j['turn'], j['my'], j['rd'] ?? '', j['ko'],
      Contour([for (final v in j['ref']['st']) (v as num).toDouble()], (j['ref']['dur'] as num).toDouble()));
}

/// 묶음 = 낱말 4개(처음 2개 → 3개 → 4개) + 문장.
class DrillRound {
  DrillRound(this.words, this.sentence);
  final List<DrillWord> words;
  final DrillSentence sentence;
}

/// 메뉴 한 줄 = 성조 조합(낮은+낮은, 낮은+높은 …) — 묶음 1~3개.
class DrillCombo {
  DrillCombo(this.cell, this.rounds);

  /// 'l-h' 처럼 앞·뒤 성조 글자.
  final String cell;
  final List<DrillRound> rounds;
  List<MyTone> get tones => [for (final k in cell.split('-')) toneOf(k)];
  List<DrillWord> get words => [for (final r in rounds) ...r.words];
}

class ToneDrillData {
  ToneDrillData(this.combos);
  final List<DrillCombo> combos;
}

/// 낱말 한 번 말한 결과 — 음절별 내 곡선·길이와 참고 점수. 판정(맞다·틀리다)은 하지 않는다.
class WordResult {
  const WordResult(this.contours, this.seconds, this.score);
  static const none = WordResult([], [], null);

  /// 음절별 내 곡선(평소 음높이 기준 반음 20점). 못 뽑은 음절은 null.
  final List<Contour?> contours;

  /// 음절별 소리 난 길이(초).
  final List<double> seconds;

  /// 목표 모양과 닮은 정도 0~1(참고용) — 음높이 모양만 본다. 길이·목소리 질은 들어 있지 않다.
  final double? score;
  bool get valid => contours.any((c) => c != null);
}

class SentenceResult {
  SentenceResult(this.mine, this.match);
  final Contour? mine;
  final ContourMatch? match;
}

/// 길이 안내 — 삐걱·막힌인데 길게 끌었거나, 낮은·높은인데 너무 짧게 끊었을 때만. 그 밖은 null.
/// 'shorter' = 더 짧게 끊기, 'longer' = 더 길게.
String? lengthHint(MyTone t, double seconds) {
  if (seconds <= 0) return null;
  final short = t == MyTone.creaky || t == MyTone.stopped;
  if (short && seconds > idealSeconds(t) * 2.2) return 'shorter';
  if (!short && seconds < 0.12) return 'longer';
  return null;
}

/// 마이크 녹음 → talkverse_pitch(음높이 추적·곡선 비교). 녹음은 기기 안에서만 처리한다(서버 전송 없음).
/// 미얀마어 성조는 음높이 말고도 길이·목소리 질(삐걱 = 목을 조임, 막힌 = 목을 막아 끊음)로 갈린다 —
/// 여기서는 음높이 모양과 길이만 잰다. 중국어 전용 낱말 채점(mandarin·word_match)은 쓰지 않는다.
class PitchCoach {
  PitchCoach._();
  static final PitchCoach instance = PitchCoach._();

  static const _kHz = 'pitch_coach_hz_v1'; // 그 사람 평소 음높이 — 최근 유성 칸 Hz(최대 3000개)
  // 진도: 판정은 참고용 — 통과가 아니라 연습한 날로. 낱말마다 하루 한 번만 세서 5일이면 완료.
  static const _kDays = 'pitch_coach_days_v1'; // {낱말: [yyyy-mm-dd …]}
  static const daysToFinish = 5;

  ToneDrillData? _data;
  List<double> _hz = [];
  Map<String, List<String>> _days = {};
  bool _loaded = false;

  Future<ToneDrillData> data() async {
    if (_data != null) return _data!;
    final j = gloss(jsonDecode(await rootBundle.loadString(assetPath('assets/data/tone_drill.json'))) as Map<String, dynamic>);
    return _data = ToneDrillData([
      for (final c in j['combos'])
        if ((c['rounds'] as List).isNotEmpty)
          DrillCombo(c['cell'], [
            for (final r in c['rounds']) DrillRound([for (final w in r['words']) DrillWord.fromJson(w)], DrillSentence.fromJson(r['sentence'])),
          ]),
    ]);
  }

  Future<void> _load() async {
    if (_loaded) return;
    final p = await Prefs.getInstance(); // 언어 접두(my_)가 붙는 저장소 — 통합 앱에서 다른 언어와 섞이지 않는다
    _hz = [for (final v in p.getStringList(_kHz) ?? const <String>[]) double.tryParse(v) ?? 0]..removeWhere((v) => v <= 0);
    try {
      final j = jsonDecode(p.getString(_kDays) ?? '{}') as Map<String, dynamic>;
      _days = {for (final e in j.entries) e.key: [for (final d in e.value) d as String]};
    } catch (_) {
      _days = {};
    }
    _loaded = true;
  }

  /// 화면 언어가 바뀌면 낱말 뜻을 다시 읽는다.
  void clearData() => _data = null;

  /// 테스트용 — 저장소를 다시 읽게 한다.
  void resetForTest() {
    _loaded = false;
    _days = {};
    _hz = [];
  }

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  /// 연습한 날 수(최대 5).
  Future<int> days(String word) async {
    await _load();
    return (_days[word]?.length ?? 0).clamp(0, daysToFinish);
  }

  /// 한 번 말해 보면 오늘 연습으로 센다 — 하루 한 번만.
  Future<void> countPractice(String word) async {
    await _load();
    final l = _days.putIfAbsent(word, () => []);
    if (l.contains(_today())) return;
    l.add(_today());
    await (await Prefs.getInstance()).setString(_kDays, jsonEncode(_days));
  }

  /// 기기에 모인 평소 음높이. 처음 몇 번은 없다(그때는 발화 가운뎃값으로 대신).
  double? get medianHz => _hz.length < 60 ? null : SpeakerRange.fromHz(_hz).medianHz;

  Future<void> _remember(PitchTrack t) async {
    final v = t.voicedHz;
    if (v.length < 10) return;
    _hz = [..._hz, ...v];
    if (_hz.length > 3000) _hz = _hz.sublist(_hz.length - 3000);
    await (await Prefs.getInstance()).setStringList(_kHz, [for (final x in _hz) x.toStringAsFixed(1)]);
  }

  Future<PitchTrack> _record(double seconds, void Function(double)? onLevel) async {
    final Uint8List b = await PcmRecorder.instance.recordPcm(seconds: seconds, onLevel: onLevel);
    return const PitchTracker().track(pcm16ToFloat(b));
  }

  /// 낱말 녹음 길이 = 0.8초 + 음절당 0.5초.
  static double wordSeconds(int syllables) => 0.8 + 0.5 * syllables;

  /// 음높이 기록 → 음절별 곡선·길이·참고 점수(마이크 없이 시험할 수 있게 따로 둠).
  WordResult analyzeWord(PitchTrack t, List<MyTone> tones, {double? speakerMedianHz}) {
    final hz = t.voicedHz;
    if (hz.length < 6) return WordResult.none;
    final ref = speakerMedianHz ?? ([...hz]..sort())[hz.length ~/ 2];
    final parts = splitSyllables(t, tones.length);
    if (parts.length != tones.length) return WordResult.none;
    final cs = <Contour?>[], secs = <double>[], scores = <double>[];
    for (var i = 0; i < parts.length; i++) {
      final c = Contour.fromTrack(parts[i], refHz: ref, points: 20, minVoicedFrames: 3);
      cs.add(c);
      secs.add(parts[i].voicedHz.length * parts[i].hopSeconds);
      if (c != null) scores.add(compareContours(c, Contour(idealTone(tones[i]), idealSeconds(tones[i]))).score);
    }
    return WordResult(cs, secs, scores.isEmpty ? null : scores.reduce((a, b) => a + b) / scores.length);
  }

  Future<WordResult> scoreWord(DrillWord w, {void Function(double)? onLevel}) async {
    await _load();
    final t = await _record(wordSeconds(w.tones.length), onLevel);
    final r = analyzeWord(t, w.tones, speakerMedianHz: medianHz);
    await _remember(t);
    return r;
  }

  /// 문장: 음절별로 나누지 않고 기준 음성 곡선과 모양만 견준다(참고 점수).
  Future<SentenceResult> scoreSentence(DrillSentence s, {void Function(double)? onLevel}) async {
    await _load();
    final t = await _record(s.ref.duration + 1.5, onLevel);
    final hz = t.voicedHz;
    if (hz.length < 10) return SentenceResult(null, null);
    final med = ([...hz]..sort())[hz.length ~/ 2];
    final mine = Contour.fromTrack(t, refHz: med, points: s.ref.st.length);
    await _remember(t);
    return SentenceResult(mine, mine == null ? null : compareContoursWarped(mine, s.ref));
  }
}
