import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/art_service.dart';
import '../services/content_sync.dart';
import '../services/learner_prefs.dart';
import '../services/tts_service.dart';
import '../widgets/reading_toggle.dart';
import 'gairaigo_quiz_screen.dart';

/// 외국어 단어 — 영어에서 온 미얀마어 낱말, 3단계 + 퀴즈 복습(일본어앱 gairaigo_screen 의 미얀마어판, 2026-11-19).
/// 데이터 `assets/data/vocab/gairaigo.json`(생성 `tools/gairaigo_my.py`). 그림은 절벽 단어와 같은 공용 그림 저장소(ArtService) — 있으면 타일에 나온다.
class GairaigoScreen extends StatefulWidget {
  /// 언어감각 L3 에서 열면 「규칙 한눈에」부터.
  final bool rulesFirst;
  const GairaigoScreen({super.key, this.rulesFirst = false});

  @override
  State<GairaigoScreen> createState() => _GairaigoScreenState();
}

class _Branch {
  final String id, title, emoji, rule;
  final List<_Word> words;
  const _Branch(this.id, this.title, this.emoji, this.rule, this.words);
}

class _Word {
  final String my, en, ko, rd;
  final String? note;
  final int st; // 1 핵심 · 2 절벽 단어 · 3 전체
  const _Word(this.my, this.en, this.ko, this.rd, this.note, this.st);
}

class _GairaigoScreenState extends State<GairaigoScreen> {
  List<_Branch> _branches = [];
  bool _loading = true;
  late int _tab = widget.rulesFirst ? -1 : 0; // -1 = 규칙 한눈에
  String _intro = '';
  List<List<String>> _table = [];
  int _stage = 1;

  List<_Word> _visible(_Branch b) => b.words.where((w) => w.st <= _stage).toList();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // loadString 은 큰 파일을 다른 isolate 에서 풀어 위젯 테스트가 멈춘다 — 바이트로 읽어 여기서 푼다.
    final raw = await rootBundle.load(assetPath('assets/data/vocab/gairaigo.json'));
    final j = gloss(json.decode(utf8.decode(raw.buffer.asUint8List())) as Map<String, dynamic>);
    final branches = [
      for (final b in (j['branches'] as List).cast<Map<String, dynamic>>())
        _Branch(b['id'] as String, b['title'] as String, (b['emoji'] as String?) ?? '', b['rule'] as String, [
          for (final w in (b['words'] as List).cast<Map<String, dynamic>>())
            _Word(w['my'] as String, w['en'] as String, w['ko'] as String, (w['rd'] as String?) ?? '', w['note'] as String?, (w['st'] as int?) ?? 1),
        ]),
    ];
    if (!mounted) return;
    setState(() {
      _intro = (j['intro'] as String?) ?? '';
      _table = [for (final r in (j['rules_table'] as List? ?? const [])) (r as List).cast<String>()];
      _branches = branches;
      _loading = false;
    });
  }

  Widget _chip(String label, bool selected, Color color, VoidCallback onTap, {Key? key}) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          key: key,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? color : AppColors.washi,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color, width: selected ? 1.5 : 0.8),
            ),
            child: Text(label, style: TextStyle(color: selected ? AppColors.washi : color, fontWeight: FontWeight.w800, fontSize: 12)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final total = _branches.fold<int>(0, (s, b) => s + _visible(b).length);
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('외국어 단어'), style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(trf('영어에서 온 말 · {0}단계 · {1}어', [_stage, total]), style: const TextStyle(color: AppColors.sumiLight, fontSize: 10)),
        ]),
        actions: const [ReadingToggleAction()],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Container(
                color: AppColors.washiDeep,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final st in const [1, 2, 3])
                      _chip(
                        (() {
                          final n = [_branches.fold<int>(0, (s, b) => s + b.words.where((w) => w.st <= st).length)];
                          // 틀마다 trf 를 따로 불러야 번역 뽑기가 찾는다
                          return st == 1 ? trf('1단계 핵심 {0}', n) : (st == 2 ? trf('2단계 절벽 단어 {0}', n) : trf('3단계 전체 {0}', n));
                        })(),
                        _stage == st,
                        AppColors.ai,
                        () => setState(() => _stage = st),
                        key: ValueKey('gairaigo-stage-$st'),
                      ),
                    _chip(
                      tr('📝 퀴즈 복습'),
                      false,
                      AppColors.beni,
                      () => openFull(
                        context,
                        (_) => GairaigoQuizScreen(words: [
                          for (final b in _branches)
                            for (final w in _visible(b)) GQWord(w.my, w.en, w.ko),
                        ]),
                      ),
                      key: const ValueKey('gairaigo-quiz'),
                    ),
                  ]),
                ),
              ),
              Container(
                color: AppColors.washiDeep,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: SingleChildScrollView(
                  key: const ValueKey('gairaigo-chips'),
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _chip(tr('📏 규칙 한눈에'), _tab == -1, AppColors.ai, () => setState(() => _tab = -1), key: const ValueKey('gairaigo-rules')),
                    for (var i = 0; i < _branches.length; i++)
                      _chip('${_branches[i].emoji} ${_branches[i].title} ${_visible(_branches[i]).length}', _tab == i, AppColors.beni,
                          () => setState(() => _tab = i)),
                  ]),
                ),
              ),
              Expanded(child: _tab < 0 ? _rulesView() : _branchView(_branches[_tab])),
            ]),
    );
  }

  Widget _branchView(_Branch b) {
    final words = _visible(b);
    return LayoutBuilder(builder: (context, c) {
      final cols = (c.maxWidth / 150).floor().clamp(2, 6);
      return ListView(
        key: PageStorageKey(b.id),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 80 + bottomInset(context)),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line), boxShadow: kCardShadow),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${b.emoji} ${b.title}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
              const SizedBox(height: 6),
              Text(b.rule, style: const TextStyle(fontSize: 12.5, color: AppColors.sumi, height: 1.55)),
              if (words.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(trf('예) {0}', [words.take(3).map((w) => '${w.en} → ${w.my}').join(' · ')]),
                    style: const TextStyle(fontSize: 12, color: AppColors.ai, fontWeight: FontWeight.w700, height: 1.7)),
              ],
            ]),
          ),
          const SizedBox(height: 12),
          if (words.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(tr('이 단계에는 낱말이 없어요. 단계를 올려 보세요.'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumiLight)),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 8, crossAxisSpacing: 8, mainAxisExtent: 150),
              itemCount: words.length,
              itemBuilder: (context, i) => _LoanTile(key: ValueKey(words[i].my), w: words[i]),
            ),
        ],
      );
    });
  }

  Widget _rulesView() => ListView(
        key: const PageStorageKey('rules'),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 80 + bottomInset(context)),
        children: [
          if (_intro.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(10)),
              child: Text(_intro, style: const TextStyle(fontSize: 13, color: AppColors.sumi, height: 1.5)),
            ),
          const SizedBox(height: 12),
          for (final r in _table)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.line), boxShadow: kCardShadow),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 4, child: Text(r[0], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.sumi))),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(arrowFwd, style: const TextStyle(color: AppColors.sumiLight))),
                  Expanded(flex: 5, child: Text(r[1], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.beni))),
                ]),
                if (r.length > 2) ...[
                  const SizedBox(height: 4),
                  Text(r[2], style: const TextStyle(fontSize: 12.5, color: AppColors.ai, height: 1.7)),
                ],
              ]),
            ),
        ],
      );
}

/// 낱말 타일 — 영어 · 그림(있으면) · 미얀마어 · 읽기(읽기 보조 켰을 때) · 뜻. 탭하면 발음.
class _LoanTile extends StatefulWidget {
  final _Word w;
  const _LoanTile({super.key, required this.w});

  @override
  State<_LoanTile> createState() => _LoanTileState();
}

class _LoanTileState extends State<_LoanTile> {
  String? _url;

  @override
  void initState() {
    super.initState();
    _url = ArtService.instance.urlForSync(widget.w.my);
    if (_url == null) {
      ArtService.instance.urlFor(widget.w.my).then((u) {
        if (mounted && u != null) setState(() => _url = u);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    final word = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(w.my, maxLines: 1, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.sumi)),
    );
    return Material(
      color: AppColors.washi,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: AppColors.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => TtsService.instance.speak(w.my),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: 15,
              child: Text(w.en, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.ai)),
            ),
            if (_url == null)
              Expanded(child: Center(child: word))
            else ...[
              Expanded(child: Image(image: artProvider(_url!), fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink())),
              SizedBox(height: 28, child: Center(child: word)),
            ],
            ValueListenableBuilder<bool>(
              valueListenable: LearnerPrefs.readingAid,
              builder: (context, on, _) => on && w.rd.isNotEmpty
                  ? Text(w.rd, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: AppColors.sumiLight))
                  : const SizedBox.shrink(),
            ),
            Text(w.note == null ? w.ko : '${w.ko} · ${w.note}',
                maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: AppColors.sumiLight)),
          ]),
        ),
      ),
    );
  }
}
