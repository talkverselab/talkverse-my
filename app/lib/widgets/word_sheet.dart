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
Future<void> showWordSheet(BuildContext context, WordRow word, {String reading = '', String sense = ''}) async {
  final r = reading.isNotEmpty ? reading : (await WordService.instance.readings())[word.word] ?? '';
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.washi,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (_) => WordSheet(word: word, reading: r, sense: sense),
  );
}

class WordSheet extends StatelessWidget {
  final WordRow word;
  final String reading;
  final String sense; // 이 문장에서의 뜻(단어장 뜻과 다를 때만) — 크게 먼저, 단어장 뜻은 아래에 작게
  const WordSheet({super.key, required this.word, this.reading = '', this.sense = ''});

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
                Expanded(child: Text(w.word, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.beni, height: 1.6))),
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
                if ((w.region ?? '').isNotEmpty) _chip(switch (w.region!) { 'EXT' => tr('보충'), 'C' => tr('회화'), _ => DialogueService.cliffLabel(w.region!) }, AppColors.ai),
                if (_pos(w.pos) != null) _chip(_pos(w.pos)!, AppColors.muted),
              ]),
              const SizedBox(height: 12),
              if (sense.isNotEmpty) ...[
                Text(trw(sense), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.sumi, height: 1.35)),
                if ((w.meaningKo ?? '').isNotEmpty) Text(trw(w.meaningKo!), style: const TextStyle(fontSize: 14, color: AppColors.sumiLight, height: 1.5)),
              ] else
                Text((w.meaningKo ?? '').isEmpty ? '—' : trw(w.meaningKo!), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.sumi, height: 1.35)),
            ]),
          ),
        ),
      ),
    );
  }

  static const _posKo = {
    'noun': '명사', 'n': '명사', 'verb': '동사', 'adj': '형용사', 'particle': '조사', 'adv': '부사', 'phrase': '표현', 'expr': '표현',
    'pron': '대명사', 'interj': '감탄사', 'num': '수사', 'det': '지시어', 'aux': '보조동사', 'conj': '접속사', 'clf': '분류사', 'prefix': '접두사',
  };

  /// 품사 칩 — 원본은 영어 약어(noun·verb…). 한국어 화면은 한국어로, 영어 화면은 그대로, 그 밖의 화면 언어는 번역이 없어 숨긴다.
  static String? _pos(String? pos) {
    if (pos == null || pos.isEmpty) return null;
    if (AppLangPrefs.isKo) return _posKo[pos];
    return AppLangPrefs.lang.value.code == 'en' && _posKo.containsKey(pos) ? pos : null;
  }

  static Widget _chip(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(border: Border.all(color: c), borderRadius: BorderRadius.circular(8)),
        child: Text(t, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c)),
      );
}
