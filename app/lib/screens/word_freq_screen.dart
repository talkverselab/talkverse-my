import '../core/embed_env.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/art_service.dart';
import '../services/content_sync.dart';
import '../services/dialogue_service.dart';
import '../services/learner_prefs.dart';
import '../services/tts_service.dart';
import '../services/word_service.dart';
import '../widgets/reading_toggle.dart';

/// 절벽 단어 — 1,500단어를 구간(R1~R3·보충)별 **20어 단원**으로, 단어는 **네모 타일**로 보여 준다(일본어앱 `word_freq_screen.dart` 의 미얀마어판, 2026-11-07).
/// 위 버튼 「절벽구간 단어만 / 회화 단어 포함」 — 포함이면 회화에 나오지만 1,500단어 밖인 말(`assets/data/freq/conv_words_my.json`, `tools/conv_words.py`)이
/// 「회화」 구간으로 뒤에 붙는다. DB 는 합치지 않고 화면에서만 합친다.
/// 번호: 구간은 조사·어미로 나눠 센 순위로 정했고 단어표 `rank` 는 나누기 전 순위라 구간 안에서 띄엄띄엄이다 — 그래서 구간순 + `rank` 순으로 줄 세운 순번을 쓴다(R1 = #1-47 …).
class WordFreqScreen extends StatefulWidget {
  const WordFreqScreen({super.key});

  @override
  State<WordFreqScreen> createState() => _WordFreqScreenState();
}

const int kWordCap = 1500; // 절벽 단어 끝. rank 3001~ 은 회화에 맞춰 더한 말 → 「회화」 구간
const int kUnit = 20;
const List<String> _kOrder = ['R1', 'R2', 'R3', 'EXT'];

class _WordFreqScreenState extends State<WordFreqScreen> {
  List<WordEntry> _words = [];
  List<WordEntry> _conv = [];
  bool _loading = true;
  bool _withConv = false;
  String _filter = 'ALL';

  static Map<String, _Region> get _regions => {
        'ALL': _Region(tr('전체'), AppColors.sumi),
        'R1': const _Region('L0 · 1-60', AppColors.beni), // 내부 구간 R1·R2 를 화면에서는 L0 하나로(사용자 12-03)
        'R3': const _Region('L1 · 61-122', AppColors.matcha),
        'EXT': _Region(tr('보충'), AppColors.muted),
        'C': _Region(tr('회화'), AppColors.ai),
      };

  static String _regionName(String key) => switch (key) {
        'EXT' => tr('보충'),
        'C' => tr('회화'),
        _ => DialogueService.cliffLabel(key), // 화면 이름 R1·R2→L0(내부 키 그대로)
      };

  /// 칩·색을 고르는 키 — R2 는 R1 과 같은 「L0」 칩에 든다.
  static String _chipKey(String region) => region == 'R2' ? 'R1' : region;

  @override
  void initState() {
    super.initState();
    LearnerPrefs.readingAid.addListener(_onReadingAid);
    _load();
  }

  void _onReadingAid() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LearnerPrefs.readingAid.removeListener(_onReadingAid);
    super.dispose();
  }

  Future<void> _load() async {
    final rows = await WordService.instance.all();
    final readings = await WordService.instance.readings();
    final list = rows.where((w) => w.rank <= kWordCap).toList();
    int order(String? r) {
      final i = _kOrder.indexOf(r ?? 'EXT');
      return i < 0 ? _kOrder.length : i;
    }

    list.sort((a, b) {
      final c = order(a.region).compareTo(order(b.region));
      return c != 0 ? c : a.rank.compareTo(b.rank);
    });
    final entries = <WordEntry>[
      for (var i = 0; i < list.length; i++)
        WordEntry(no: i + 1, word: list[i].word, region: list[i].region ?? 'EXT', reading: readings[list[i].word] ?? '', ko: trw(list[i].meaningKo ?? '')),
    ];
    final conv = <WordEntry>[];
    try {
      final j = gloss(json.decode(await rootBundle.loadString(assetPath('assets/data/freq/conv_words_my.json'))) as Map<String, dynamic>);
      var n = 0;
      for (final w in (j['words'] as List).cast<Map<String, dynamic>>()) {
        conv.add(WordEntry(no: ++n, word: w['word'] as String, region: 'C', reading: readings[w['word']] ?? (w['reading'] as String?) ?? '', ko: (w['ko'] as String?) ?? ''));
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _words = entries;
      _conv = conv;
      _loading = false;
    });
  }

  void _setWithConv(bool v) => setState(() {
        _withConv = v;
        if (!v && _filter == 'C') _filter = 'ALL';
      });

  @override
  Widget build(BuildContext context) {
    final pool = _withConv ? [..._words, ..._conv] : _words;
    final filtered = _filter == 'ALL' ? pool : pool.where((w) => _chipKey(w.region) == _filter).toList();
    final units = <List<WordEntry>>[
      for (var i = 0; i < filtered.length; i += kUnit) filtered.sublist(i, (i + kUnit).clamp(0, filtered.length)),
    ];
    final regions = _regions;
    final chips = regions.entries.where((e) => e.key != 'C' || _withConv).toList();

    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr('절벽 단어'), style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(trf('{0}어 단원 · 탭하면 발음', [kUnit]), style: const TextStyle(color: AppColors.sumiLight, fontSize: 10, letterSpacing: 1)),
          ],
        ),
        actions: const [ReadingToggleAction()],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.beni))
          : Column(
              children: [
                Container(
                  color: AppColors.washiDeep,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _ModeButton(label: tr('절벽구간 단어만'), selected: !_withConv, onTap: () => _setWithConv(false)),
                          const SizedBox(width: 8),
                          _ModeButton(label: trf('회화 단어 포함 (+{0})', [_conv.length]), selected: _withConv, onTap: () => _setWithConv(true)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 32,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final e in chips)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _SegmentChip(region: e.value, selected: _filter == e.key, onTap: () => setState(() => _filter = e.key)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    // 칸 수는 실제 칸 너비로 — 넓은 화면에서 이 화면은 오른쪽 칸에 열린다
                    builder: (context, c) {
                      final cols = (c.maxWidth / 112).floor().clamp(3, 8);
                      return ListView.builder(
                        padding: EdgeInsets.fromLTRB(12, 8, 12, 16 + bottomInset(context)),
                        itemCount: units.length,
                        itemBuilder: (context, i) => _UnitBlock(index: i + 1, words: units[i], cols: cols, regions: regions),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModeButton({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.sumi : AppColors.washi,
              border: Border.all(color: selected ? AppColors.sumi : AppColors.line),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: selected ? AppColors.washi : AppColors.sumi, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
        ),
      );
}

class _SegmentChip extends StatelessWidget {
  final _Region region;
  final bool selected;
  final VoidCallback onTap;
  const _SegmentChip({required this.region, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? region.color : AppColors.washi,
            border: Border.all(color: region.color, width: selected ? 1.5 : 0.8),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(region.label, style: TextStyle(color: selected ? AppColors.washi : region.color, fontWeight: FontWeight.w700, fontSize: 12)),
        ),
      );
}

/// 한 단원 = 20어. 머리줄 「1단원 · #1-20 · L0」 + 네모 타일 격자.
class _UnitBlock extends StatelessWidget {
  final int index;
  final List<WordEntry> words;
  final int cols;
  final Map<String, _Region> regions;
  const _UnitBlock({required this.index, required this.words, required this.cols, required this.regions});

  @override
  Widget build(BuildContext context) {
    final first = words.first;
    final last = words.last;
    final names = {for (final w in words) _WordFreqScreenState._regionName(w.region)}.join('·');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
            child: Text('${trf('{0}단원', [index])} · #${first.no}-${last.no} · $names', style: const TextStyle(color: AppColors.sumi, fontSize: 14, fontWeight: FontWeight.w800)),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 6, crossAxisSpacing: 6),
            itemCount: words.length,
            itemBuilder: (context, i) => _WordTile(key: ValueKey(words[i].word), w: words[i], color: regions[_WordFreqScreenState._chipKey(words[i].region)]?.color ?? AppColors.sumi),
          ),
        ],
      ),
    );
  }
}

/// 네모 타일 — 순위·읽기 · 그림(있으면) · 단어 · 뜻 한 줄. 탭하면 발음.
/// 미얀마 글자는 줄 높이가 커서, 칸마다 높이를 고정하고 단어는 FittedBox 로 줄인다(글꼴이 달라도 넘치지 않게). 그림이 없으면 단어가 그 자리를 쓴다.
class _WordTile extends StatefulWidget {
  final WordEntry w;
  final Color color;
  const _WordTile({super.key, required this.w, required this.color});

  @override
  State<_WordTile> createState() => _WordTileState();
}

class _WordTileState extends State<_WordTile> {
  String? _url;

  @override
  void initState() {
    super.initState();
    _url = ArtService.instance.urlForSync(widget.w.word);
    if (_url == null) {
      ArtService.instance.urlFor(widget.w.word).then((u) {
        if (mounted && u != null) setState(() => _url = u);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    final word = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(w.word, maxLines: 1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
    );
    return Material(
      color: AppColors.washi,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: AppColors.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => TtsService.instance.speak(w.word),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 13,
                child: Row(
                  children: [
                    Text(w.region == 'C' ? tr('회') : '#${w.no}', style: TextStyle(fontSize: 9, color: widget.color, fontWeight: FontWeight.w800)),
                    if (w.reading.isNotEmpty && LearnerPrefs.readingAid.value) ...[
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(w.reading, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: const TextStyle(fontSize: 9, color: AppColors.sumiLight)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 2),
              if (_url == null)
                Expanded(child: Center(child: word))
              else ...[
                Expanded(child: Image(image: artProvider(_url!), fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink())),
                const SizedBox(height: 2),
                SizedBox(height: 22, child: Center(child: word)),
              ],
              const SizedBox(height: 2),
              SizedBox(
                height: 14,
                child: Text(w.ko, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: AppColors.sumiLight)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WordEntry {
  final int no; // 화면 순번(구간순 + rank 순) · 회화 구간은 등장 횟수순
  final String word;
  final String region; // R1~R3 · EXT(보충) · C(회화)
  final String reading;
  final String ko;
  const WordEntry({required this.no, required this.word, required this.region, required this.reading, required this.ko});
}

class _Region {
  final String label;
  final Color color;
  const _Region(this.label, this.color);
}
