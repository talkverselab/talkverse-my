import 'custom_script_screen.dart' show kCustomScriptLive;
import '../services/usage.dart';
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/account.dart';
import '../data/purchase.dart';
import '../widgets/legal_links.dart';
import 'login_screen.dart';
import 'grammar_lesson_screen.dart' show GrammarLesson;
import '../services/curriculum_service.dart';

/// 이용권 시트 — 상품 고르기 + 인앱 결제(새 가격표 2026-11-09, 일본어앱 6ed3774 방식).
/// 스토어 규정: 가격·기간·자동 갱신·해지 방법을 구매 버튼 가까이, 평생은 「서비스 운영 기간 동안」, 구매 복원,
/// 미리 선택된 상품 없음, 약관·개인정보처리방침 링크. 앱 안에서는 사이트 가격을 안내·유도하지 않는다.
/// 출시 때는 잠근 콘텐츠가 없다(전부 무료) — 이 시트는 프로필 → 이용권에서만 열린다.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  static Future<void> show(BuildContext context) {
    Purchase.status.value = null;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.cal,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => const PaywallScreen(),
    );
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String? _sel; // 미리 고르지 않는다
  bool _paidGrammar = false; // 무료 한도 위에 문법 강의가 실제로 있을 때만 혜택 줄에 적는다

  @override
  void initState() {
    super.initState();
    Purchase.ensureProducts();
    GrammarLesson.loadAll().then((l) {
      if (mounted && l.any((x) => x.number > CurriculumService.instance.freeSteps)) setState(() => _paidGrammar = true);
    }).catchError((_) {});
  }

  String _title(Plan p) => switch ((p.bundle, p.months)) {
        (false, 1) => tr('1개월'),
        (false, 3) => tr('3개월'),
        (false, 12) => tr('1년'),
        (false, _) => tr('평생 이용권(서비스 운영 기간 동안)'),
        (true, 12) => tr('종합 패키지 1년 — 모든 언어'),
        (true, _) => tr('종합 패키지 평생 — 모든 언어(서비스 운영 기간 동안)'),
      };

  String _terms(Plan p) => p.lifetime
      ? tr('한 번 결제 · 자동 갱신 없음')
      : p.months == 1
          ? tr('매달 자동 갱신 · 언제든 해지')
          : trf('{0}마다 자동 갱신 · 언제든 해지', [p.months == 12 ? tr('1년') : trf('{0}개월', [p.months])]);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: Purchase.status,
      builder: (c, st, _) {
        if (st == 'done' || st == 'restored') {
          WidgetsBinding.instance.addPostFrameCallback((_) { if (Navigator.canPop(c)) Navigator.pop(c); });
        }
        final busy = st == 'pending';
        return ValueListenableBuilder(
          valueListenable: Purchase.products,
          builder: (c, _, _) {
            final sel = _sel == null ? null : Purchase.plan(_sel!);
            final selPrice = sel == null ? null : Purchase.price(sel.id);
            // 스토어 가격을 받은 상품만 — 없는 묶음은 제목도 그리지 않는다(외부 리뷰 12-13)
            final langPlans = Purchase.plans.where((x) => !x.bundle && Purchase.price(x.id) != null).toList();
            final bundlePlans = Purchase.plans.where((x) => x.bundle && Purchase.price(x.id) != null).toList();
            final anyPlan = langPlans.isNotEmpty || bundlePlans.isNotEmpty;
            return SafeArea(
              top: false,
              child: Stack(children: [
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottomInset(context)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(padding: const EdgeInsets.only(right: 40), child: Text(tr('미얀마어유니버스'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.rojo))),
                  Text(tr('이용권 선택'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.tinta)),
                  const SizedBox(height: 10),
                  // 혜택 = PAYWALL_SPEC §2 유료 목록 그대로
                  _row(Icons.check_circle, tr('토크버스 커리큘럼 2단계 이상')),
                  // 회화 잠금은 편마다 붙은 free 표시를 따른다(1단계 절반·2·3단계 다섯 편씩 무료) — 혜택 줄도 그대로(외부 리뷰 12-13)
                  _row(Icons.check_circle, tr('회화 전체 — 1단계 나머지 절반과 2·3단계(중급·고급)')),
                  if (_paidGrammar) _row(Icons.check_circle, tr('문법 3단계부터')),
                  _row(Icons.check_circle, tr('언어감각 익히기 S6부터')),
                  if (kCustomScriptLive) _row(Icons.check_circle, tr('맞춤 회화 만들기 (로그인 필요)')), // 서버가 계정 이용권으로 확인 — 미리 알린다(외부 리뷰 12-13)
                  _row(Icons.check_circle, isIOS ? tr('로그인하면 아이폰·아이패드 어디서나') : tr('로그인하면 휴대폰·태블릿 어디서나')),
                  _row(Icons.check_circle_outline, _paidGrammar ? tr('커리큘럼 1단계, 회화 1단계 절반과 2·3단계 다섯 편씩, 글자·발음·단어, 문법 1~2단계, 언어감각 S1~S5는 무료') : tr('커리큘럼 1단계, 회화 1단계 절반과 2·3단계 다섯 편씩, 글자·발음·단어, 문법, 언어감각 S1~S5는 무료'), muted: true),
                  ValueListenableBuilder<String>(
                    valueListenable: Purchase.productsState,
                    builder: (c, ps, _) => ps != 'fail'
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Text(tr('스토어에 연결하지 못했습니다. 잠시 뒤 다시 시도해 주세요.'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Row(children: [
                                Expanded(child: OutlinedButton(onPressed: () => Purchase.loadProducts(), child: Text(tr('다시 시도')))),
                                const SizedBox(width: 8),
                                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(tr('닫기')))),
                              ]),
                            ]),
                          ),
                  ),
                  const SizedBox(height: 10),
                  if (langPlans.isNotEmpty) ...[
                    Text(tr('미얀마어'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.tintaLight)),
                    const SizedBox(height: 6),
                    for (final p in langPlans) _planTile(p, busy),
                  ],
                  if (bundlePlans.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(tr('종합 패키지 — Talkverse 모든 언어 앱'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.tintaLight)),
                    const SizedBox(height: 6),
                    for (final p in bundlePlans) _planTile(p, busy),
                  ],
                  const SizedBox(height: 10),
                  if (st == 'error') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('결제를 마치지 못했습니다. 다시 시도해 주세요.'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700))),
                  if (st == 'nothing') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('복원할 구매가 없습니다.'), style: const TextStyle(color: AppColors.gualdaDeep, fontWeight: FontWeight.w700))),
                  // 구매 버튼 바로 위: 갱신·해지 안내(고른 상품이 있으면 그 가격·기간까지)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      sel == null
                          ? tr('구독(1개월·3개월·1년)은 기간이 끝나면 같은 가격으로 자동 갱신되며 언제든 해지할 수 있습니다. 평생 이용권은 한 번 결제이며 자동 갱신되지 않습니다.')
                          : sel.lifetime
                              ? trf('{0} · {1} · 한 번 결제, 자동 갱신 없음', [_title(sel), selPrice ?? '—'])
                              : trf('{0} · {1} · 기간이 끝나면 같은 가격으로 자동 갱신됩니다. 갱신 24시간 전까지 해지하면 다음 결제가 되지 않습니다.', [_title(sel), selPrice ?? '—']),
                      style: const TextStyle(fontSize: 12, color: AppColors.tinta, height: 1.45, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (anyPlan) FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.rojo, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(54), textStyle: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                    onPressed: busy || sel == null || selPrice == null ? null : () => Purchase.buy(sel.id),
                    child: busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : Text(sel == null
                            ? tr('이용권을 골라 주세요')
                            : selPrice == null
                                ? (Purchase.productsState.value == 'fail' ? tr('잠시 뒤 다시 시도해 주세요') : tr('스토어에 연결하는 중…'))
                                : '${tr('구매')} · $selPrice'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isIOS
                        ? tr('구독 해지: 설정 → 내 이름(Apple ID) → 구독 → Talkverse → 구독 취소')
                        : tr('구독 해지: Google Play → 프로필 → 결제 및 정기 결제 → 정기 결제 → Talkverse → 해지'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.tintaLight, height: 1.4),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton(onPressed: busy ? null : () => Purchase.restore(), child: Text(tr('이전 구매 복원'))),
                  const SizedBox(height: 6),
                  ValueListenableBuilder(
                    valueListenable: Account.user,
                    builder: (c, u, _) => u == null
                        ? TextButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                            child: Text(t2('로그인하면 다른 기기에서도 이용권이 열립니다 (선택)', 'Sign in to use the pass on other devices (optional)'), style: const TextStyle(fontSize: 12.5)),
                          )
                        : Text(t2('로그인됨 — 구매는 Talkverse 계정에 기록되어 다른 기기에서도 열립니다.', 'Signed in — the purchase is saved to your Talkverse account and opens on other devices.'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.gualdaDeep)),
                  ),
                  Text(
                    isIOS ? '${tr('결제는 App Store 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다. 숨은 요금은 없습니다.')} ${tr(Usage.storeRefundLine)}' : '${tr('결제는 Google Play 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다. 숨은 요금은 없습니다.')} ${tr(Usage.storeRefundLine)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: AppColors.gualdaDeep, height: 1.4),
                  ),
                  const LegalLinks(),
                ]),
              ),
              // 오른쪽 위 닫기 — 스크롤과 상관없이 항상 보인다(외부 리뷰 12-13)
              Positioned(
                top: 0,
                right: 4,
                child: IconButton(tooltip: tr('닫기'), icon: const Icon(Icons.close, color: AppColors.tinta), onPressed: () => Navigator.maybePop(c)),
              ),
              ]),
            );
          },
        );
      },
    );
  }

  Widget _planTile(Plan p, bool busy) {
    final on = _sel == p.id;
    final price = Purchase.price(p.id) ?? '—'; // 가격은 스토어 값만(코드에 원화·할인 표시 없음, PAYWALL_SPEC §3)
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        selected: on,
        button: true,
        label: '${_title(p)} $price ${_terms(p)}',
        excludeSemantics: true,
        child: InkWell(
          key: ValueKey('plan_${p.id}'),
          borderRadius: BorderRadius.circular(12),
          onTap: busy ? null : () => setState(() => _sel = p.id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: on ? AppColors.rojo.withValues(alpha: 0.08) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? AppColors.rojo : AppColors.gualda, width: on ? 2 : 1),
            ),
            child: Row(children: [
              Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, size: 20, color: on ? AppColors.rojo : AppColors.gualdaDeep),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_title(p), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.tinta)),
                  Text(_terms(p), style: const TextStyle(fontSize: 11.5, color: AppColors.tintaLight)),
                ]),
              ),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(price, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.tinta)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text, {bool muted = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: muted ? AppColors.gualdaDeep : AppColors.oliva),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13.5, height: 1.35, color: muted ? AppColors.gualdaDeep : AppColors.tinta, fontWeight: FontWeight.w600))),
        ]),
      );
}
