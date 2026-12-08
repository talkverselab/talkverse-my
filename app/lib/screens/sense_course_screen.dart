import '../data/entitlement.dart';
import '../services/usage.dart';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../services/script_sync.dart';
import '../services/tts_service.dart';
import '../widgets/reading_toggle.dart';
import 'gairaigo_screen.dart';

/// 언어감각 익히기 — 정규과정(일본어앱 sense_course_screen 의 미얀마어판, 2026-11-19).
/// 급(L1~L10)마다 외울 대화 1회(`kind: memorize`) + 참고(`kind: ref`). 데이터 `assets/data/grammar/sense_course.json`
/// (생성 `tools/sense_course_my.py` — 문장은 전부 회화 편의 턴 그대로, `src` 에 편 id·턴 번호). 서버 원고(ScriptSync)로 덮어쓸 수 있다.
/// 영상은 아직 없다(일본어앱의 영상 칸은 넣지 않음).
const _kDoneKey = 'sense_course_done';
const _kRel = 'grammar/sense_course.json';


/// 화면 이름: 언어감각 급은 「1단계~10단계」(uk 리뷰 12-08 — S1 같은 약자를 화면에 내지 않는다). 내부 id·영상 주소는 `L<n>` 그대로.
String senseLabel(String id) => id.replaceFirst(RegExp(r'^L'), 'S');

/// 화면에 보이는 세션 번호 = 원고에 놓인 차례(1부터, 내용 있는 급만). 서버 원고에서 차례를 바꾸거나 새 세션을 끼워도 번호가 차례대로 붙는다.
int sensePos(List<(Map<String, dynamic>, Map<String, dynamic>)> all, Map<String, dynamic> lv) {
  final ids = <String>[];
  for (final e in all) {
    final id = e.$1['id'] as String;
    if (!ids.contains(id)) ids.add(id);
  }
  return ids.indexOf(lv['id'] as String) + 1;
}

class SenseCourse {
  static Map<String, dynamic>? _cache;
  static Future<Map<String, dynamic>> load() async =>
      _cache ??= gloss<Map<String, dynamic>>(json.decode(await ScriptSync.instance.load(_kRel)) as Map<String, dynamic>);

  /// 서버 원고가 새로 들어오면 읽어 둔 것을 버린다 — 새로 올라온 회차가 앱을 다시 켜지 않아도 보이게(vi 체크리스트 1-2).
  static void clear() => _cache = null;

  static Future<Set<String>> done() async => ((await Prefs.getInstance()).getStringList(_kDoneKey) ?? const []).toSet();

  static Future<void> markDone(String id) async {
    final p = await Prefs.getInstance();
    final s = (p.getStringList(_kDoneKey) ?? <String>[]).toSet()..add(id);
    await p.setStringList(_kDoneKey, s.toList());
  }

  /// 모든 회차를 순서대로 (급, 회차) 쌍으로.
  static List<(Map<String, dynamic>, Map<String, dynamic>)> flat(Map<String, dynamic> d) => [
        for (final lv in (d['levels'] as List).cast<Map<String, dynamic>>())
          for (final ls in ((lv['lessons'] as List?) ?? const []).cast<Map<String, dynamic>>()) (lv, ls),
      ];

  /// 급 순서(1부터, 내용 있는 급만 셈) — 이용권 잠금(언어감각 2급~, PAYWALL_SPEC §2).
  static int levelNo(Map<String, dynamic> d, Map<String, dynamic> lv) {
    var n = 0;
    for (final x in (d['levels'] as List).cast<Map<String, dynamic>>()) {
      if (((x['lessons'] as List?) ?? const []).isEmpty) continue;
      n++;
      if (identical(x, lv) || x['id'] == lv['id']) return n;
    }
    return n;
  }

  static bool open(Map<String, dynamic> d, int index) => Entitlement.senseLevelOpen(levelNo(d, flat(d)[index].$1));
}

class SenseCourseScreen extends StatefulWidget {
  const SenseCourseScreen({super.key});

  @override
  State<SenseCourseScreen> createState() => _SenseCourseScreenState();
}

class _SenseCourseScreenState extends State<SenseCourseScreen> {
  Map<String, dynamic>? _data;
  Set<String> _done = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await SenseCourse.load();
    final done = await SenseCourse.done();
    if (!mounted) return;
    setState(() {
      _data = d;
      _done = done;
    });
  }

  Future<void> _open(int index) async {
    if (!await Entitlement.gate(context, SenseCourse.open(_data!, index)) || !mounted) return;
    final ls = SenseCourse.flat(_data!)[index].$2;
    if (ls['open'] == 'gairaigo') {
      await openPane(context, (_) => const GairaigoScreen(rulesFirst: true));
      return;
    }
    await openFull(context, (_) => SenseLessonScreen(index: index));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('언어감각 익히기'))),
      body: d == null ? const Center(child: CircularProgressIndicator()) : _body(d),
    );
  }

  Widget _body(Map<String, dynamic> d) {
    final all = SenseCourse.flat(d);
    bool isRef(Map<String, dynamic> l) => l['kind'] == 'ref';
    final next = all.indexWhere((e) => !isRef(e.$2) && !_done.contains(e.$2['id']));
    final real = all.where((e) => !isRef(e.$2)).toList();
    final children = <Widget>[
      Text(tr('대화를 통째로 외워요. 규칙은 참고에만 있어요.'), style: const TextStyle(fontSize: 13, color: AppColors.sumiLight)),
      const SizedBox(height: 4),
      Text(trf('{0}/{1}회 마침', [real.where((e) => _done.contains(e.$2['id'])).length, real.length]),
          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    ];
    var i = 0;
    for (final lv in (d['levels'] as List).cast<Map<String, dynamic>>()) {
      if (((lv['lessons'] as List?) ?? const []).isEmpty) continue; // 내용 없는 급은 숨김 — 서버 원고에 채워지면 보인다(2026-11-23)
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
        child: Row(children: [
          Expanded(child: Text('${trf('{0}단계', [sensePos(all, lv)])}  ${lv['title']}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.sumi))),
          if (!Entitlement.senseLevelOpen(SenseCourse.levelNo(d, lv))) const Icon(Icons.lock_outline, size: 18, color: AppColors.muted),
        ]),
      ));
      var n = 1;
      for (final ls in (lv['lessons'] as List).cast<Map<String, dynamic>>()) {
        final idx = i;
        final isDone = _done.contains(ls['id']);
        final isNext = idx == next;
        i++;
        if (ls['open'] != null) {
          children.add(Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton.icon(
              key: ValueKey('sense-${ls['id']}'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ai,
                  side: const BorderSide(color: AppColors.ai),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () => _open(idx),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(tr(ls['title'] as String), style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ));
          continue;
        }
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: isNext ? AppColors.washiDeep : AppColors.washi,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: isNext ? AppColors.ai : AppColors.line, width: isNext ? 1.4 : 1),
            ),
            child: InkWell(
              key: ValueKey('sense-${ls['id']}'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => _open(idx),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(children: [
                  SizedBox(
                    width: AppLangPrefs.isKo ? 44 : 78, // 번역된 「Session 1」「Reference」가 두 줄로 깨지지 않게
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(isRef(ls) ? tr('참고') : trf('{0}회', [n]),
                            maxLines: 1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ai)),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(ls['title'] as String,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                  ),
                  if (isDone)
                    const Icon(Icons.check_circle, color: AppColors.matcha, size: 20)
                  else if (isNext)
                    Text(tr('다음'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ai)),
                ]),
              ),
            ),
          ),
        ));
        if (!isRef(ls)) n++;
      }
    }
    return ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: children);
  }
}

/// 한 회차 — 외울 대화 또는 참고. 아래 「마침 · 다음 회」 버튼.
class SenseLessonScreen extends StatefulWidget {
  final int index;
  const SenseLessonScreen({super.key, required this.index});

  @override
  State<SenseLessonScreen> createState() => _SenseLessonScreenState();
}

class _SenseLessonScreenState extends State<SenseLessonScreen> {
  List<(Map<String, dynamic>, Map<String, dynamic>)>? _all;
  Map<String, dynamic>? _d;

  @override
  void initState() {
    super.initState();
    SenseCourse.load().then((d) {
      if (mounted) {
        setState(() {
          _d = d;
          _all = SenseCourse.flat(d);
        });
        if (widget.index < _all!.length) Usage.sense('${_all![widget.index].$2['id']}');
      }
    });
  }

  bool _skip(Map<String, dynamic> l) => l['kind'] == 'ref' || l['open'] != null;

  Future<void> _finish() async {
    final all = _all!;
    if (all[widget.index].$2['kind'] == 'ref') {
      Navigator.of(context).pop(); // 참고는 기록하지 않는다
      return;
    }
    await SenseCourse.markDone(all[widget.index].$2['id'] as String);
    if (!mounted) return;
    var nextIdx = widget.index + 1;
    while (nextIdx < all.length && _skip(all[nextIdx].$2)) {
      nextIdx++;
    }
    if (nextIdx < all.length && SenseCourse.open(_d!, nextIdx)) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SenseLessonScreen(index: nextIdx)));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    if (all == null) {
      return const Scaffold(backgroundColor: AppColors.washi, body: Center(child: CircularProgressIndicator()));
    }
    final (lv, ls) = all[widget.index];
    final lessons = (lv['lessons'] as List);
    final isRef = ls['kind'] == 'ref';
    final n = lessons.take(lessons.indexOf(ls) + 1).where((l) => (l as Map)['kind'] != 'ref').length;
    final points = ((ls['points'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final last = !all.skip(widget.index + 1).any((e) => !_skip(e.$2));
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text('${trf('{0}단계', [sensePos(all, lv)])} · ${isRef ? tr('참고') : trf('{0}회', [n])}  ${ls['title']}', overflow: TextOverflow.ellipsis),
        actions: const [ReadingToggleAction()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: isRef ? [for (final p in points) _Point(point: p)] : [_Memorize(lesson: ls)],
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset(context)),
        child: FilledButton(
          key: const ValueKey('sense-finish'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size.fromHeight(48)),
          onPressed: _finish,
          child: Text(isRef ? tr('닫기') : (last ? tr('마침') : tr('마침 · 다음 회'))),
        ),
      ),
    );
  }
}

const _myStyle = TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.6);
const _rdStyle = TextStyle(fontSize: 11.5, color: AppColors.sumiLight);

/// 참고 한 칸 — 머리 · 설명 · 회화 턴 예문.
class _Point extends StatelessWidget {
  final Map<String, dynamic> point;
  const _Point({required this.point});

  @override
  Widget build(BuildContext context) {
    final sentences = (point['sentences'] as List).cast<Map<String, dynamic>>();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.washi,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
        boxShadow: kCardShadow,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(point['head'] as String, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ai, height: 1.5)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(8)),
          child: Text('💡 ${point['tip']}', style: const TextStyle(fontSize: 13, color: AppColors.sumi, height: 1.45)),
        ),
        const SizedBox(height: 6),
        for (final s in sentences)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s['my'] as String, style: _myStyle.copyWith(fontSize: 17)),
                  ReadingAidText(s['rd'] as String, style: _rdStyle),
                  Text(s['ko'] as String, style: const TextStyle(fontSize: 13, color: AppColors.ai, fontWeight: FontWeight.w600)),
                ]),
              ),
              IconButton(
                tooltip: tr('듣기'),
                icon: const Icon(Icons.volume_up, color: AppColors.beni, size: 22),
                onPressed: () => TtsService.instance.speak(s['my'] as String),
              ),
            ]),
          ),
      ]),
    );
  }
}

/// 문장 표시 `{글자|번호}` = 그 급에서 보는 표지. 같은 번호 = 같은 색(뜻은 회차의 legend).
const kSenseMarkColors = [
  Color(0xFFD83A3A), Color(0xFF2F6FDB), Color(0xFF1E9E5A), Color(0xFFE08A00), Color(0xFF8E44AD),
  Color(0xFF00897B), Color(0xFFC2185B), Color(0xFF5D4037), Color(0xFF3949AB), Color(0xFF7CB342),
];

final _kMark = RegExp(r'\{([^|}]+)\|(\d+)\}');

Color senseMarkColor(int n) => kSenseMarkColors[(n - 1) % kSenseMarkColors.length];

/// 표시 없앤 본문(듣기용).
String plainMarked(String s) => s.replaceAllMapped(_kMark, (m) => m.group(1)!);

List<InlineSpan> markedSpans(String s) {
  final out = <InlineSpan>[];
  var i = 0;
  for (final m in _kMark.allMatches(s)) {
    if (m.start > i) out.add(TextSpan(text: s.substring(i, m.start)));
    final c = senseMarkColor(int.parse(m.group(2)!));
    out.add(TextSpan(
        text: m.group(1),
        style: TextStyle(color: c, fontWeight: FontWeight.w900, decoration: TextDecoration.underline, decorationColor: c.withValues(alpha: 0.5), decorationThickness: 2)));
    i = m.end;
  }
  if (i < s.length) out.add(TextSpan(text: s.substring(i)));
  return out;
}

/// 외울 대화 — 안내 → 색 뜻 → 장면(편 제목)마다 턴 → 한국어와 다른 곳.
class _Memorize extends StatelessWidget {
  final Map<String, dynamic> lesson;
  const _Memorize({required this.lesson});

  @override
  Widget build(BuildContext context) {
    final sentences = (lesson['sentences'] as List).cast<Map<String, dynamic>>();
    final legend = ((lesson['legend'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final scenes = {
      for (final s in ((lesson['scenes'] as List?) ?? const []).cast<Map<String, dynamic>>()) s['ep'] as String: s,
    };
    const koStyle = TextStyle(fontSize: 14, color: AppColors.sumi, height: 1.45);
    final children = <Widget>[
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(10)),
        child: Text('💡 ${lesson['note'] ?? ''}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.45)),
      ),
      if (legend.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final l in legend)
            Container(
              key: ValueKey('legend-${l['n']}'),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: senseMarkColor(l['n'] as int).withValues(alpha: 0.08),
                border: Border.all(color: senseMarkColor(l['n'] as int).withValues(alpha: 0.6)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '${l['my']}  ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: senseMarkColor(l['n'] as int))),
                TextSpan(text: l['ko'] as String, style: const TextStyle(fontSize: 11.5, color: AppColors.sumi)),
              ])),
            ),
        ]),
      ],
    ];
    String? ep;
    for (var i = 0; i < sentences.length; i++) {
      final s = sentences[i];
      final src = (s['src'] as Map?)?.cast<String, dynamic>();
      final e = src?['ep'] as String?;
      if (e != null && e != ep) {
        ep = e;
        final sc = scenes[e];
        if (sc != null) {
          children.add(Padding(
            padding: const EdgeInsets.fromLTRB(2, 16, 2, 0),
            child: Text('${sc['emoji'] ?? ''} ${sc['title']}'.trim(),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.sumiLight)),
          ));
        }
      }
      children.add(Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line), boxShadow: kCardShadow),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${i + 1}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.ai)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (s['who'] != null)
                Text(s['who'] as String, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.sumiLight)),
              Text.rich(TextSpan(style: _myStyle, children: markedSpans(s['my'] as String))),
              ReadingAidText(s['rd'] as String, style: _rdStyle),
              const SizedBox(height: 4),
              Text(s['ko'] as String, style: koStyle),
            ]),
          ),
          IconButton(
            tooltip: tr('듣기'),
            icon: const Icon(Icons.volume_up, color: AppColors.beni, size: 22),
            onPressed: () => TtsService.instance.speak(plainMarked(s['my'] as String)),
          ),
        ]),
      ));
    }
    final foot = ((lesson['footnotes'] as List?) ?? const []).cast<String>();
    if (foot.isNotEmpty) {
      children.addAll([
        const SizedBox(height: 16),
        Text(tr('한국어와 다른 곳만 잠깐'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.sumiLight)),
        const SizedBox(height: 4),
        for (final f in foot)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('· $f', style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight, height: 1.5)),
          ),
      ]);
    }
    if (lesson['link'] == 'gairaigo') {
      children.addAll([
        const SizedBox(height: 16),
        OutlinedButton.icon(
          key: const ValueKey('memorize-link'),
          style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ai,
              side: const BorderSide(color: AppColors.ai),
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: () => openPane(context, (_) => const GairaigoScreen(rulesFirst: true)),
          icon: const Icon(Icons.open_in_new, size: 18),
          label: Text(tr('외국어 단어 익히기 메뉴 열기'), style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}
