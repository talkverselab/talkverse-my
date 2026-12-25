import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/db/app_database.dart';
import '../services/dialogue_service.dart';
import '../services/word_service.dart';
import 'word_sheet.dart';

/// 문장의 어절(레마) 칩 — 단어장(절벽 1,500단어)에 있는 말은 누르면 단어 시트, 없는 말은 회색(일본어앱 `lemma_chips.dart`, 2026-11-04).
/// 같은 어절은 한 번만. 단어장에 없는 레마 목록은 uk 세션이 채운다(`data/review/write/missing_lemmas.csv`).
class LemmaChips extends StatelessWidget {
  final DialogueTurn turn;
  final bool compact;
  const LemmaChips({super.key, required this.turn, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final seen = <String>{};
    final lemmas = [for (final l in turn.lemmas) if (seen.add('${l.base}|${l.sense}')) l];
    if (lemmas.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<Map<String, WordRow>>(
      key: ValueKey('${turn.num}:${turn.tl}'),
      future: WordService.instance.byLemmas(lemmas.map((l) => l.base)),
      builder: (context, snap) {
        final found = snap.data ?? const <String, WordRow>{};
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final l in lemmas)
              LemmaChip(
                label: l.base,
                gloss: l.sense.isNotEmpty ? trw(l.sense) : (found[l.base]?.meaningKo == null ? null : trw(found[l.base]!.meaningKo!)),
                compact: compact,
                onTap: found[l.base] == null ? null : () => showWordSheet(context, found[l.base]!, reading: l.reading, sense: l.sense),
              ),
            if (snap.connectionState == ConnectionState.done && found.isEmpty)
              Text(tr('단어장에 없는 말'), style: const TextStyle(fontSize: 10, color: AppColors.muted)),
          ],
        );
      },
    );
  }
}

class LemmaChip extends StatelessWidget {
  final String label;
  final String? gloss;
  final bool compact;
  final VoidCallback? onTap;
  const LemmaChip({super.key, required this.label, this.gloss, this.compact = false, this.onTap});
  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9, vertical: compact ? 3 : 4),
        decoration: BoxDecoration(
          color: on ? AppColors.washi : AppColors.washiDeep,
          border: Border.all(color: on ? AppColors.beni.withValues(alpha: 0.7) : AppColors.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: TextStyle(fontSize: compact ? 12 : 13.5, fontWeight: FontWeight.w800, color: on ? AppColors.sumi : AppColors.muted)),
          if (gloss != null && gloss!.isNotEmpty) ...[
            const SizedBox(width: 5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(gloss!.split(RegExp(r'[,;·/、，；]')).first.trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: compact ? 10 : 11, color: AppColors.sumiLight)),
            ),
          ],
        ]),
      ),
    );
  }
}
