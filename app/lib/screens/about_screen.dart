import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../widgets/spanish_decor.dart';

/// 앱 소개 — 이 앱의 뼈대인 **절벽구간**을 설명한다(일본어앱 `about_screen.dart` 의 미얀마어판, 2026-11-07). 넓은 화면은 레일 맨 아래, 폰은 프로필 → 정보.
/// 머리글 → 1. 단어 기준 → 2. 산출 방식 → 3. 앱에서 쓰는 곳. 소수언어라 구간은 R3 까지, 그 뒤는 「보충」(1,500위까지).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr('앱 소개'), style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(tr('절벽구간 — 이 앱이 단어를 나누는 기준'), style: const TextStyle(color: AppColors.sumiLight, fontSize: 10, letterSpacing: 1)),
          ],
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)),
        children: [
          _Lead(text: tr('자막에서 자주 나오는 말은 아주 적습니다. 처음 47어가 전체의 55%를 차지하고, 122어면 70%입니다. 그 뒤로는 단어를 아무리 더 외워도 들리는 비율이 조금씩만 오릅니다 — 이 급한 경사를 「절벽」이라 부르고, 그 자리마다 구간을 나눕니다.')),
          const SizedBox(height: 18),
          _H(tr('1. 단어 기준')),
          const _CliffTable(),
          const SizedBox(height: 18),
          _H(tr('2. 산출 방식')),
          _Para(tr('말뭉치 — 공개 자막 2,345편, 1,667만 토큰 — 외국 작품 번역 자막 위주.')),
          _Para(tr('빈도 — 어절을 조사·어미 단위로 나눠 센 횟수.')),
          _Para(tr('구간 — 빈도순으로 누적해 55%·60%·70%에 처음 닿는 순위가 L0A·L0B·L1 의 끝입니다.')),
          const SizedBox(height: 18),
          _H(tr('3. 앱에서 쓰는 곳')),
          _Para(tr('절벽 단어 — L0A→L1·보충 순서로 20어씩 한 단원. 「회화 단어 포함」을 누르면 회화에 나오는 1,500위 밖 단어가 「회화」 구간으로 뒤에 붙습니다.')),
          _Para(tr('회화 — 편을 L1~L3 단계로 나눕니다. 문장의 단어를 누르면 단어창에서 구간을 볼 수 있습니다.')),
          const SizedBox(height: 24),
          const BandDivider(),
        ],
      ),
    );
  }
}

class _Lead extends StatelessWidget {
  final String text;
  const _Lead({required this.text});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.washiDeep, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(color: AppColors.sumi, fontSize: 14, height: 1.6)),
      );
}

class _H extends StatelessWidget {
  final String text;
  const _H(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
      );
}

class _Para extends StatelessWidget {
  final String text;
  const _Para(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppColors.sumiLight, fontSize: 13, height: 1.55)),
      );
}

/// 구간표 — 순위 범위 · 개수 · 누적 %. 막대는 구간 등폭 4칸.
class _CliffTable extends StatelessWidget {
  const _CliffTable();

  static const _colors = [AppColors.beni, AppColors.kinDeep, AppColors.matcha, AppColors.muted];

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('L0A', '1-47', 47, '55%'),
      ('L0B', '48-60', 13, '60%'),
      ('L1', '61-122', 62, '70%'),
      (tr('보충'), '123-1,500', 1378, '89.0%'),
    ];
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                for (var i = 0; i < _colors.length; i++)
                  Expanded(
                    child: Container(
                      height: 10,
                      margin: EdgeInsets.only(right: i < _colors.length - 1 ? 2 : 0),
                      decoration: BoxDecoration(color: _colors[i], borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
              ],
            ),
          ),
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.line, width: i == 0 ? 0 : 0.6))),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: _colors[i], borderRadius: BorderRadius.circular(2)),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(rows[i].$1, style: const TextStyle(color: AppColors.washi, fontSize: 10, fontWeight: FontWeight.w800))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(rows[i].$2, style: const TextStyle(color: AppColors.sumi, fontSize: 13, fontWeight: FontWeight.w700))),
                  Expanded(child: Text(trf('{0}어', [_comma(rows[i].$3)]), textAlign: TextAlign.right, style: const TextStyle(color: AppColors.sumiLight, fontSize: 12))),
                  Expanded(
                    child: Text(trf('누적 {0}', [rows[i].$4]), textAlign: TextAlign.right, style: const TextStyle(color: AppColors.sumi, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  static String _comma(int n) => n >= 1000 ? '${n ~/ 1000},${(n % 1000).toString().padLeft(3, '0')}' : '$n';
}
