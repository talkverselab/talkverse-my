import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/my_letters.dart';
import '../services/tts_service.dart';
import '../widgets/letter_sound_sheet.dart';

/// 「글자와 발음」 — 자음 33·모음 부호·받침·성조·반모음 격자. 글자 탭 → 발음 시트. 일본어앱 「50음도와 발음」과 같은 틀.
class LetterChartScreen extends StatefulWidget {
  const LetterChartScreen({super.key});

  @override
  State<LetterChartScreen> createState() => _LetterChartScreenState();
}

const _rowColors = [AppColors.beni, AppColors.rojo, AppColors.gualdaDeep, AppColors.oliva, AppColors.mar, AppColors.lusa, AppColors.rojoDeep];

class _LetterChartScreenState extends State<LetterChartScreen> {
  int _group = 0;
  bool _showRoman = false; // 로마자는 기본 감춤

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
    final g = groups[_group];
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
              ],
            ),
          ),
          Expanded(child: _chart(g)),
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
                    height: 68,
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
                            child: l == null ? const SizedBox(height: 68) : _cell(l, color),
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
        height: 68,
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
                  child: Text(l.glyph, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.25)),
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
}
