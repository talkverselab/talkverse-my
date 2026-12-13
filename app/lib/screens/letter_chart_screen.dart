import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/my_letters.dart';
import '../services/my_particles.dart';
import '../services/tts_service.dart';
import '../widgets/letter_sound_sheet.dart';

/// 「글자와 발음」 — 자음 33·모음 부호·받침·성조·반모음 격자 + 문법 표지 10. 글자 탭 → 발음 시트. 일본어앱 「50음도와 발음」과 같은 틀.
class LetterChartScreen extends StatefulWidget {
  const LetterChartScreen({super.key});

  @override
  State<LetterChartScreen> createState() => _LetterChartScreenState();
}

const _rowColors = [AppColors.beni, AppColors.rojo, AppColors.gualdaDeep, AppColors.oliva, AppColors.mar, AppColors.lusa, AppColors.rojoDeep];

class _LetterChartScreenState extends State<LetterChartScreen> {
  int _group = 0;
  bool _showRoman = false; // 로마자는 기본 감춤
  static const _particleTab = 5; // 격자 다섯 묶음 뒤 「문법 표지 10」
  final Future<ParticleSet> _particles = ParticleSet.load();

  List<LetterGroup> get _groups => [
        LetterGroup(tr('자음'), 5, consonantRows),
        LetterGroup(tr('모음 부호'), 3, vowelRows),
        LetterGroup(tr('받침'), 4, finalRows),
        LetterGroup(tr('성조'), 4, toneRows),
        LetterGroup(tr('반모음'), 3, medialRows),
      ];

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups;
    final g = _group < groups.length ? groups[_group] : null;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr('글자와 발음'), style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(tr('탭하면 발음·IPA 상세'), style: const TextStyle(color: AppColors.sumiLight, fontSize: 10, letterSpacing: 2)),
          ],
        ),
        actions: [
          IconButton(
            key: const ValueKey('roman-toggle'),
            tooltip: tr('로마자'),
            icon: Text('Aa', style: TextStyle(fontWeight: FontWeight.w900, color: _showRoman ? AppColors.beni : AppColors.sumiLight)),
            onPressed: () => setState(() => _showRoman = !_showRoman),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.washiDeep,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (var i = 0; i < groups.length; i++)
                  ChoiceChip(
                    label: Text('${groups[i].label} ${groups[i].count}'),
                    selected: _group == i,
                    showCheckmark: false,
                    selectedColor: AppColors.beni,
                    labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: _group == i ? AppColors.washi : AppColors.beni),
                    onSelected: (_) => setState(() => _group = i),
                  ),
                ChoiceChip(
                  key: const ValueKey('chip-particles'),
                  label: Text('${tr('문법 표지')} 10'),
                  selected: _group == _particleTab,
                  showCheckmark: false,
                  selectedColor: AppColors.beni,
                  labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: _group == _particleTab ? AppColors.washi : AppColors.beni),
                  onSelected: (_) => setState(() => _group = _particleTab),
                ),
              ],
            ),
          ),
          Expanded(child: g == null ? _particleList() : _chart(g)),
        ],
      ),
    );
  }

  Widget _chart(LetterGroup g) {
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(12, 12, 12, 40 + bottomInset(context)),
      itemCount: g.rows.length,
      itemBuilder: (context, r) {
        final row = g.rows[r];
        final color = _rowColors[r % _rowColors.length];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 76,
                    alignment: Alignment.center,
                    color: color,
                    child: Text(row.name, style: const TextStyle(color: AppColors.washi, fontSize: 13, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Row(
                      children: List.generate(g.cols, (c) {
                        final l = c < row.items.length ? row.items[c] : null;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: l == null ? const SizedBox(height: 76) : _cell(l, color),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _cell(MyLetter l, Color color) {
    return InkWell(
      onTap: () => showLetterSoundSheet(context, letter: l, color: color),
      child: Container(
        height: 76, // 미얀마 글자 줄 높이 1.6 에 맞춰 칸을 키움(외부 리뷰 12-13)
        decoration: BoxDecoration(
          color: AppColors.washi,
          border: Border.all(color: color.withValues(alpha: 0.7)),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.12), blurRadius: 4, offset: const Offset(1, 2))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(l.glyph, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.6)),
                ),
              ),
            ),
            if (_showRoman)
              Text(l.roman, maxLines: 1, overflow: TextOverflow.clip, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  /// 문법 표지 10 — 아랍어앱 「접사 글자 10」과 같은 틀(좌우만 반대: 미얀마어는 왼쪽부터). 맨 위 외우는 말, 표지마다 카드, 맨 아래 「낱말 안」.
  Widget _particleList() => FutureBuilder<ParticleSet>(
        future: _particles,
        builder: (context, snap) {
          final d = snap.data;
          if (d == null) {
            return snap.hasError ? Center(child: Text(tr('오류'))) : const Center(child: CircularProgressIndicator());
          }
          return ListView(
            key: const ValueKey('particle-list'),
            padding: EdgeInsets.fromLTRB(12, 10, 12, 24 + bottomInset(context)),
            children: [
              _centered(_mnemonic(d)),
              for (final p in d.items) _centered(_particleCard(p)),
              _centered(_inWordsNote(d)),
            ],
          );
        },
      );

  Widget _centered(Widget child) => Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: child));

  Widget _mnemonic(ParticleSet d) => InkWell(
        key: const ValueKey('particle-mnemonic'),
        onTap: () => TtsService.instance.speak(d.mnemonic.replaceAll('·', ' ')),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(d.mnemonic, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.5)),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.volume_up, color: AppColors.beni),
            ]),
            Text(d.mnemonicRd, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.beni)),
            const SizedBox(height: 4),
            Text(tr('빈도표 맨 위 10개는 낱말 뒤에 붙는 문법 표지예요 — 「~을/를·~이/가·~요·~까?」 같은 일을 해요. 위 줄을 소리 내어 외워 두세요.'),
                style: const TextStyle(fontSize: 12, color: AppColors.sumiLight, height: 1.5)),
          ]),
        ),
      );

  Widget _particleCard(MyParticle p) => Card(
        color: AppColors.washi,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(side: const BorderSide(color: AppColors.line), borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            InkWell(
              onTap: () => TtsService.instance.speak(p.p),
              child: Row(children: [
                Text(p.p, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.4)),
                const SizedBox(width: 10),
                Text(p.rd, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.beni)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(t2(p.roleKo, p.roleEn), textAlign: TextAlign.end, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.beni)),
                    Text(p.eq, textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, color: AppColors.sumiLight)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 6),
            for (final e in p.examples)
              InkWell(
                onTap: () => TtsService.instance.speak(e.my),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Flexible(
                      flex: 5,
                      child: Text(e.my, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.45)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 4,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(e.rd, style: const TextStyle(fontSize: 12, color: AppColors.beni, fontWeight: FontWeight.w700, height: 1.4)),
                        Text(e.ko, style: const TextStyle(fontSize: 12.5, color: AppColors.sumi, height: 1.4)),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      );

  Widget _inWordsNote(ParticleSet d) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('같은 글자가 낱말 안에도 쓰인다'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.sumi)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final p in d.items)
              for (final w in p.inWords)
                InkWell(
                  onTap: () => TtsService.instance.speak(w.w),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(6)),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '${p.p} → ', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      TextSpan(text: w.w, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                      TextSpan(text: '  ${w.rd} · ${w.ko}', style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight)),
                    ])),
                  ),
                ),
          ]),
          const SizedBox(height: 6),
          Text(tr('※ 낱말 속 글자는 문법 표지가 아니에요 — 성조 부호(့ း)만 다른 것도 같은 글자로 보았어요.'),
              style: const TextStyle(fontSize: 11, color: AppColors.muted, height: 1.5)),
        ]),
      );
}
