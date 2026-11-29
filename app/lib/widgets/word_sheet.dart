import 'package:flutter/material.dart';

import '../services/dialogue_service.dart';
import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/db/app_database.dart';
import '../services/tts_service.dart';
import '../services/word_service.dart';

/// 단어 한 개의 작은 시트 — 단어·라틴 읽기(있으면)·뜻·품사·절벽 구간. 문장 레마·칩에서 연다(2026-11-04).
/// 읽기는 레마 칸을 먼저, 비어 있으면 읽기표(`WordService.readings`).
Future<void> showWordSheet(BuildContext context, WordRow word, {String reading = ''}) async {
  final r = reading.isNotEmpty ? reading : (await WordService.instance.readings())[word.word] ?? '';
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.washi,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (_) => WordSheet(word: word, reading: r),
  );
}

class WordSheet extends StatelessWidget {
  final WordRow word;
  final String reading;
  const WordSheet({super.key, required this.word, this.reading = ''});

  @override
  Widget build(BuildContext context) {
    final w = word;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottomInset(context)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(child: Text(w.word, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.beni, height: 1.3))),
                IconButton(tooltip: tr('듣기'), 
                  icon: const Icon(Icons.volume_up, color: AppColors.beni, size: 28),
                  onPressed: () => TtsService.instance.speak(w.word),
                ),
              ]),
              if (reading.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(reading, style: const TextStyle(fontSize: 14, color: AppColors.ai, fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                _chip('#${w.rank}', AppColors.beni),
                if ((w.region ?? '').isNotEmpty) _chip(DialogueService.cliffLabel(w.region!), AppColors.ai),
                if ((w.pos ?? '').isNotEmpty) _chip(w.pos!, AppColors.muted),
              ]),
              const SizedBox(height: 12),
              Text((w.meaningKo ?? '').isEmpty ? '—' : w.meaningKo!, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.sumi, height: 1.35)),
              const SizedBox(height: 6),
              Text(tr('단어'), style: const TextStyle(fontSize: 10, color: AppColors.muted, letterSpacing: 2)),
            ]),
          ),
        ),
      ),
    );
  }

  static Widget _chip(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(border: Border.all(color: c), borderRadius: BorderRadius.circular(8)),
        child: Text(t, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c)),
      );
}
