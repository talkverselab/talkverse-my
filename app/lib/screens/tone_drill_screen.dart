import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:talkverse_pitch/talkverse_pitch.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/dialogue_audio.dart';
import '../services/my_letters.dart' show MyTone;
import '../services/my_script.dart';
import '../services/pcm_recorder.dart';
import '../services/pitch_coach.dart';
import '../services/tts_service.dart';
import 'letter_chart_screen.dart';

/// 성조연습(2026-11-25 사용자 지시 — 중국어앱 성조연습을 미얀마어에 맞게 옮김, ~/talkverse/TONE_DRILL_PORT.md).
/// - 메뉴 = 성조 조합(낮은·높은·삐걱·막힌 4 × 4 = 16칸). 조합마다 2음절 낱말 4~12개 = 묶음 1~3개(낱말 4 + 문장).
/// - 묶음 안: 낱말 2개 → 3개 → 4개 → 문장. 말하고 나면 바로 다음 낱말.
/// - 판정은 참고용 — 빨강·「틀렸어요」·「다시」 없음. 진도 = 연습한 날(낱말마다 하루 한 번, 5일이면 완료).
/// - 그래프: 목표 = 아래가 채워진 곡선(너비 = 길이), 내 소리 = 그 위의 선.
/// - 미얀마어 성조는 음높이 + 길이 + 목소리 질로 갈린다. 기기는 음높이 모양과 길이만 잰다 — 화면에 그렇게 적는다.
/// 음높이 모듈 talkverse_pitch 는 uk 담당(여기서 고치지 말 것). 자료 tools/build_tone_drill.py.
class ToneDrillHubScreen extends StatefulWidget {
  const ToneDrillHubScreen({super.key});

  @override
  State<ToneDrillHubScreen> createState() => _ToneDrillHubScreenState();
}

Color toneColor(MyTone t) => switch (t) {
      MyTone.low => const Color(0xFF1E6FA8),
      MyTone.high => const Color(0xFFFB8C00),
      MyTone.creaky => const Color(0xFF43A047),
      MyTone.stopped => const Color(0xFF6A1B9A),
    };

/// 성조 이름(짧게) — 「글자와 발음」 표와 같은 말.
String toneName(MyTone t) => switch (t) { MyTone.low => tr('낮은'), MyTone.high => tr('높은'), MyTone.creaky => tr('삐걱'), MyTone.stopped => tr('막힌') };

/// 성조 한 줄 설명 — 음높이·길이·목소리 질.
String toneHow(MyTone t) => switch (t) {
      MyTone.low => tr('낮고 평평하게, 길게'),
      MyTone.high => tr('높게 길게, 끝이 살짝 내려가요'),
      MyTone.creaky => tr('높게 시작해 짧게, 목을 조이며 뚝'),
      MyTone.stopped => tr('아주 짧게, 목을 막아 끊어요'),
    };

/// 'l-h' → 「낮은 + 높은」.
String comboName(List<MyTone> ts) => ts.map(toneName).join(' + ');

class _ToneDrillHubScreenState extends State<ToneDrillHubScreen> {
  ToneDrillData? _d;
  final Map<String, int> _days = {};

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final d = await PitchCoach.instance.data();
    for (final c in d.combos) {
      for (final w in c.words) {
        _days[w.my] = await PitchCoach.instance.days(w.my);
      }
    }
    if (mounted) setState(() => _d = d);
  }

  Future<void> _open(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(tr('성조연습'))),
      body: d == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.calDeep, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('낱말 2개 → 3개 → 4개 → 문장'), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.tinta)),
                  const SizedBox(height: 6),
                  Text(
                    tr('성조 조합을 골라 2음절 낱말을 따라 말해요. 처음엔 2개만 번갈아 나오고, 몇 번 말하면 하나씩 늘어나요. 마지막엔 문장이에요.\n곡선과 점수는 참고용이에요. 낱말마다 하루 한 번씩, 5일 동안 말해 보면 완료예요.\n미얀마어 성조는 높낮이뿐 아니라 길이와 목소리(조임·끊김)로도 갈려요. 기기는 높낮이 모양과 길이만 재니, 삐걱·막힌 성조는 본보기 소리를 귀로 듣고 따라 해요.\n녹음은 이 기기 안에서만 분석해요.'),
                    style: const TextStyle(color: AppColors.tintaLight, fontSize: 12, height: 1.5),
                  ),
                  const SizedBox(height: 8),
                  for (final t in const [MyTone.low, MyTone.high, MyTone.creaky, MyTone.stopped])
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(children: [
                        Container(width: 10, height: 10, decoration: BoxDecoration(color: toneColor(t), shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Text('${toneName(t)} — ${toneHow(t)}', style: const TextStyle(fontSize: 12, color: AppColors.tinta)),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(radius: 20, backgroundColor: AppColors.calDeep, child: Icon(Icons.record_voice_over_outlined, color: AppColors.muted, size: 20)),
                title: Text(tr('준비: 한 음절 성조'), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.tinta)),
                subtitle: Text(tr('ခ ခါ ခါး ခတ် — 「글자와 발음」에서 네 성조 듣기'), style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(const LetterChartScreen()),
              ),
              const Divider(height: 16),
              for (final c in d.combos) _comboTile(c),
            ]),
    );
  }

  Widget _comboTile(DrillCombo c) {
    final ws = c.words, ts = c.tones;
    final done = ws.where((w) => (_days[w.my] ?? 0) >= PitchCoach.daysToFinish).length;
    final all = done == ws.length;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(colors: [toneColor(ts.first).withValues(alpha: 0.35), toneColor(ts.last).withValues(alpha: 0.35)]),
          border: Border.all(color: all ? AppColors.matcha : AppColors.line, width: all ? 2 : 1),
        ),
        child: all ? const Icon(Icons.check, color: AppColors.matcha) : null,
      ),
      title: Text(comboName(ts), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.tinta)),
      subtitle: Text('${ws.take(3).map((w) => w.my).join(' · ')} …  ${trf('완료 {0}/{1}', [done, ws.length])}', style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(ToneComboScreen(combo: c)),
    );
  }
}

/// 조합 하나: 아직 완료 안 된 낱말이 있는 첫 묶음부터 바로 시작(낱말 소리부터).
class ToneComboScreen extends StatefulWidget {
  const ToneComboScreen({super.key, required this.combo});
  final DrillCombo combo;

  @override
  State<ToneComboScreen> createState() => _ToneComboScreenState();
}

class _ToneComboScreenState extends State<ToneComboScreen> {
  int? _i;

  @override
  void initState() {
    super.initState();
    () async {
      final rs = widget.combo.rounds;
      var i = 0;
      for (; i < rs.length; i++) {
        var open = false;
        for (final w in rs[i].words) {
          if (await PitchCoach.instance.days(w.my) < PitchCoach.daysToFinish) open = true;
        }
        if (open) break;
      }
      if (mounted) setState(() => _i = i < rs.length ? i : 0);
    }();
  }

  @override
  Widget build(BuildContext context) {
    final i = _i;
    if (i == null) return const Scaffold(backgroundColor: AppColors.cal, body: Center(child: CircularProgressIndicator()));
    final n = widget.combo.rounds.length;
    return ToneRoundScreen(
      key: ValueKey(i),
      title: n == 1 ? comboName(widget.combo.tones) : '${comboName(widget.combo.tones)} · ${trf('묶음 {0}/{1}', [i + 1, n])}',
      round: widget.combo.rounds[i],
      last: i == n - 1,
      onNext: () => n == 1 ? Navigator.pop(context) : setState(() => _i = (i + 1) % n),
    );
  }
}

/// 묶음 하나: 낱말 2개 → 3개 → 4개(낱말마다 이번에 [_perStep]번 말하면 하나 추가) → 문장.
class ToneRoundScreen extends StatefulWidget {
  const ToneRoundScreen({super.key, required this.title, required this.round, required this.onNext, this.last = false});
  final String title;
  final DrillRound round;
  final VoidCallback onNext;
  final bool last;

  @override
  State<ToneRoundScreen> createState() => _ToneRoundScreenState();
}

class _ToneRoundScreenState extends State<ToneRoundScreen> {
  static const _perStep = 3; // 이번 연습에서 낱말마다 이만큼 말하면 다음 낱말을 넣는다(점수와 무관)
  final _rnd = math.Random();
  int _active = 2;
  late final List<int> _tries = List.filled(widget.round.words.length, 0);
  final Map<String, int> _days = {};
  int _cur = 0;
  int? _last;
  bool _sentence = false;
  bool _recording = false;
  bool _noVoice = false;
  double _level = 0;
  DrillWord? _prevWord;
  WordResult? _prev;
  SentenceResult? _sres;
  String? _note;

  List<DrillWord> get _ws => widget.round.words;
  DrillWord get _w => _ws[_cur];

  @override
  void initState() {
    super.initState();
    () async {
      for (final w in _ws) {
        _days[w.my] = await PitchCoach.instance.days(w.my);
      }
      if (mounted) setState(() {});
    }();
    WidgetsBinding.instance.addPostFrameCallback((_) => _say());
  }

  /// 낱말 듣기: 서버 본보기 녹음(편 `tone_drill`)이 있으면 그것, 없으면 기기 음성.
  Future<void> _speak(DrillWord w) async {
    if (await DialogueAudio.instance.playOf('tone_drill', w.n, w.my)) return;
    if (!await TtsService.instance.available()) {
      if (mounted && !_noVoice) setState(() => _noVoice = true);
      return;
    }
    await TtsService.instance.speak(w.my);
  }

  /// 낱말이 바뀔 때마다 먼저 들려준다.
  void _say() {
    if (mounted && !_sentence && !_recording) _speak(_w);
  }

  @override
  void dispose() {
    PcmRecorder.instance.cancel();
    DialogueAudio.instance.stop();
    super.dispose();
  }

  /// 앞 낱말도 계속 섞되, 이번에 덜 말한 낱말을 더 자주.
  int _pick() {
    final idx = [for (var i = 0; i < _active; i++) if (i != _last || _active == 1) i];
    final wt = [for (final i in idx) 1.0 + 2 * math.max(0, _perStep - _tries[i])];
    var x = _rnd.nextDouble() * wt.reduce((a, b) => a + b);
    for (var k = 0; k < idx.length; k++) {
      x -= wt[k];
      if (x <= 0) return idx[k];
    }
    return idx.last;
  }

  void _next() {
    setState(() {
      _last = _cur;
      _cur = _pick();
    });
    _say();
  }

  void _advance() {
    if (_active < _ws.length) {
      setState(() {
        _active++;
        _last = _cur;
        _cur = _active - 1; // 새 낱말을 먼저 한 번
        _note = trf('새 낱말 추가 — 이제 {0}개', [_active]);
      });
      _say();
    } else {
      setState(() {
        _sentence = true;
        _note = null;
      });
      _playSentence();
    }
  }

  Future<bool> _mic() async {
    if (await PcmRecorder.instance.hasPermission()) return true;
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('마이크 권한이 필요해요.'))));
    return false;
  }

  Future<void> _recordWord() async {
    if (_recording || !await _mic()) return;
    await DialogueAudio.instance.stop();
    final w = _w;
    setState(() => (_recording = true, _note = null));
    WordResult r;
    try {
      r = await PitchCoach.instance.scoreWord(w, onLevel: (l) => mounted ? setState(() => _level = l) : null);
    } catch (_) {
      r = WordResult.none;
    }
    if (!mounted) return;
    if (!r.valid) {
      setState(() => (_recording = false, _note = tr('소리를 잘 못 들었어요 — 또렷하게 한 번 더 말해 봐요')));
      return;
    }
    await PitchCoach.instance.countPractice(w.my); // 점수와 무관하게 연습으로 센다(하루 한 번)
    final days = await PitchCoach.instance.days(w.my);
    if (!mounted) return;
    setState(() {
      _recording = false;
      _prevWord = w;
      _prev = r;
      _days[w.my] = days;
      _tries[_cur]++;
    });
    if ([for (var i = 0; i < _active; i++) _tries[i]].every((t) => t >= _perStep)) {
      _advance();
    } else {
      _next(); // 말하고 나면 바로 다음 낱말
    }
  }

  Future<void> _recordSentence() async {
    if (_recording || !await _mic()) return;
    await DialogueAudio.instance.stop();
    setState(() => (_recording = true, _sres = null));
    SentenceResult r;
    try {
      r = await PitchCoach.instance.scoreSentence(widget.round.sentence, onLevel: (l) => mounted ? setState(() => _level = l) : null);
    } catch (_) {
      r = SentenceResult(null, null);
    }
    if (mounted) setState(() => (_recording = false, _sres = r));
  }

  Future<void> _playSentence() async {
    final s = widget.round.sentence;
    if (await DialogueAudio.instance.playOf(s.ep, s.turn, s.my)) return;
    if (await TtsService.instance.available()) await TtsService.instance.speak(s.my);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottomInset(context)), children: [
        _steps(),
        const SizedBox(height: 12),
        if (_note != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_note!, style: const TextStyle(color: AppColors.rojoDeep, fontWeight: FontWeight.w700)),
          ),
        if (!_sentence) ..._wordView() else ..._sentenceView(),
      ]),
    );
  }

  Widget _steps() {
    final labels = [tr('낱말 2개'), tr('3개'), tr('4개'), tr('문장')];
    final at = _sentence ? 3 : _active - 2;
    return Row(children: [
      for (var i = 0; i < 4; i++) ...[
        Expanded(
          child: InkWell(
            // 잠금 없음 — 단계를 눌러 옮겨 갈 수 있다
            onTap: _recording
                ? null
                : () => setState(() {
                      _sentence = i == 3;
                      if (i < 3) {
                        _active = math.min(i + 2, _ws.length);
                        if (_cur >= _active) _cur = 0;
                      } else {
                        _playSentence();
                      }
                    }),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: i < at ? AppColors.matcha.withValues(alpha: 0.12) : i == at ? AppColors.rojo.withValues(alpha: 0.12) : AppColors.calDeep,
                border: Border.all(color: i == at ? AppColors.rojo : AppColors.line),
              ),
              child: Text(labels[i], style: TextStyle(fontSize: 12, fontWeight: i == at ? FontWeight.w800 : FontWeight.w500, color: AppColors.tinta)),
            ),
          ),
        ),
        if (i < 3) const SizedBox(width: 4),
      ],
    ]);
  }

  /// 낱말 칩: 연습한 날 ●(5일이면 완료).
  Widget _wordChip(int i) {
    final w = _ws[i], d = _days[w.my] ?? 0, n = PitchCoach.daysToFinish;
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: i == _cur ? AppColors.rojo.withValues(alpha: 0.12) : AppColors.calDeep,
      label: Text(d >= n ? '${w.my}  ✓' : '${w.my}  ${'●' * d}${'○' * (n - d)}', style: const TextStyle(fontSize: 12, color: AppColors.tinta)),
    );
  }

  /// 낱말을 음절로 — 성조 수와 안 맞으면 통째로 한 덩어리.
  static List<String> _syl(DrillWord w) {
    final s = MyScript.syllables(w.my);
    return s.length == w.tones.length ? s : [w.my];
  }

  List<Widget> _wordView() {
    final w = _w, syl = _syl(w);
    return [
      Wrap(spacing: 6, runSpacing: 6, children: [for (var i = 0; i < _active; i++) _wordChip(i)]),
      const SizedBox(height: 4),
      Text(tr('● = 연습한 날(하루 한 번 셈) · 5일이면 완료'), style: const TextStyle(fontSize: 10, color: AppColors.muted)),
      const SizedBox(height: 14),
      Center(
        child: Text.rich(
          TextSpan(children: [
            for (var i = 0; i < syl.length; i++)
              TextSpan(text: syl[i], style: TextStyle(color: syl.length == w.tones.length ? toneColor(w.tones[i]) : AppColors.tinta)),
          ]),
          style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800, height: 1.6),
        ),
      ),
      if (w.rd.isNotEmpty) Center(child: Text(w.rd, style: const TextStyle(fontSize: 16, color: AppColors.muted, fontStyle: FontStyle.italic))),
      Center(child: Text(w.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.muted))),
      const SizedBox(height: 10),
      // 말하기 전에 이 낱말의 목표 곡선부터 보여 준다
      SizedBox(height: 116, child: CustomPaint(key: const ValueKey('target-graph'), painter: _SylPainter(w.tones, null), size: Size.infinite)),
      const SizedBox(height: 4),
      Text({for (final t in w.tones) '${toneName(t)}: ${toneHow(t)}'}.join('\n'), style: const TextStyle(fontSize: 11, height: 1.4, color: AppColors.tintaLight)),
      if (_noVoice)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(tr('이 기기에는 미얀마어 음성이 없어 낱말 듣기가 나오지 않아요. 문장 듣기는 녹음으로 나와요.'), key: const ValueKey('no-voice'), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: _recording ? null : () => _speak(w), icon: const Icon(Icons.volume_up), label: Text(tr('듣기')))),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: _recording ? null : _recordWord,
            icon: Icon(_recording ? Icons.graphic_eq : Icons.mic),
            label: Text(_recording ? tr('말하세요…') : tr('따라 말하기')),
          ),
        ),
      ]),
      if (_recording) Padding(padding: const EdgeInsets.only(top: 8), child: LinearProgressIndicator(value: (_level * 6).clamp(0.0, 1.0))),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton(onPressed: _recording ? null : _next, child: Text(tr('다음 낱말'))),
        TextButton(onPressed: _recording ? null : _advance, child: Text(_active < _ws.length ? tr('낱말 하나 더') : tr('문장으로'))),
      ]),
      if (_prev != null && _prevWord != null) ..._prevView(_prevWord!, _prev!),
    ];
  }

  /// 방금 말한 낱말 — 참고용 곡선·점수·길이 안내.
  List<Widget> _prevView(DrillWord w, WordResult r) {
    final syl = _syl(w);
    final hints = <String>[
      for (var i = 0; i < w.tones.length && i < r.seconds.length; i++)
        if (lengthHint(w.tones[i], r.seconds[i]) case final h?)
          '${syl.length == w.tones.length ? syl[i] : toneName(w.tones[i])}: ${h == 'shorter' ? tr('더 짧게 뚝 끊어 봐요') : tr('더 길게 끌어 봐요')}',
    ];
    return [
      const Divider(height: 24),
      Row(children: [
        Text(trf('방금: {0}', [w.my]), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.tinta)),
        const SizedBox(width: 8),
        Text(tr('(참고용)'), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        const Spacer(),
        if (r.score != null) Text(trf('참고 점수 {0}', [(r.score! * 100).round()]), key: const ValueKey('word-score'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.tinta)),
      ]),
      const SizedBox(height: 6),
      SizedBox(height: 120, child: CustomPaint(painter: _SylPainter(w.tones, r), size: Size.infinite)),
      const SizedBox(height: 4),
      Text(tr('채운 곡선 = 목표 · 선 = 내 소리(평소 내 음높이 기준) · 너비 = 길이\n점수는 높낮이 모양만 봐요. 목소리의 조임·끊김은 재지 못해요.'), style: const TextStyle(fontSize: 10, height: 1.4, color: AppColors.muted)),
      for (final h in hints) Padding(padding: const EdgeInsets.only(top: 4), child: Text(h, style: const TextStyle(fontSize: 13, color: AppColors.tinta))),
    ];
  }

  List<Widget> _sentenceView() {
    final s = widget.round.sentence;
    final r = _sres;
    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.calDeep, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.my, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.6, color: AppColors.tinta)),
          const SizedBox(height: 4),
          if (s.rd.isNotEmpty) Text(s.rd, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
          Text(s.ko, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        ]),
      ),
      const SizedBox(height: 12),
      SizedBox(height: 150, child: CustomPaint(painter: _SentPainter(s.ref, r?.mine), size: Size.infinite)),
      const SizedBox(height: 4),
      Text(tr('채운 곡선 = 기준 음성 · 선 = 내 소리 — 문장은 겹쳐 보기만 해요'), style: const TextStyle(fontSize: 10, color: AppColors.muted)),
      if (r != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            r.match == null ? tr('소리를 잘 못 들었어요 — 또렷하게 한 번 더 말해 봐요') : trf('참고 점수 {0}', [(r.match!.score * 100).round()]),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.tinta),
          ),
        ),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: _recording ? null : _playSentence, icon: const Icon(Icons.volume_up), label: Text(tr('듣기')))),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: _recording ? null : _recordSentence,
            icon: Icon(_recording ? Icons.graphic_eq : Icons.mic),
            label: Text(_recording ? tr('말하세요…') : tr('따라 말하기')),
          ),
        ),
      ]),
      if (_recording) Padding(padding: const EdgeInsets.only(top: 8), child: LinearProgressIndicator(value: (_level * 6).clamp(0.0, 1.0))),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton(onPressed: _recording ? null : () => setState(() => (_sentence = false, _sres = null)), child: Text(tr('낱말로 돌아가기'))),
        FilledButton.tonal(
          onPressed: _recording ? null : widget.onNext,
          child: Text(widget.last ? tr('마치기') : tr('다음 묶음')),
        ),
      ]),
    ];
  }
}

/// 그래프 세로 범위(반음, 위아래). 내 소리가 이 밖으로 나가면 범위를 넓혀 모양이 바닥에 납작하게 잘리지 않게 한다.
double _yMax = 8.0;
const _labelH = 16.0; // 칸 위 성조 이름 자리
const _fullSeconds = 0.34; // 칸 너비를 꽉 채우는 길이

double _y(double st, Size s) {
  final half = (s.height - _labelH) / 2 - 6;
  return _labelH + (s.height - _labelH) / 2 - (st.clamp(-_yMax, _yMax) / _yMax) * half;
}

double _rangeFor(Iterable<double> mine) {
  var m = 8.0;
  for (final v in mine) {
    if (v.abs() > m) m = v.abs();
  }
  return m.clamp(8.0, 24.0) + (m > 8 ? 1 : 0);
}

/// 길이 → 칸 안에서 차지할 너비(왼쪽 맞춤).
Rect _span(Rect box, double seconds) => Rect.fromLTWH(box.left, box.top, box.width * (seconds / _fullSeconds).clamp(0.18, 1.0), box.height);

void _frame(Canvas c, Size s) {
  c.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(8)), Paint()..color = AppColors.calDeep);
  c.drawLine(Offset(0, _y(0, s)), Offset(s.width, _y(0, s)), Paint()..color = AppColors.line..strokeWidth = 1);
}

void _boxLabel(Canvas c, String text, Rect box, Color color) {
  final tp = TextPainter(text: TextSpan(text: text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)), textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '…')
    ..layout(maxWidth: box.width);
  tp.paint(c, Offset(box.left + (box.width - tp.width) / 2, 2));
}

void _curve(Canvas c, List<double> v, Rect box, Size s, Paint p) {
  if (v.length < 2) return;
  final path = Path();
  for (var i = 0; i < v.length; i++) {
    final o = Offset(box.left + box.width * i / (v.length - 1), _y(v[i], s));
    i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
  }
  c.drawPath(path, p..style = PaintingStyle.stroke..strokeJoin = StrokeJoin.round);
}

/// 본보기(목표) 곡선 = 아래가 채워진 그래프(11/25 사용자 지시 「긴 막대선 말고 아래가 채워진 그래프」).
void _area(Canvas c, List<double> v, Rect box, Size s, Color color) {
  if (v.length < 2) return;
  final pts = [for (var i = 0; i < v.length; i++) Offset(box.left + box.width * i / (v.length - 1), _y(v[i], s))];
  final line = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 0; i + 1 < pts.length; i++) {
    final m = Offset((pts[i].dx + pts[i + 1].dx) / 2, (pts[i].dy + pts[i + 1].dy) / 2);
    line.quadraticBezierTo(pts[i].dx, pts[i].dy, m.dx, m.dy);
  }
  line.lineTo(pts.last.dx, pts.last.dy);
  final fill = Path.from(line)
    ..lineTo(pts.last.dx, s.height)
    ..lineTo(pts.first.dx, s.height)
    ..close();
  c.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.45), color.withValues(alpha: 0.08)])
            .createShader(Offset.zero & s));
  c.drawPath(
      line,
      Paint()
        ..color = color.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round);
}

/// 낱말: 음절 칸마다 목표(채운 곡선, 너비 = 목표 길이) + 내 소리(선, 너비 = 내 길이).
class _SylPainter extends CustomPainter {
  _SylPainter(this.tones, this.mine);
  final List<MyTone> tones;
  final WordResult? mine;

  @override
  void paint(Canvas c, Size s) {
    final r = mine;
    _yMax = _rangeFor([
      if (r != null)
        for (final x in r.contours) ...?x?.st,
    ]);
    _frame(c, s);
    final n = tones.length, w = s.width / n;
    for (var i = 0; i < n; i++) {
      final box = Rect.fromLTWH(i * w + 8, 0, w - 16, s.height);
      if (i > 0) c.drawLine(Offset(i * w, 0), Offset(i * w, s.height), Paint()..color = AppColors.line);
      final col = toneColor(tones[i]);
      _area(c, idealTone(tones[i]), _span(box, idealSeconds(tones[i])), s, col);
      _boxLabel(c, toneName(tones[i]), box, col);
      final m = r != null && i < r.contours.length ? r.contours[i] : null;
      if (m != null) {
        _curve(c, m.st, _span(box, r!.seconds[i]), s,
            Paint()
              ..color = AppColors.tinta
              ..strokeWidth = 3.5
              ..strokeCap = StrokeCap.round);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SylPainter o) => o.mine != mine || o.tones != tones;
}

class _SentPainter extends CustomPainter {
  _SentPainter(this.ref, this.mine);
  final Contour ref;
  final Contour? mine;

  @override
  void paint(Canvas c, Size s) {
    _yMax = _rangeFor([...ref.centered().st, ...?mine?.centered().st]);
    _frame(c, s);
    final box = Rect.fromLTWH(8, 0, s.width - 16, s.height);
    _area(c, ref.centered().st, box, s, AppColors.muted);
    final m = mine;
    if (m != null) _curve(c, m.centered().st, box, s, Paint()..color = AppColors.rojo..strokeWidth = 3..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _SentPainter o) => o.mine != mine;
}
