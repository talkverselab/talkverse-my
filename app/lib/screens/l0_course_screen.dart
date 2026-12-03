import 'dart:convert';

import 'package:flutter/material.dart';
import '../services/script_sync.dart';

import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../services/dialogue_audio.dart';
import '../services/learner_prefs.dart';
import '../services/tts_service.dart';
import '../services/usage.dart';
import '../widgets/reading_toggle.dart';

/// L0 「자주 쓰는 문장」 — 미얀마 사람이 가장 많이 쓰는 문장을 한 문장씩(회화 아님). 사용자 2026-12-02(uk 공지 「L0 쓰는 법」·「리뷰 없이 바로 게시」).
/// 하루 20문장, 2일차부터 전날까지 배운 문장을 누적 복습. 달성률과 칭찬만 보인다(틀렸다는 표시 없음). 무료.
/// 자료 `assets/data/l0_sentences.json`(= tools/build_l0.py). 소리: 서버 녹음(편 `l0`, 턴 = 문장 번호 n) → 없으면 기기 음성.
class L0Item {
  final int n;
  final String id, group, my, rd, ko;
  const L0Item(this.n, this.id, this.group, this.my, this.rd, this.ko);
}

class L0Data {
  L0Data._();
  static Future<({List<L0Item> items, int perDay})>? _f;

  /// 서버 원고가 새로 들어오면 읽어 둔 것을 버린다.
  static void clear() => _f = null;
  static Future<({List<L0Item> items, int perDay})> load() => _f ??= () async {
        final j = json.decode(await ScriptSync.instance.load('l0_sentences.json')) as Map<String, dynamic>; // 서버 원고가 있으면 그것(vi 체크리스트 1-3)
        return (
          items: [
            for (final s in (j['sentences'] as List).cast<Map<String, dynamic>>())
              L0Item(s['n'] as int, s['id'] as String, s['group'] as String, s['my'] as String, s['rd'] as String, s['ko'] as String),
          ],
          perDay: (j['perDay'] as num?)?.toInt() ?? 20,
        );
      }();

  static int days(int count, int perDay) => (count / perDay).ceil();
  static List<L0Item> day(List<L0Item> all, int perDay, int d) => all.skip((d - 1) * perDay).take(perDay).toList();
}

/// 기록 — 배운 날, 복습에서 「알아요」 한 문장.
class L0Progress {
  L0Progress._();
  static const _kDays = 'l0_days_v1', _kKnown = 'l0_known_v1';
  static Future<Set<String>> _get(String k) async => ((await Prefs.getInstance()).getStringList(k) ?? const []).toSet();
  static Future<Set<String>> days() => _get(_kDays);
  static Future<Set<String>> known() => _get(_kKnown);
  static Future<void> markDay(int d) async {
    final p = await Prefs.getInstance();
    await p.setStringList(_kDays, {...?p.getStringList(_kDays), '$d'}.toList());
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
  List<L0Item>? _all;
  int _perDay = 20;
  Set<String> _days = {}, _known = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await L0Data.load();
    final days = await L0Progress.days(), known = await L0Progress.known();
    if (!mounted) return;
    setState(() {
      _all = d.items;
      _perDay = d.perDay;
      _days = days;
      _known = known;
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(tr('자주 쓰는 문장')), actions: const [ReadingToggleAction()]),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
              Text(tr('미얀마 사람이 가장 많이 쓰는 문장이에요. 하루 20문장씩, 다음 날은 앞에서 배운 문장부터 다시 봐요.'), style: const TextStyle(fontSize: 13, color: AppColors.sumiLight)),
              const SizedBox(height: 12),
              _meter(all),
              const SizedBox(height: 14),
              for (var d = 1; d <= L0Data.days(all.length, _perDay); d++) _dayTile(all, d),
            ]),
    );
  }

  Widget _meter(List<L0Item> all) {
    final learned = all.where((x) => _days.contains('${((x.n - 1) ~/ _perDay) + 1}')).length;
    final pct = (learned * 100 / all.length).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(trf('{0}/{1}문장 배움 · 복습에서 아는 문장 {2}', [learned, all.length, _known.length]), key: const ValueKey('l0-meter'), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.sumi)),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: learned / all.length, minHeight: 8, backgroundColor: AppColors.line, color: AppColors.lusa)),
        const SizedBox(height: 8),
        Text(l0Cheer(pct), style: const TextStyle(fontSize: 12.5, color: AppColors.sumiLight)),
      ]),
    );
  }

  Widget _dayTile(List<L0Item> all, int d) {
    final items = L0Data.day(all, _perDay, d);
    final done = _days.contains('$d');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        key: ValueKey('l0-day-$d'),
        leading: CircleAvatar(backgroundColor: done ? AppColors.matcha : AppColors.line, foregroundColor: done ? Colors.white : AppColors.sumi, child: done ? const Icon(Icons.check, size: 20) : Text('$d')),
        title: Text(trf('{0}일차 · {1}문장', [d, items.length]), style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(d == 1 ? items.first.ko : trf('앞 {0}문장 복습 → 새 문장', [(d - 1) * _perDay]), maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          Usage.l0Day(d);
          if (d > 1) {
            await openPane(context, (_) => L0ReviewScreen(items: all.take((d - 1) * _perDay).toList(), day: d));
            if (!mounted) return;
          }
          await openPane(context, (_) => L0DayScreen(day: d, items: items));
          _load();
        },
      ),
    );
  }
}

/// 그날의 새 문장 — 누르면 소리. 「다 봤어요」로 그날을 마친다.
class L0DayScreen extends StatefulWidget {
  final int day;
  final List<L0Item> items;
  const L0DayScreen({super.key, required this.day, required this.items});
  @override
  State<L0DayScreen> createState() => _L0DayScreenState();
}

class _L0DayScreenState extends State<L0DayScreen> {
  bool _noVoice = false;

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _say(L0Item x) async {
    if (!await l0Speak(x) && mounted && !_noVoice) setState(() => _noVoice = true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cal,
        appBar: AppBar(title: Text(trf('{0}일차 새 문장', [widget.day])), actions: const [ReadingToggleAction()]),
        body: ValueListenableBuilder<bool>(
          valueListenable: LearnerPrefs.readingAid,
          builder: (context, aid, _) => ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
            if (_noVoice) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('이 기기에 미얀마어 음성이 없어 소리를 낼 수 없어요.'), style: const TextStyle(fontSize: 12.5, color: AppColors.rojo))),
            for (final x in widget.items) L0Card(item: x, showReading: aid, onTap: () => _say(x)),
            const SizedBox(height: 12),
            FilledButton(
              key: const ValueKey('l0-done'),
              onPressed: () async {
                await L0Progress.markDay(widget.day);
                if (context.mounted) Navigator.of(context).pop();
              },
              child: Text(tr('다 봤어요')),
            ),
          ]),
        ),
      );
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
  final int day;
  const L0ReviewScreen({super.key, required this.items, required this.day});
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
      appBar: AppBar(title: Text(trf('{0}일차 복습', [widget.day])), actions: [
        TextButton(key: const ValueKey('l0-skip'), onPressed: () => Navigator.of(context).pop(), child: Text(tr('새 문장으로'))),
      ]),
      body: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset(context)),
        child: end
            ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(trf('{0}문장 가운데 {1}문장이 바로 떠올랐어요', [n, _ok]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                const SizedBox(height: 8),
                Text(l0Cheer((_ok * 100 / n).round()), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumiLight)),
                const SizedBox(height: 24),
                FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('새 문장 보기'))),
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
