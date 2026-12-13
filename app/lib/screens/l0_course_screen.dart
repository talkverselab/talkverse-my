import '../services/achievements.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import '../services/script_sync.dart';

import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../widgets/l0_map.dart';
import '../services/dialogue_audio.dart';
import '../services/learner_prefs.dart';
import '../services/tts_service.dart';
import '../services/speak_match.dart';
import '../services/speech_service.dart';
import '../services/usage.dart';
import '../widgets/reading_toggle.dart';

/// L0 「자주 쓰는 문장」 — 미얀마 사람이 가장 많이 쓰는 문장을 한 문장씩(회화 아님). 사용자 2026-12-02(uk 공지 「L0 쓰는 법」·「리뷰 없이 바로 게시」).
/// 12문장 이하 묶음으로 나눠 L1 처럼 배운다: 새 단어 → 문법 한 장 → 문장 → 플래시카드 → 문장 말하기(사용자 2026-12-03, 베트남어 방식).
/// 2묶음부터는 앞에서 배운 문장을 누적 복습. 달성률과 칭찬만 보인다(틀렸다는 표시 없음). 무료.
/// 자료 `assets/data/l0_sentences.json`(= tools/build_l0.py, 서버 원고가 있으면 그것). 소리: 서버 녹음(편 `l0`, 턴 = 문장 번호 n) → 없으면 기기 음성.
class L0Item {
  final int n;
  final String id, group, my, rd, ko;
  const L0Item(this.n, this.id, this.group, this.my, this.rd, this.ko);
}

class L0Word {
  final String my, rd, ko;
  const L0Word(this.my, this.rd, this.ko);
}

/// 문법 한 장의 한 항목 — 꼴·제목·설명 + 이 묶음에서 그 꼴이 나오는 문장.
class L0Point {
  final String form, title, note;
  final List<L0Item> ex;
  const L0Point(this.form, this.title, this.note, this.ex);
}

class L0Unit {
  final int n;
  final String title;
  final List<L0Item> items;
  final List<L0Word> words;
  final List<L0Point> grammar;
  final String place; // 동네 지도 장소 id(L0Place) — 없으면 지도에 안 나온다
  const L0Unit(this.n, this.title, this.items, this.words, this.grammar, [this.place = '']);
}

typedef L0Set = ({List<L0Item> items, int perDay, List<L0Unit> units});

class L0Data {
  L0Data._();
  static Future<L0Set>? _f;

  /// 서버 원고가 새로 들어오면 읽어 둔 것을 버린다.
  static void clear() => _f = null;
  static Future<L0Set> load() => _f ??= () async {
        return parse(gloss(json.decode(await ScriptSync.instance.load('l0_sentences.json')) as Map<String, dynamic>));
      }();

  static L0Set parse(Map<String, dynamic> j) {
    final items = [
      for (final s in (j['sentences'] as List).cast<Map<String, dynamic>>())
        L0Item(s['n'] as int, s['id'] as String, s['group'] as String, s['my'] as String, s['rd'] as String, s['ko'] as String),
    ];
    final perDay = (j['perDay'] as num?)?.toInt() ?? 20;
    final by = {for (final x in items) x.id: x};
    final pts = (j['points'] as Map?)?.cast<String, dynamic>() ?? const {};
    var units = <L0Unit>[
      for (final u in ((j['units'] as List?) ?? const []).cast<Map<String, dynamic>>())
        L0Unit(
          u['n'] as int,
          u['title'] as String,
          [for (final id in (u['ids'] as List)) if (by[id] != null) by[id]!],
          [for (final w in ((u['words'] as List?) ?? const []).cast<Map<String, dynamic>>()) L0Word(w['my'] as String, (w['rd'] as String?) ?? '', (w['ko'] as String?) ?? '')],
          [
            for (final g in ((u['grammar'] as List?) ?? const []).cast<Map<String, dynamic>>())
              if (pts[g['key']] is Map)
                L0Point(pts[g['key']]['form'] as String, pts[g['key']]['title'] as String, pts[g['key']]['note'] as String, [for (final id in ((g['ex'] as List?) ?? const [])) if (by[id] != null) by[id]!]),
          ],
          (u['place'] as String?) ?? '',
        ),
    ];
    units = [for (final u in units) if (u.items.isNotEmpty) u];
    // 묶음 표가 없는 옛 원고 — perDay 문장씩 끊어 새 단어·문법 없이 보여 준다.
    if (units.isEmpty) {
      units = [
        for (var d = 0; d * perDay < items.length; d++) L0Unit(d + 1, '', items.skip(d * perDay).take(perDay).toList(), const [], const []),
      ];
    }
    return (items: items, perDay: perDay, units: units);
  }

  /// [unit] 앞 묶음까지의 문장 전부(누적 복습).
  static List<L0Item> before(L0Set d, L0Unit unit) => [for (final u in d.units) if (u.n < unit.n) ...u.items];
}

/// 기록 — 마친 묶음, 복습에서 「알아요」 한 문장. 옛 기록(20문장씩 「일차」)은 그 일차의 문장이 다 든 묶음을 마친 것으로 읽는다.
class L0Progress {
  L0Progress._();
  static const _kDays = 'l0_days_v1', _kUnits = 'l0_units_v1', _kKnown = 'l0_known_v1';
  static Future<Set<String>> _get(String k) async => ((await Prefs.getInstance()).getStringList(k) ?? const []).toSet();
  static Future<Set<String>> days() => _get(_kDays);
  static Future<Set<String>> known() => _get(_kKnown);

  /// 마친 묶음 번호.
  static Future<Set<int>> units(L0Set d) async {
    final u = await _get(_kUnits), old = await _get(_kDays);
    return {
      for (final x in d.units)
        if (u.contains('${x.n}') || (old.isNotEmpty && x.items.every((s) => old.contains('${((s.n - 1) ~/ d.perDay) + 1}')))) x.n,
    };
  }

  static Future<void> markUnit(int n) async {
    final p = await Prefs.getInstance();
    await p.setStringList(_kUnits, {...?p.getStringList(_kUnits), '$n'}.toList());
    Achieve.tick.value++;
  }

  static Future<void> setKnown(String id, bool ok) async {
    final p = await Prefs.getInstance();
    final s = (p.getStringList(_kKnown) ?? const []).toSet();
    ok ? s.add(id) : s.remove(id);
    await p.setStringList(_kKnown, s.toList());
  }
}

/// 문장 듣기: 녹음 먼저, 없으면 기기 음성. 둘 다 없으면 false.
Future<bool> l0Speak(L0Item x) async {
  if (await DialogueAudio.instance.playOf('l0', x.n, x.my)) return true;
  if (!await TtsService.instance.available()) return false;
  await TtsService.instance.speak(x.my);
  return true;
}

String l0Cheer(int pct) => pct >= 95
    ? tr('거의 다 왔어요. 정말 잘하고 있어요!')
    : pct >= 60
        ? tr('절반을 넘었어요. 이대로만 가요!')
        : pct >= 20
            ? tr('문장이 입에 붙기 시작했어요.')
            : tr('한 문장씩이면 충분해요. 잘 시작했어요!');

class L0CourseScreen extends StatefulWidget {
  const L0CourseScreen({super.key});
  @override
  State<L0CourseScreen> createState() => _L0CourseScreenState();
}

class _L0CourseScreenState extends State<L0CourseScreen> {
  L0Set? _d;
  Set<int> _done = {};
  Set<String> _known = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await L0Data.load();
    final done = await L0Progress.units(d), known = await L0Progress.known();
    if (!mounted) return;
    setState(() {
      _d = d;
      _done = done;
      _known = known;
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(tr('자주 쓰는 문장')), actions: const [ReadingToggleAction()]),
      body: d == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
              Text(tr('미얀마 사람이 가장 많이 쓰는 문장이에요. 한 묶음씩 새 단어 → 문법 한 장 → 문장 → 카드 → 말하기 차례로 배우고, 다음 묶음은 앞에서 배운 문장부터 다시 봐요.'),
                  style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.5)),
              const SizedBox(height: 12),
              _meter(d),
              if (d.units.any((u) => u.place.isNotEmpty)) ...[
                const SizedBox(height: 14),
                _map(d),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                  child: Text(tr('장소를 누르면 그곳의 상황이 펼쳐져요'), style: const TextStyle(fontSize: 12, color: AppColors.sumiLight)),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                child: Text(tr('상황 목록 · 위에서부터 차례로'), style: const TextStyle(color: AppColors.sumiLight, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
              for (final u in d.units) _unitTile(d, u),
            ]),
    );
  }

  Widget _meter(L0Set d) {
    final learned = [for (final u in d.units) if (_done.contains(u.n)) u.items.length].fold<int>(0, (a, b) => a + b);
    final n = d.items.length, pct = n == 0 ? 0 : (learned * 100 / n).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(trf('{0}/{1}문장 배움 · 복습에서 아는 문장 {2}', [learned, n, _known.length]), key: const ValueKey('l0-meter'), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.sumi)),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: n == 0 ? 0 : learned / n, minHeight: 8, backgroundColor: AppColors.line, color: AppColors.lusa)),
        const SizedBox(height: 8),
        Text(l0Cheer(pct), style: const TextStyle(fontSize: 12.5, color: AppColors.sumiLight)),
      ]),
    );
  }

  /// 동네 지도 — 핀 = 그곳의 상황 묶음들(12-13 L0_MAP_GUIDE, 본보기 ko). 핀을 누르면 그 장소 묶음 목록.
  Widget _map(L0Set d) {
    final at = <String, List<L0Unit>>{};
    for (final u in d.units) {
      if (u.place.isNotEmpty) (at[u.place] ??= []).add(u);
    }
    final places = [for (final p in L0Place.all) if (at.containsKey(p.id)) p];
    return L0PlaceMap(
      key: const ValueKey('l0-map'),
      places: places,
      total: {for (final p in places) p.id: at[p.id]!.length},
      done: {for (final p in places) p.id: at[p.id]!.where((u) => _done.contains(u.n)).length},
      onTap: (p) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        backgroundColor: AppColors.cal,
        builder: (sheet) => SafeArea(
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                Text(p.emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(child: Text(p.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi))),
              ]),
            ),
            for (final u in at[p.id]!)
              _unitTile(d, u, before: () => Navigator.pop(sheet)),
          ]),
        ),
      ),
    );
  }

  Widget _unitTile(L0Set d, L0Unit u, {VoidCallback? before}) {
    final done = _done.contains(u.n);
    final prev = L0Data.before(d, u);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        key: ValueKey('l0-day-${u.n}'),
        leading: CircleAvatar(backgroundColor: done ? AppColors.matcha : AppColors.line, foregroundColor: done ? Colors.white : AppColors.sumi, child: done ? const Icon(Icons.check, size: 20) : Text('${u.n}')),
        title: Text(u.title.isEmpty ? trf('{0}묶음 · {1}문장', [u.n, u.items.length]) : '${tr(u.title)} · ${trf('{0}문장', [u.items.length])}', style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(prev.isEmpty ? u.items.first.ko : trf('앞 {0}문장 복습 → 새 문장', [prev.length]), maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          before?.call();
          Usage.l0Day(u.n);
          if (prev.isNotEmpty) {
            await openPane(context, (_) => L0ReviewScreen(items: prev, title: trf('{0}묶음 복습', [u.n])));
            if (!mounted) return;
          }
          await openPane(context, (_) => L0DayScreen(unit: u));
          _load();
        },
      ),
    );
  }
}

/// 한 묶음 — 새 단어 → 문법 한 장 → 문장(누르면 소리) → 플래시카드 → 문장 말하기 → 「다 봤어요」.
/// 새 단어·문법이 없는 묶음은 그 단계를 건너뛴다.
class L0DayScreen extends StatefulWidget {
  final L0Unit unit;
  const L0DayScreen({super.key, required this.unit});
  @override
  State<L0DayScreen> createState() => _L0DayScreenState();
}

class _L0DayScreenState extends State<L0DayScreen> {
  bool _noVoice = false;
  late int _stage = widget.unit.words.isNotEmpty ? 0 : (widget.unit.grammar.isNotEmpty ? 1 : 2); // 0 새 단어 → 1 문법 한 장 → 2 문장
  int _step = 0; // 문장 단계 안에서: 0 카드 전 → 1 말하기 전 → 2 끝
  L0Unit get u => widget.unit;

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _say(L0Item x) async {
    if (!await l0Speak(x) && mounted && !_noVoice) setState(() => _noVoice = true);
  }

  void _afterWords() => setState(() => _stage = u.grammar.isNotEmpty ? 1 : 2);

  String get _title => u.title.isEmpty ? trf('{0}묶음', [u.n]) : tr(u.title);

  @override
  Widget build(BuildContext context) {
    if (_stage == 0) {
      return Scaffold(
        backgroundColor: AppColors.cal,
        appBar: AppBar(title: Text('$_title · ${tr('새 단어')}')),
        body: L0WordIntro(key: const ValueKey('l0-words'), words: u.words, onDone: _afterWords),
      );
    }
    if (_stage == 1) {
      return Scaffold(
        backgroundColor: AppColors.cal,
        appBar: AppBar(title: Text('$_title · ${tr('문법 한 장')}')),
        body: L0GrammarIntro(key: const ValueKey('l0-grammar'), points: u.grammar, onSay: _say, onDone: () => setState(() => _stage = 2)),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(_title), actions: const [ReadingToggleAction()]),
      body: ValueListenableBuilder<bool>(
        valueListenable: LearnerPrefs.readingAid,
        builder: (context, aid, _) => ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
          if (_noVoice) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('이 기기에 미얀마어 음성이 없어 소리를 낼 수 없어요.'), style: const TextStyle(fontSize: 12.5, color: AppColors.beni))),
          for (final x in u.items) L0Card(item: x, showReading: aid, onTap: () => _say(x)),
          const SizedBox(height: 12),
          if (_step == 0)
            FilledButton.icon(
              key: const ValueKey('l0-to-cards'),
              icon: const Icon(Icons.style_outlined),
              onPressed: () async {
                await openPane(context, (_) => L0ReviewScreen(items: u.items, title: '$_title · ${tr('플래시카드')}', doneLabel: tr('다음: 문장 말하기')));
                if (mounted) setState(() => _step = 1);
              },
              label: Text(tr('다음: 플래시카드')),
            ),
          if (_step == 1)
            FilledButton.icon(
              key: const ValueKey('l0-to-speak'),
              icon: const Icon(Icons.mic_none),
              onPressed: () async {
                await openPane(context, (_) => L0SpeakScreen(items: u.items, title: '$_title · ${tr('문장 말하기')}'));
                if (mounted) setState(() => _step = 2);
              },
              label: Text(tr('다음: 문장 말하기')),
            ),
          const SizedBox(height: 8),
          _step == 2
              ? FilledButton(key: const ValueKey('l0-done'), onPressed: _finish, child: Text(tr('다 봤어요')))
              : OutlinedButton(key: const ValueKey('l0-done'), onPressed: _finish, child: Text(tr('다 봤어요'))),
        ]),
      ),
    );
  }

  Future<void> _finish() async {
    await L0Progress.markUnit(u.n);
    if (mounted) Navigator.of(context).pop();
  }
}

/// 새 단어 — 이 묶음에 처음 나오는 낱말을 한 칸씩. 소리는 자동 재생(끌 수 있음), 건너뛸 수 있다.
class L0WordIntro extends StatefulWidget {
  final List<L0Word> words;
  final VoidCallback onDone;
  /// 마지막 낱말의 단추 글자(회화 앞에서는 「회화 보기」).
  final String? lastLabel;
  const L0WordIntro({super.key, required this.words, required this.onDone, this.lastLabel});
  @override
  State<L0WordIntro> createState() => _L0WordIntroState();
}

class _L0WordIntroState extends State<L0WordIntro> {
  static const _kSound = 'word_intro_sound';
  int _i = 0;
  bool _sound = true;

  @override
  void initState() {
    super.initState();
    Prefs.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _sound = p.getBool(_kSound) ?? true);
      _play();
    });
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _play({bool force = false}) async {
    if ((!_sound && !force) || !await TtsService.instance.available()) return;
    await TtsService.instance.speak(widget.words[_i].my);
  }

  void _next() {
    if (_i >= widget.words.length - 1) return widget.onDone();
    setState(() => _i++);
    _play();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.words[_i], n = widget.words.length;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: (_i + 1) / n, minHeight: 6, backgroundColor: AppColors.line, color: AppColors.lusa))),
          const SizedBox(width: 10),
          Text('${_i + 1} / $n', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          IconButton(
            key: const ValueKey('l0-word-sound'),
            tooltip: tr('소리 자동 재생'),
            icon: Icon(_sound ? Icons.volume_up : Icons.volume_off, color: AppColors.muted),
            onPressed: () async {
              setState(() => _sound = !_sound);
              (await Prefs.getInstance()).setBool(_kSound, _sound);
            },
          ),
        ]),
        const Spacer(),
        InkWell(
          onTap: () => _play(force: true),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line), boxShadow: kCardShadow),
            child: Column(children: [
              Text(w.my, textAlign: TextAlign.center, style: const TextStyle(fontSize: 40, height: 1.7, fontWeight: FontWeight.w700, color: AppColors.sumi)),
              if (w.rd.isNotEmpty) Text(w.rd, style: const TextStyle(fontSize: 16, color: AppColors.lusa)),
              const SizedBox(height: 10),
              Text(w.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, color: AppColors.sumiLight)),
            ]),
          ),
        ),
        const Spacer(),
        Row(children: [
          Expanded(child: OutlinedButton(key: const ValueKey('l0-word-skip'), onPressed: widget.onDone, child: Text(tr('건너뛰기')))),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: FilledButton(key: const ValueKey('l0-word-next'), onPressed: _next, child: Text(_i >= n - 1 ? (widget.lastLabel ?? tr('다음: 문법 한 장')) : tr('다음')))),
        ]),
      ]),
    );
  }
}

/// 문법 한 장 — 이 묶음 문장에 나오는 문법 사항과 그 문장. 외우는 곳이 아니다.
class L0GrammarIntro extends StatelessWidget {
  final List<L0Point> points;
  final void Function(L0Item) onSay;
  final VoidCallback onDone;
  const L0GrammarIntro({super.key, required this.points, required this.onSay, required this.onDone});

  @override
  Widget build(BuildContext context) => ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
          child: Text(tr('외우지 마세요. 이런 게 있구나 하고 지나가면, 문장을 따라 하는 사이에 저절로 익혀져요.'), key: const ValueKey('l0-grammar-note'), style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.5)),
        ),
        const SizedBox(height: 10),
        for (final g in points)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Text(g.form, style: const TextStyle(fontSize: 24, height: 1.7, fontWeight: FontWeight.w700, color: AppColors.lusa)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(tr(g.title), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi))),
                ]),
                const SizedBox(height: 4),
                Text(tr(g.note), style: const TextStyle(fontSize: 13.5, color: AppColors.sumiLight, height: 1.5)),
                for (final x in g.ex)
                  InkWell(
                    onTap: () => onSay(x),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(padding: EdgeInsets.only(top: 8, right: 8), child: Icon(Icons.volume_up, size: 16, color: AppColors.muted)),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(x.my, style: const TextStyle(fontSize: 18, height: 1.8, color: AppColors.sumi)),
                            Text(x.ko, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        const SizedBox(height: 4),
        FilledButton(key: const ValueKey('l0-grammar-next'), onPressed: onDone, child: Text(tr('문장 보기'))),
      ]);
}

/// 문장 말하기 — 한국어를 보고 미얀마어로 말한다. 통과만 세고, 건너뛰어도 된다. 음성 인식이 없는 기기는 안내만.
class L0SpeakScreen extends StatefulWidget {
  final List<L0Item> items;
  final String title;
  const L0SpeakScreen({super.key, required this.items, required this.title});
  @override
  State<L0SpeakScreen> createState() => _L0SpeakScreenState();
}

class _L0SpeakScreenState extends State<L0SpeakScreen> {
  int _i = 0, _ok = 0;
  String _heard = '';
  bool _listening = false, _judged = false, _pass = false, _noStt = false, _show = false;

  @override
  void dispose() {
    SpeechService.instance.cancel();
    super.dispose();
  }

  Future<void> _listen() async {
    setState(() {
      _heard = '';
      _judged = false;
    });
    final ok = await SpeechService.instance.listen(
      maxFor: const Duration(seconds: 8),
      onResult: (words, isFinal) {
        if (!mounted || _judged) return;
        setState(() => _heard = words);
        if (isFinal) _judge();
      },
    );
    if (!mounted) return;
    if (!ok || !SpeechService.instance.hasLanguage) {
      if (ok) await SpeechService.instance.stop();
      return setState(() => _noStt = true);
    }
    setState(() => _listening = true);
  }

  Future<void> _judge() async {
    if (_judged) return;
    await SpeechService.instance.stop();
    if (!mounted) return;
    final pass = SpeakMatch.pass(widget.items[_i].my, _heard);
    setState(() {
      _listening = false;
      _judged = true;
      _pass = pass;
      if (pass) _ok++;
    });
  }

  Future<void> _next() async {
    await SpeechService.instance.cancel();
    if (!mounted) return;
    setState(() {
      _i++;
      _heard = '';
      _listening = false;
      _judged = false;
      _show = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.items.length, end = _i >= n;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(widget.title, overflow: TextOverflow.ellipsis)),
      body: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset(context)),
        child: _noStt
            ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(tr('이 기기에서는 미얀마어 음성 인식을 쓸 수 없어요. 소리 내어 따라 말해 보세요.'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumiLight, height: 1.5)),
                const SizedBox(height: 20),
                FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('돌아가기'))),
              ])
            : end
                ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(trf('{0}문장 가운데 {1}문장을 말했어요', [n, _ok]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                    const SizedBox(height: 8),
                    Text(l0Cheer(n == 0 ? 0 : (_ok * 100 / n).round()), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumiLight)),
                    const SizedBox(height: 24),
                    FilledButton(key: const ValueKey('l0-speak-end'), onPressed: () => Navigator.of(context).pop(), child: Text(tr('돌아가기'))),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    LinearProgressIndicator(value: _i / n, minHeight: 6, backgroundColor: AppColors.line, color: AppColors.lusa),
                    const SizedBox(height: 6),
                    Text('${_i + 1} / $n', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    const Spacer(),
                    Text(widget.items[_i].ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                    const SizedBox(height: 14),
                    if (_show || _judged) ...[
                      Text(widget.items[_i].my, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, height: 1.8, fontWeight: FontWeight.w600, color: AppColors.lusa)),
                      Text(widget.items[_i].rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.sumiLight)),
                    ] else
                      TextButton(onPressed: () => setState(() => _show = true), child: Text(tr('미얀마어 보기'))),
                    const SizedBox(height: 14),
                    Text(_heard.isEmpty ? ' ' : '「$_heard」', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                    if (_judged) Text(_pass ? tr('잘했어요!') : tr('괜찮아요. 한 번 더 해 봐도 좋아요.'), textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _pass ? AppColors.matcha : AppColors.sumiLight)),
                    const Spacer(),
                    if (_listening)
                      FilledButton.icon(key: const ValueKey('l0-speak-stop'), onPressed: _judge, icon: const Icon(Icons.stop), label: Text(tr('다 말했어요')))
                    else
                      FilledButton.icon(key: const ValueKey('l0-speak-mic'), onPressed: _listen, icon: const Icon(Icons.mic), label: Text(_judged ? tr('다시 말하기') : tr('말하기'))),
                    const SizedBox(height: 8),
                    OutlinedButton(key: const ValueKey('l0-speak-next'), onPressed: _next, child: Text(_judged ? tr('다음 문장') : tr('건너뛰기'))),
                  ]),
      ),
    );
  }
}

class L0Card extends StatelessWidget {
  final L0Item item;
  final bool showReading;
  final VoidCallback onTap;
  const L0Card({super.key, required this.item, required this.showReading, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.my, style: const TextStyle(fontSize: 21, height: 1.8, fontWeight: FontWeight.w600, color: AppColors.sumi)),
                  if (showReading) Text(item.rd, style: const TextStyle(fontSize: 13, color: AppColors.lusa)),
                  const SizedBox(height: 2),
                  Text(item.ko, style: const TextStyle(fontSize: 14, color: AppColors.sumiLight)),
                ]),
              ),
              const Padding(padding: EdgeInsets.only(top: 8), child: Icon(Icons.volume_up, size: 20, color: AppColors.muted)),
            ]),
          ),
        ),
      );
}

/// 누적 복습 — 한국어를 보고 떠올린 뒤 눌러서 미얀마어를 본다. 「알아요」만 센다(모르는 문장은 그냥 다음으로).
class L0ReviewScreen extends StatefulWidget {
  final List<L0Item> items;
  final String title;
  final String? doneLabel;
  const L0ReviewScreen({super.key, required this.items, required this.title, this.doneLabel});
  @override
  State<L0ReviewScreen> createState() => _L0ReviewScreenState();
}

class _L0ReviewScreenState extends State<L0ReviewScreen> {
  int _i = 0, _ok = 0;
  bool _open = false;

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _next(bool ok) async {
    await L0Progress.setKnown(widget.items[_i].id, ok);
    if (!mounted) return;
    setState(() {
      if (ok) _ok++;
      _i++;
      _open = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.items.length;
    final end = _i >= n;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(widget.title, overflow: TextOverflow.ellipsis), actions: [
        TextButton(key: const ValueKey('l0-skip'), onPressed: () => Navigator.of(context).pop(), child: Text(tr('건너뛰기'))),
      ]),
      body: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset(context)),
        child: end
            ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(trf('{0}문장 가운데 {1}문장이 바로 떠올랐어요', [n, _ok]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                const SizedBox(height: 8),
                Text(l0Cheer((_ok * 100 / n).round()), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumiLight)),
                const SizedBox(height: 24),
                FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(widget.doneLabel ?? tr('새 문장 보기'))),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                LinearProgressIndicator(value: _i / n, minHeight: 6, backgroundColor: AppColors.line, color: AppColors.lusa),
                const SizedBox(height: 6),
                Text('${_i + 1} / $n', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const Spacer(),
                Text(widget.items[_i].ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                const SizedBox(height: 20),
                if (_open) ...[
                  Text(widget.items[_i].my, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, height: 1.8, fontWeight: FontWeight.w600, color: AppColors.lusa)),
                  Text(widget.items[_i].rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.sumiLight)),
                ] else
                  OutlinedButton(
                    key: const ValueKey('l0-open'),
                    onPressed: () {
                      setState(() => _open = true);
                      l0Speak(widget.items[_i]);
                    },
                    child: Text(tr('미얀마어 보기')),
                  ),
                const Spacer(),
                if (_open)
                  Row(children: [
                    Expanded(child: OutlinedButton(key: const ValueKey('l0-again'), onPressed: () => _next(false), child: Text(tr('다음에 다시')))),
                    const SizedBox(width: 12),
                    Expanded(child: FilledButton(key: const ValueKey('l0-know'), onPressed: () => _next(true), child: Text(tr('알아요')))),
                  ]),
              ]),
      ),
    );
  }
}
