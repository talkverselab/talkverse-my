import 'dart:async';

import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/my_letters.dart';
import '../services/tts_service.dart';
import 'articulation_painter.dart';

/// 글자 탭 → 발음 상세 시트(일본어앱 가나 시트와 같은 틀).
/// 열리고 1초 뒤 자동 재생 · 다시 듣기 · IPA · 한글 근사 · 조음 위치 그림 · 모음 위치 · 성조 · 한국어 화자 비교.
Future<void> showLetterSoundSheet(BuildContext context, {required MyLetter letter, required Color color}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.washi,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (_) => LetterSoundSheet(letter: letter, color: color),
  );
}

class LetterSoundSheet extends StatefulWidget {
  final MyLetter letter;
  final Color color;
  const LetterSoundSheet({super.key, required this.letter, required this.color});

  @override
  State<LetterSoundSheet> createState() => _LetterSoundSheetState();
}

class _LetterSoundSheetState extends State<LetterSoundSheet> {
  Timer? _autoPlay;

  void _play() => TtsService.instance.speak(widget.letter.glyph);

  @override
  void initState() {
    super.initState();
    _autoPlay = Timer(const Duration(seconds: 1), _play);
  }

  @override
  void dispose() {
    _autoPlay?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.letter;
    final color = widget.color;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, scroll) => SafeArea(
        top: false,
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(20, 12, 20, 32 + bottomInset(context)),
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: AppColors.sumiLight.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 92,
                  height: 92,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(l.glyph, style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w700, color: AppColors.washi, height: 1.3)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.roman, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
                      const SizedBox(height: 4),
                      Text('IPA [${l.ipa}]', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                      const SizedBox(height: 2),
                      if (showHangulReading) Text(trf('한글 근사: {0}', [l.hangul]), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.sumiLight)),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('letter-replay'),
                  iconSize: 44,
                  color: color,
                  tooltip: tr('다시 듣기'),
                  icon: const Icon(Icons.play_circle_fill),
                  onPressed: _play,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(tr('소리가 안 나면 기기 설정의 TTS 에서 미얀마어 음성을 설치하세요.'),
                style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            const SizedBox(height: 14),
            _section(
              l.place != null ? tr('👄 소리나는 곳') : tr('👄 소리 내는 법'),
              l.place != null ? '${_placeName(l.place!)} · ${_manner(l.manner)}' : _manner(l.manner),
              color,
              child: l.place == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.all(6),
                            child: MouthSection(place: l.place!, color: color),
                          ),
                        ),
                      ),
                    ),
            ),
            if (l.vowel != null) ...[
              const SizedBox(height: 14),
              _section(
                tr('📍 모음 위치'),
                null,
                color,
                child: Center(
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 340), child: VowelChart(vowel: l.vowel!, color: color)),
                ),
              ),
            ],
            if (l.tone != null) ...[
              const SizedBox(height: 14),
              _section(tr('🎵 성조'), null, color, child: ToneContour(tone: l.tone!, color: color)),
            ],
            const SizedBox(height: 14),
            // 한국어 소리와 견준 설명(한글 표기) — 한국어 화면에서만(EN_SCREEN_CHECK 「한국어와 비교」)
            if (showHangulReading) _section(tr('🇰🇷 한국어 화자에게'), trf('비슷한 소리: {0}\n다른 점: {1}', [l.similar, l.diff]), color),
          ],
        ),
      ),
    );
  }

  static String _placeName(Artic a) => switch (a) {
        Artic.lips => tr('입술'),
        Artic.teeth => tr('이(혀끝을 윗니에)'),
        Artic.alveolar => tr('잇몸(치경)'),
        Artic.palate => tr('센입천장(경구개)'),
        Artic.velum => tr('여린입천장(연구개)'),
        Artic.glottis => tr('성문(목청)'),
      };

  Widget _section(String title, String? body, Color color, {Widget? child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.washiDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
          if (body != null) ...[
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(fontSize: 13.5, height: 1.55, color: AppColors.sumi)),
          ],
          if (child != null) ...[const SizedBox(height: 8), child],
        ],
      ),
    );
  }
}

/// 소리 내는 방법 이름(my_letters.dart 의 manner) — 화면 언어로.
String _manner(String m) => <String, String>{
      '비음 + y': tr('비음 + y'),
      '비음': tr('비음'),
      '비음 모음': tr('비음 모음'),
      '입술소리 + y': tr('입술소리 + y'),
      '무성 설측음': tr('무성 설측음'),
      '유성 마찰음': tr('유성 마찰음'),
      '유성 파열음(성대 울림)': tr('유성 파열음(성대 울림)'),
      '낮은 성조': tr('낮은 성조'),
      '마찰음': tr('마찰음'),
      '반모음': tr('반모음'),
      '막힌 받침': tr('막힌 받침'),
      '짧은 삐걱 성조': tr('짧은 삐걱 성조'),
      '유기 마찰음(숨 섞임)': tr('유기 마찰음(숨 섞임)'),
      '치 마찰음': tr('치 마찰음'),
      '무성 비음': tr('무성 비음'),
      '높은 성조': tr('높은 성조'),
      '성문 마찰음': tr('성문 마찰음'),
      '모음 받침': tr('모음 받침'),
      '막힌 성조': tr('막힌 성조'),
      '비음 받침': tr('비음 받침'),
      '무기 파열음(숨 없음)': tr('무기 파열음(숨 없음)'),
      '파찰음': tr('파찰음'),
      '유기 파열음(숨 세게)': tr('유기 파열음(숨 세게)'),
      '성문 폐쇄음': tr('성문 폐쇄음'),
      '무기 마찰음(숨 없음)': tr('무기 마찰음(숨 없음)'),
      '설측음': tr('설측음'),
    }[m] ??
    m;
