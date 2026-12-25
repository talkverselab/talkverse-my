import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';
import '../widgets/spanish_decor.dart';

/// 시작 로딩 화면 — 그림(장면 컷·단어 그림)을 기기에 내려받는 동안 진행률을 보이고, 끝나면 홈으로.
/// 「나중에」 = 앱을 먼저 열고 뒤에서 계속 받는다(일본어앱 `sync_screen.dart`, 2026-11-04).
class SyncScreen extends StatefulWidget {
  final Widget next;
  const SyncScreen({super.key, required this.next});

  /// 화면 찍기 시험용 — true 면 내려받기가 끝나도 넘어가지 않는다(받을 것이 없는 시험 기기에서 이 화면을 찍으려고).
  @visibleForTesting
  static bool hold = false;

  /// 이번 실행에서 이 화면을 지나갔는지 — 「나중에」 뒤 화면 언어를 골라 앱이 다시 그려져도 또 묻지 않는다.
  static bool passed = false;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  bool _left = false;
  bool _started = false; // 묻고 나서 받는다 — 크기를 보이고 「지금 받기 / 나중에」(외부 리뷰 12-13)

  void _start() {
    setState(() => _started = true);
    ContentSync.instance.download().then((_) {
      if (mounted && !_left && !SyncScreen.hold) _go();
    });
  }

  /// 「나중에」 = 받기를 정말 멈추고 앱을 연다(다음 실행 때 다시 묻는다).
  void _later() {
    ContentSync.instance.cancel();
    _go();
  }

  void _go() {
    if (_left) return;
    _left = true;
    SyncScreen.passed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => widget.next,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final (n, mb) = ContentSync.instance.estimate;
    return Scaffold(
      backgroundColor: AppColors.washi,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ValueListenableBuilder<SyncProgress>(
                valueListenable: ContentSync.instance.progress,
                builder: (context, p, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(child: GradText(tr('미얀마어유니버스'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
                  const SizedBox(height: 28),
                  Text(_started ? tr('그림을 내려받는 중') : tr('그림 내려받기'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                  const SizedBox(height: 8),
                  Text(tr('처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.5)),
                  const SizedBox(height: 22),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: !_started ? 0 : p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppColors.washiDeep, color: AppColors.beni),
                  ),
                  const SizedBox(height: 10),
                  if (p.total > 0 || !_started)
                    Text(_started ? '${p.done} / ${p.total}   ·   ${trf('그림 {0}장 · 약 {1}MB', [n, mb])}' : trf('그림 {0}장 · 약 {1}MB', [n, mb]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  const SizedBox(height: 28),
                  if (!_started) ...[
                    FilledButton(
                      onPressed: _start,
                      style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, shape: const StadiumBorder()),
                      child: Text(tr('지금 받기'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 8),
                  ],
                  OutlinedButton(
                    onPressed: _later,
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.sumi, side: const BorderSide(color: AppColors.line), shape: const StadiumBorder()),
                    child: Text(tr('나중에'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
