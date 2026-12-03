import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/entitlement.dart';

/// 이용권으로 열리는 편을 연 화면 — 본문 대신 자물쇠 안내와 「이용권 보기」(PAYWALL_SPEC §2, 베트남어 기준).
/// 회화 목록·정규과정·오늘의 편·문장 말하기 어느 길로 와도 편을 여는 화면이 스스로 판정한다.
/// [onUnlocked] = 결제 화면에서 돌아왔을 때(이용권이 생겼으면 화면을 다시 그리게).
class LockedEpisode extends StatelessWidget {
  final String title;
  final VoidCallback onUnlocked;
  const LockedEpisode({super.key, required this.title, required this.onUnlocked});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(title, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 15))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock_rounded, size: 40, color: AppColors.muted),
              const SizedBox(height: 12),
              Text(tr('이용권으로 열리는 회화예요'), key: const ValueKey('locked-episode'), style: const TextStyle(color: AppColors.sumi, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  await Entitlement.showPaywall(context);
                  onUnlocked();
                },
                child: Text(tr('이용권 보기')),
              ),
            ]),
          ),
        ),
      );
}
