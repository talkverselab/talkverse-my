import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/achievement_service.dart';
import '../services/dialogue_service.dart';
import '../services/learner_prefs.dart';
import '../services/my_script.dart';
import '../services/tts_service.dart';

/// 「글자 조립 시트」 — 시안 my-01 §제안 칸 ①(사용자 통과 2026-11-03, 그림 `data/review/uxui/sian_my_02.jpg`).
///
/// 문장을 길게 누르면 아래에서 올라온다(탭은 단어 시트, 2026-11-07). 낱말을 음절 카드로 나누고, 카드마다
/// 색 블록(자음 남색 · 반모음 인디고 · 모음 연인디고 · 받침 오커 · 성조 분홍) + 「လ + ◌က်」 조각 줄 + 역할 한 줄.
/// 규칙은 `services/my_script.dart`(순수 Dart). 연 음절은 성과 「본 글자」로 센다.
/// 남/여 말투 칩은 성별판 데이터가 없어 넣지 않는다.
class GlyphSheet extends StatefulWidget {
  final Dialogue dialogue;
  final DialogueTurn turn;
  const GlyphSheet({super.key, required this.dialogue, required this.turn});

  static Future<void> show(BuildContext context, Dialogue d, DialogueTurn t) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: AppColors.washi,
        constraints: const BoxConstraints(maxWidth: 760),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => GlyphSheet(dialogue: d, turn: t),
      );

  static const roleColors = {
    GlyphRole.consonant: Color(0xFF0A2540),
    GlyphRole.medial: Color(0xFF635BFF),
    GlyphRole.vowel: Color(0xFFA9A4FF),
    GlyphRole.coda: Color(0xFFA8861C),
    GlyphRole.tone: Color(0xFFE86A8C),
    GlyphRole.other: Color(0xFF8E8579),
  };

  static String roleName(GlyphRole r) => switch (r) {
        GlyphRole.consonant => tr('자음'),
        GlyphRole.medial => tr('반모음'),
        GlyphRole.vowel => tr('모음'),
        GlyphRole.coda => tr('받침'),
        GlyphRole.tone => tr('성조'),
        GlyphRole.other => tr('그대로'),
      };

  @override
  State<GlyphSheet> createState() => _GlyphSheetState();
}

class _GlyphSheetState extends State<GlyphSheet> {
  static const _slowRate = 0.3; // 천천히(재생 패널 기본 0.45 보다 느리게)
  late final List<List<String>> _words = MyScript.words(widget.turn.tl);
  int? _added;

  @override
  void initState() {
    super.initState();
    AchievementService.instance.markGlyphs(_words.expand((w) => w)).then((n) {
      if (mounted) setState(() => _added = n);
    });
  }

  String get _ttsText => widget.turn.tl.replaceAll(RegExp(r'\([^)]*\)'), '').replaceAll(RegExp(r'\{[a-z_]+\}'), '').trim();

  void _speakSlow() => TtsService.instance.speakAs(_ttsText, gender: widget.dialogue.voiceGender(widget.turn.speaker), rate: _slowRate);

  @override
  Widget build(BuildContext context) {
    final t = widget.turn;
    final cards = <Widget>[];
    for (var w = 0; w < _words.length; w++) {
      if (w > 0) cards.add(const SizedBox(width: 6));
      for (final s in _words[w]) {
        cards.add(_SyllableCard(syllable: s));
      }
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(18, 12, 12, 16 + bottomInset(context)),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('글자 조립'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 1)),
              const SizedBox(height: 2),
              Text(LearnerPrefs.fill(t.tl), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.4)),
              if (t.rd.isNotEmpty) Text(LearnerPrefs.fill(t.rd, ko: true), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              if (t.ko.isNotEmpty) Text(LearnerPrefs.fill(t.ko, ko: true), style: const TextStyle(fontSize: 13.5, color: AppColors.sumiLight, height: 1.35)),
            ]),
          ),
          IconButton(tooltip: tr('닫기'), onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.close, color: AppColors.sumi)),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.start, children: cards),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 4, children: [
          for (final r in GlyphRole.values.where((r) => r != GlyphRole.other))
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 12, height: 8, decoration: BoxDecoration(color: GlyphSheet.roleColors[r], borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 4),
              Text(GlyphSheet.roleName(r), style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w700)),
            ]),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          OutlinedButton.icon(
            onPressed: _speakSlow,
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.beni, side: const BorderSide(color: AppColors.beni)),
            icon: const Text('🔊'),
            label: Text(tr('천천히')),
          ),
          if (_added != null)
            Text(
              _added! > 0 ? trf('본 글자 +{0} (나 탭에 기록)', [_added]) : trf('본 글자 {0}', [AchievementService.instance.glyphsSeen]),
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w700),
            ),
        ]),
      ]),
    );
  }
}

/// 음절 카드: 큰 음절 · 색 블록 · 조각 줄 · 역할 한 줄.
class _SyllableCard extends StatelessWidget {
  final String syllable;
  const _SyllableCard({required this.syllable});

  @override
  Widget build(BuildContext context) {
    final ps = MyScript.pieces(syllable);
    final cap = MyScript.caption(syllable);
    return Container(
      width: 112,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(12), boxShadow: kCardShadow),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(fit: BoxFit.scaleDown, child: Text(syllable, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.5))),
        const SizedBox(height: 4),
        Row(children: [
          for (final p in ps)
            Expanded(
              child: Tooltip(
                message: GlyphSheet.roleName(p.role),
                child: Container(height: 10, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: BoxDecoration(color: GlyphSheet.roleColors[p.role], borderRadius: BorderRadius.circular(2))),
              ),
            ),
        ]),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(TextSpan(children: [
            for (var i = 0; i < ps.length; i++) ...[
              if (i > 0) const TextSpan(text: ' + ', style: TextStyle(color: AppColors.muted)),
              TextSpan(text: ps[i].display, style: TextStyle(color: GlyphSheet.roleColors[ps[i].role], fontWeight: FontWeight.w800)),
            ],
          ]), style: const TextStyle(fontSize: 14, height: 1.5)),
        ),
        if (cap.isNotEmpty && showHangulReading) ...[ // 음절 설명은 한글 소리로 적혀 있어 한국어 화면에서만
          const SizedBox(height: 4),
          Text(tr(cap), textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: AppColors.sumiLight, height: 1.3)),
        ],
      ]),
    );
  }
}
