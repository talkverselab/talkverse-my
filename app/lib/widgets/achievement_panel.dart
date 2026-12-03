import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/achievements.dart';

/// 달성률 — 전체 %·연속 일수·갈래별 막대·배지 20개. [compact] = 배우기 맨 위 요약 한 줄.
class AchievementPanel extends StatefulWidget {
  final bool compact;
  final VoidCallback? onTap;
  const AchievementPanel({super.key, this.compact = false, this.onTap});
  @override
  State<AchievementPanel> createState() => _AchievementPanelState();
}

class _AchievementPanelState extends State<AchievementPanel> {
  AchSnapshot? _s;

  @override
  void initState() {
    super.initState();
    Achieve.tick.addListener(_load);
    Achieve.touch().then((_) => _load());
  }

  @override
  void dispose() {
    Achieve.tick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final s = await Achieve.snapshot();
    if (mounted) setState(() => _s = s);
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null) return const SizedBox(height: 56);
    final box = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line), boxShadow: kCardShadow);
    final head = Row(children: [
      Text('${s.percent}%', key: const ValueKey('ach-percent'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.lusa)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('달성률'), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.sumi)),
          Text(trf('배지 {0}/{1} · {2}일 연속', [s.earned, s.badges.length, s.streak]), style: const TextStyle(fontSize: 12, color: AppColors.sumiLight)),
        ]),
      ),
      if (widget.compact) const Icon(Icons.chevron_right, color: AppColors.muted),
    ]);
    if (widget.compact) {
      return InkWell(
        key: const ValueKey('ach-summary'),
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(padding: const EdgeInsets.fromLTRB(14, 10, 10, 10), decoration: box, child: head),
      );
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: box,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head,
        const SizedBox(height: 12),
        for (final a in s.areas)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(a.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.sumi))),
                Text('${a.done}/${a.total} · ${(a.rate * 100).round()}%', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
              const SizedBox(height: 4),
              ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: a.rate, minHeight: 8, backgroundColor: AppColors.line, color: AppColors.lusa)),
            ]),
          ),
        const SizedBox(height: 4),
        Text(tr('배지'), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.sumi)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final b in s.badges)
            Tooltip(
              message: b.how,
              triggerMode: TooltipTriggerMode.tap,
              child: Opacity(
                opacity: b.earned ? 1 : 0.35,
                child: Container(
                  key: ValueKey('ach-badge-${b.id}'),
                  width: 76,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  decoration: BoxDecoration(color: b.earned ? AppColors.washi : Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.line)),
                  child: Column(children: [
                    Text(b.emoji, style: const TextStyle(fontSize: 22)),
                    const SizedBox(height: 2),
                    Text(b.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: AppColors.sumi, height: 1.2)),
                  ]),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 6),
        Text(tr('배지를 누르면 얻는 방법이 보여요.'), style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
      ]),
    );
  }
}
