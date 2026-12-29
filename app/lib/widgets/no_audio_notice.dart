import 'dart:async';

import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../services/tts_service.dart';

/// 듣기를 눌렀는데 낼 소리가 없을 때 아래에 한 줄로 알린다(12-29).
/// 앱 틀(MaterialApp.builder)에 한 번 두른다 — 낱말 창 같은 아래 시트 위에도 보이고, 손가락은 그대로 지나간다.
class NoAudioNotice extends StatefulWidget {
  final Widget child;
  const NoAudioNotice({super.key, required this.child});

  @override
  State<NoAudioNotice> createState() => _NoAudioNoticeState();
}

class _NoAudioNoticeState extends State<NoAudioNotice> {
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    TtsService.noAudio.addListener(_show);
  }

  @override
  void dispose() {
    TtsService.noAudio.removeListener(_show);
    _hide?.cancel();
    super.dispose();
  }

  void _show() {
    _hide?.cancel();
    _hide = Timer(const Duration(milliseconds: 2500), () => mounted ? setState(() => _hide = null) : null);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(child: widget.child),
        if (_hide != null)
          Positioned(
            left: 20,
            right: 20,
            bottom: MediaQuery.paddingOf(context).bottom + 24,
            child: IgnorePointer(
              child: Material(
                color: const Color(0xF2323232),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  child: Text(tr('이 기기에 미얀마어 음성이 없어 소리를 낼 수 없어요.'), key: const ValueKey('no-audio'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 14)),
                ),
              ),
            ),
          ),
      ]);
}
