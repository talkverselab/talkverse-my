import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';
import '../widgets/spanish_decor.dart';

/// 학습 자료(회화 음성·장면 컷·단어 그림) 내려받기 — 개수·크기를 먼저 보이고 「지금 받기 / 나중에」를 묻는다. 누르기 전에는 받지 않는다.
/// 「나중에」·「그만 받기」는 정말 멈추고, 같은 그림이면 켤 때 다시 묻지 않는다(사용자 승인 2026-12-25).
/// [next] 가 있으면 켤 때(끝나면 그 화면으로), 없으면 프로필 → 설정에서 연 것(끝나면 닫는다).
class SyncScreen extends StatefulWidget {
  final Widget? next;
  const SyncScreen({super.key, this.next});

  /// 화면 찍기 시험용 — true 면 내려받기가 끝나도 넘어가지 않는다(받을 것이 없는 시험 기기에서 이 화면을 찍으려고).
  @visibleForTesting
  static bool hold = false;

  /// 이번 실행에서 이 화면을 지나갔는지 — 「나중에」 뒤 화면 언어를 골라 앱이 다시 그려져도 또 묻지 않는다.
  static bool passed = false;

  /// 「회화 음성 2976개 · 그림 40장 · 약 64MB」 — 남은 것만 적는다. 남은 것이 없으면 빈 글.
  static String sizeText() {
    final r = ContentSync.instance.estimate;
    return [
      if (r.audio > 0) trf('회화 음성 {0}개', [r.audio]),
      if (r.pics > 0) trf('그림 {0}장', [r.pics]),
      if (r.audio + r.pics > 0) trf('약 {0}MB', [r.mb]),
    ].join(' · ');
  }

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  final _sync = ContentSync.instance;
  bool _left = false;
  bool _started = false;
  bool _listing = false; // 설정에서 열었는데 목록이 아직 없어 받는 중
  int _failed = 0;
  late String _size = SyncScreen.sizeText(); // 받는 동안 줄어들지 않게 시작할 때 값

  bool get _settings => widget.next == null;

  @override
  void initState() {
    super.initState();
    // 목록을 다시 받으면 progress 가 바뀌어 아래 설정 화면도 다시 그려진다 — 그리는 중이 아닐 때 시작
    if (_settings && !_sync.listed) {
      _listing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _list());
    }
  }

  @override
  void dispose() {
    if (_started && !_left) _sync.cancel(); // 뒤로 가기로 닫아도 몰래 이어 받지 않는다
    super.dispose();
  }

  Future<void> _list() async {
    if (!mounted) return;
    setState(() => _listing = true);
    await _sync.ensureListed();
    if (!mounted) return;
    setState(() {
      _listing = false;
      _size = SyncScreen.sizeText();
    });
  }

  Future<void> _start() async {
    setState(() {
      _started = true;
      _failed = 0;
      _size = SyncScreen.sizeText();
    });
    await _sync.download();
    if (!mounted || _left || SyncScreen.hold) return;
    final left = _sync.missing;
    if (left > 0) {
      setState(() => _failed = left);
    } else {
      _go();
    }
  }

  void _later() {
    _sync.later();
    _go();
  }

  void _go() {
    if (_left) return;
    _left = true;
    final next = widget.next;
    if (next == null) {
      Navigator.of(context).pop();
      return;
    }
    SyncScreen.passed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => next,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  Widget _note(String t, {Color color = AppColors.sumiLight}) => Text(t, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: color, height: 1.5));

  Widget _main(String t, VoidCallback f) => FilledButton(
        onPressed: f,
        style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, shape: const StadiumBorder(), minimumSize: const Size.fromHeight(48)),
        child: Text(t, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
      );

  Widget _sub(String t, VoidCallback f) => OutlinedButton(
        onPressed: f,
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.sumi, side: const BorderSide(color: AppColors.line), shape: const StadiumBorder(), minimumSize: const Size.fromHeight(46)),
        child: Text(t, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  List<Widget> _ask() {
    if (_listing) return const [Center(child: CircularProgressIndicator(color: AppColors.beni))];
    if (_settings && !_sync.listed) {
      return [
        _note(tr('그림 목록을 받지 못했어요. 인터넷 연결을 확인해 주세요.')),
        const SizedBox(height: 22),
        _main(tr('다시 시도'), _list),
        const SizedBox(height: 10),
        _sub(tr('닫기'), _go),
      ];
    }
    if (_settings && _size.isEmpty) return [_note(tr('모두 받았어요.')), const SizedBox(height: 22), _sub(tr('닫기'), _go)];
    return [
      Text(_size, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
      const SizedBox(height: 6),
      _note(tr('와이파이에서 받기를 권해요.')),
      if (!_settings) _note(tr('「나중에」를 고르면 받지 않고 앱을 엽니다. 「프로필 · 설정」에서 언제든 받을 수 있어요.')),
      const SizedBox(height: 22),
      _main(tr('지금 받기'), _start),
      const SizedBox(height: 10),
      _sub(tr('나중에'), _later),
    ];
  }

  List<Widget> _progress(SyncProgress p) {
    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppColors.washiDeep, color: AppColors.beni),
      ),
      const SizedBox(height: 10),
      Text('${p.done} / ${p.total}   ·   $_size', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      const SizedBox(height: 28),
      if (_failed > 0) ...[
        _note(trf('{0}개를 받지 못했어요.', [_failed]), color: AppColors.beni),
        const SizedBox(height: 10),
        _main(tr('다시 받기'), _start),
        const SizedBox(height: 10),
      ],
      _sub(_settings ? (_failed > 0 ? tr('닫기') : tr('그만 받기')) : (_failed > 0 ? tr('앱 열기') : tr('그만 받고 앱 열기')), _later),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: ValueListenableBuilder<SyncProgress>(
                  valueListenable: _sync.progress,
                  builder: (context, p, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Center(child: GradText(tr('미얀마어유니버스'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
                    const SizedBox(height: 28),
                    Text(_started && _failed == 0 ? tr('학습 자료를 내려받는 중') : tr('학습 자료 내려받기'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                    const SizedBox(height: 14),
                    ...(_started ? _progress(p) : _ask()),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
