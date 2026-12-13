import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/account.dart';
import '../widgets/legal_links.dart';

/// 로그인 — Talkverse 공용 계정. 서버에 설정된 제공자만 버튼으로 보인다(iOS 는 Apple 네이티브 항상).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  static Future<bool?> open(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  List<String>? providers;
  String? busy;
  String? error;
  bool emailOpen = false; // 이메일(심사·테스트용 데모 계정) 로그인 칸
  final emailCtl = TextEditingController();
  final pwCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Account.providers().then((p) => mounted ? setState(() => providers = p) : null);
  }

  bool _ready(String p) => p == 'apple' ? (providers?.contains('apple') ?? true) : (providers?.contains(p) ?? false);

  Future<void> _go(String p) async {
    if (!_ready(p)) {
      setState(() => error = t2('${_name(p)} 로그인은 준비 중입니다. 지금은 Apple 로그인이나 이메일 로그인을 써 주세요.', '${_name(p)} sign-in is coming soon. Please use Apple or email sign-in for now.'));
      return;
    }
    setState(() { busy = p; error = null; });
    try {
      final ok = await Account.signIn(p);
      if (ok && mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = t2('로그인하지 못했습니다. 잠시 후 다시 시도해 주세요.', 'Sign-in failed. Please try again.'));
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Future<void> _goEmail() async {
    if (emailCtl.text.trim().isEmpty || pwCtl.text.isEmpty) return;
    setState(() { busy = 'password'; error = null; });
    try {
      final ok = await Account.signInPassword(emailCtl.text, pwCtl.text);
      if (ok && mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = t2('이메일 또는 비밀번호가 맞지 않습니다.', 'Email or password is incorrect.'));
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  @override
  void dispose() {
    emailCtl.dispose();
    pwCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(t2('로그인', 'Sign in'))),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                shrinkWrap: true,
                children: [
                  Text(t2('Talkverse 계정', 'Talkverse account'),
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Text(
                    t2('로그인은 선택입니다. 계정 하나로 미얀마어유니버스와 Talkverse 언어 앱, talkverse.uk 를 함께 씁니다.',
                        'Signing in is optional. One account works across Burmese Universe, the Talkverse language apps and talkverse.uk.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, color: AppColors.gualdaDeep, height: 1.5),
                  ),
                  const SizedBox(height: 28),
                  if (providers == null)
                    const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
                  else
                    // 늘 네 가지를 이 순서로(사용자 지시 2026-11-02 "구글 네이버 다음(카카오) 애플"); 서버에 아직 없는 제공자는 숨김(심사 점검 11-23 — 「준비 중」 입구 없애기)
                    for (final p in const ['google', 'naver', 'kakao', 'apple']) if (_ready(p)) Padding(padding: const EdgeInsets.only(bottom: 12), child: _button(p)),
                  // 로그인 동의 안내(출시 점검 2026-11-09)
                  const SizedBox(height: 4),
                  LegalLinks(lead: tr('로그인하면 이용약관에 동의하고, 개인정보처리방침에 따른 정보(이메일·이름·계정 ID) 수집에 동의하는 것으로 봅니다.')),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                  ],
                  // 이메일 로그인 — App Store 심사자용 데모 계정 등 서버가 허용한 계정만(사용자 지시 2026-11-02). 항상 작게 둔다.
                  const SizedBox(height: 18),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => emailOpen = !emailOpen),
                      // 이메일 로그인은 심사용 데모 계정만 된다 — 그렇게 적는다(외부 리뷰 12-13)
                      child: Text(tr('심사용 데모 계정으로 로그인'), style: const TextStyle(fontSize: 12.5, color: AppColors.gualdaDeep)),
                    ),
                  ),
                  if (emailOpen) ...[
                    TextField(controller: emailCtl, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: InputDecoration(hintText: t2('이메일', 'Email'))),
                    const SizedBox(height: 8),
                    TextField(controller: pwCtl, obscureText: true, decoration: InputDecoration(hintText: t2('비밀번호', 'Password')), onSubmitted: (_) => _goEmail()),
                    const SizedBox(height: 10),
                    FilledButton(onPressed: busy != null ? null : _goEmail, child: Text(t2('로그인', 'Sign in'))),
                  ],
                ],
              ),
            ),
          ),
        ),
      );

  String _name(String p) => switch (p) { 'google' => 'Google', 'naver' => t2('네이버', 'Naver'), 'kakao' => t2('카카오', 'Kakao'), 'apple' => 'Apple', _ => p };

  Widget _button(String p) {
    final disabled = busy != null;
    if (p == 'apple') {
      return SizedBox(
        height: 50,
        child: AbsorbPointer(
          absorbing: disabled,
          child: SignInWithAppleButton(
            text: t2('Apple로 로그인', 'Sign in with Apple'),
            height: 50,
            borderRadius: const BorderRadius.all(Radius.circular(10)),
            onPressed: () => _go('apple'),
          ),
        ),
      );
    }
    final (label, bg, fg, mark) = switch (p) {
      'google' => (t2('Google로 로그인', 'Sign in with Google'), Colors.white, const Color(0xFF1F1F1F), 'G'),
      'kakao' => (t2('카카오 로그인', 'Sign in with Kakao'), const Color(0xFFFEE500), const Color(0xD9000000), 'K'),
      'naver' => (t2('네이버 로그인', 'Sign in with Naver'), const Color(0xFF03C75A), Colors.white, 'N'),
      _ => (p, AppColors.calDeep, Colors.black, '·'),
    };
    return SizedBox(
      height: 50,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          side: BorderSide(color: p == 'google' ? const Color(0xFF747775) : bg),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: disabled ? null : () => _go(p),
        child: Row(children: [
          SizedBox(width: 24, child: Text(mark, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: fg))),
          Expanded(child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: fg))),
          SizedBox(width: 24, child: busy == p ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg)) : null),
        ]),
      ),
    );
  }
}
