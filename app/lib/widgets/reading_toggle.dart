import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/learner_prefs.dart';

/// 읽기 보조 표시/미표시 버튼(앱바용) — 전역 `LearnerPrefs.readingAid` 하나를 바꾼다. 기본 미표시.
/// 켤 때는 「힘들어도 독음을 보지 않고 익혀보세요」를 한 번 알린다(일본어앱 `furigana_toggle.dart`의 미얀마어판, 2026-11-07).
class ReadingToggleAction extends StatelessWidget {
  const ReadingToggleAction({super.key});

  static Future<void> toggle(BuildContext context) async {
    final on = !LearnerPrefs.readingAid.value;
    final messenger = ScaffoldMessenger.maybeOf(context);
    await LearnerPrefs.setReadingAid(on);
    if (on) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(tr('힘들어도 독음을 보지 않고 익혀보세요')),
          duration: const Duration(seconds: 3),
          backgroundColor: AppColors.sumi,
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!showHangulReading) return const SizedBox.shrink(); // 번역 언어에서는 한글 독음을 쓰지 않는다
    final base = IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    return ValueListenableBuilder<bool>(
      valueListenable: LearnerPrefs.readingAid,
      builder: (context, on, _) {
        final color = on ? AppColors.ai : base.withValues(alpha: 0.35);
        return IconButton(
          tooltip: on ? tr('독음 숨기기') : tr('독음 표시'),
          onPressed: () => toggle(context),
          icon: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(border: Border.all(color: color, width: 1.2), borderRadius: BorderRadius.circular(6)),
            child: Text('독', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: color, decoration: on ? null : TextDecoration.lineThrough)),
          ),
        );
      },
    );
  }
}

/// 독음 줄 — 읽기 보조가 꺼져 있으면 아무것도 그리지 않는다.
class ReadingAidText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const ReadingAidText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: LearnerPrefs.readingAid,
        builder: (context, on, _) => on && showHangulReading && text.isNotEmpty ? Text(text, style: style) : const SizedBox.shrink(),
      );
}
