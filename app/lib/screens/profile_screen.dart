import 'ui_lang_select_screen.dart';
import 'package:flutter/material.dart';
import '../core/prefs.dart';

import 'about_screen.dart';
import 'login_screen.dart';
import 'sync_screen.dart';

import '../core/pane.dart';
import '../core/theme.dart';
import '../embed.dart';
import '../widgets/achievement_desk.dart';
import '../widgets/reading_toggle.dart';
import '../widgets/spanish_decor.dart';
import '../widgets/legal_links.dart';
import '../widgets/usage_rate_tile.dart';
import '../core/l10n.dart';
import '../core/platform.dart';
import '../data/account.dart';
import '../data/entitlement.dart';
import '../data/purchase.dart';
import '../services/achievement_service.dart';
import '../services/content_sync.dart';
import '../services/learner_prefs.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 프로필 — 계정 · 성과 · 기록 · 학습자 프로필 · 설정 · 정보(2026-11-07, 일본어앱 메뉴 정리).
/// 앱 버전 글자(「0.1.0 (36)」) — 앱을 켤 때 한 번 읽어 둔다(embed.dart).
class AppVersion {
  static String text = '';
  static Future<void> load() async {
    try {
      final i = await PackageInfo.fromPlatform();
      text = '${i.version} (${i.buildNumber})';
    } catch (_) {}
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  /// 회화 진행·성과·말하기 기록을 지운다(메모·외운 단어는 그대로).
  Future<void> _resetProgress(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('학습 기록 초기화')),
        content: Text(tr('회화 진행·성과·말하기 기록을 모두 지웁니다. 메모는 유지돼요.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('취소'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('초기화'), style: const TextStyle(color: AppColors.beni))),
        ],
      ),
    );
    if (ok != true) return;
    await appDb.delete(appDb.userProgress).go();
    await AchievementService.instance.reset();
    final prefs = await Prefs.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith('speak_best_') || k.startsWith('card:')).toList()) {
      await prefs.remove(k);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('초기화 완료'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(tr('프로필'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset(context)),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.rojoDeep, AppColors.rojo],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.gualda, width: 1.5),
            ),
            child: Row(
              children: [
                const TileBadge(text: 'MY', size: 60, color: AppColors.lusa),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('학습자'),
                        style: TextStyle(
                          color: AppColors.cal,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        tr('초급'),
                        style: TextStyle(
                          color: AppColors.gualdaBright,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionTitle(t2('계정', 'Account')),
          const SizedBox(height: 8),
          const _AccountSection(),
          const SizedBox(height: 18),
          _SectionTitle(tr('성과')),
          const SizedBox(height: 8),
          _SettingsGroup(items: [
            _SettingItem(icon: Icons.emoji_events_outlined, title: tr('성과 보기'), subtitle: tr('완주한 편 · 그림 카드 · 본 글자'), onTap: () => openPane(context, (_) => const _AchievementPage())),
          ]),
          const SizedBox(height: 18),
          _SectionTitle(tr('기록')),
          const SizedBox(height: 8),
          _SettingsGroup(items: [
            _SettingItem(icon: Icons.restart_alt, title: tr('학습 기록 초기화'), subtitle: tr('회화 진행·성과·말하기 기록 지우기'), onTap: () => _resetProgress(context)),
          ]),
          const SizedBox(height: 18),
          // 학습자 프로필(일본어앱 learner_prefs) — 이름 → 회화의 학습자(A) 이름, 성별 → A 의 목소리(나중엔 장면 그림의 A 도)
          _SectionTitle(tr('학습자 프로필')),
          const SizedBox(height: 8),
          const _LearnerSection(),
          const SizedBox(height: 18),
          _SectionTitle(tr('설정')),
          const SizedBox(height: 8),
          ListenableBuilder(
            listenable: Listenable.merge([LearnerPrefs.readingAid, ContentSync.instance.progress]),
            builder: (context, _) {
              final aid = LearnerPrefs.readingAid.value;
              final sync = ContentSync.instance;
              final (n, mb) = sync.estimate;
              return _SettingsGroup(items: [
              // 통합 앱(Talkverse)에서만: 다른 언어로(2026-11-09, EMBED_GUIDE 6)
              if (switchLanguage != null)
                _SettingItem(icon: Icons.swap_horiz, title: tr('다른 언어 배우기'), subtitle: tr('Talkverse 의 다른 언어로 이동'), onTap: switchLanguage),
              _SettingItem(
                  icon: Icons.language,
                  title: tr('언어 / Language'),
                  subtitle: AppLangPrefs.lang.value.label,
                  onTap: () => openPane(context, (_) => const UiLangSelectScreen())),
              _SettingItem(
                  icon: Icons.text_fields,
                  title: tr('읽기 보조'),
                  subtitle: aid ? tr('표시 — 탭하면 숨김') : tr('미표시(기본) — 힘들어도 보지 않고 익혀보세요'),
                  onTap: () => ReadingToggleAction.toggle(context)),
              // 처음에 「나중에」를 골랐거나 받다 멈춘 그림을 이어 받는다(12-25)
              _SettingItem(
                  icon: Icons.download_outlined,
                  title: tr('그림 내려받기'),
                  subtitle: !sync.listed ? tr('탭해서 확인') : n == 0 ? tr('그림을 모두 받았어요.') : trf('그림 {0}장 · 약 {1}MB', [n, mb]),
                  onTap: sync.listed && n == 0 ? null : () => openFull(context, (_) => const SyncScreen())),
              ]);
            },
          ),
          const SizedBox(height: 16),
          _SectionTitle(tr('정보')),
          const SizedBox(height: 8),
          _SettingsGroup(items: [
            _SettingItem(icon: Icons.menu_book_outlined, title: tr('앱 소개'), subtitle: tr('절벽구간 — 이 앱이 단어를 나누는 기준'), onTap: () => openPane(context, (_) => const AboutScreen())),
            _SettingItem(icon: Icons.description_outlined, title: tr('이용약관'), subtitle: 'talkverse.uk/terms', onTap: () => Legal.open(Legal.terms)),
            _SettingItem(icon: Icons.privacy_tip_outlined, title: tr('개인정보처리방침'), subtitle: 'talkverse.uk/talkverse/my/privacy', onTap: () => Legal.open(Legal.privacy)),
            _SettingItem(icon: Icons.info_outline, title: tr('앱 버전'), subtitle: AppVersion.text), // 실제 버전(외부 리뷰 12-13 — 「0.1.0 · alpha」 고정 글자였음)
            _SettingItem(icon: Icons.copyright, title: tr('저작권'), subtitle: tr('미얀마어유니버스 · 2026')),
          ]),
          const SizedBox(height: 20),
          const BandDivider(),
          const SizedBox(height: 12),
          const Center(child: SolMark(size: 28)),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

/// 프로필 → 성과: 진행 탭과 같은 성과 데스크.
class _AchievementPage extends StatelessWidget {
  const _AchievementPage();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cal,
        appBar: AppBar(title: Text(tr('성과'))),
        body: SingleChildScrollView(padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset(context)), child: const AchievementDesk()),
      );
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 15,
        color: AppColors.tinta,
        letterSpacing: 2,
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<_SettingItem> items;
  const _SettingsGroup({required this.items});

  @override
  Widget build(BuildContext context) {
    // ListTile 은 가장 가까운 Material 에 바탕·물결을 그린다 — 색 있는 상자 안이면 Material 로 감싼다(디버그 단언 방지).
    return Material(
      color: AppColors.cal,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: AppColors.gualda.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            ListTile(
              onTap: items[i].onTap,
              leading: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.rojo.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.rojo, width: 0.8),
                ),
                child: Icon(items[i].icon, color: AppColors.rojo, size: 18),
              ),
              title: Text(items[i].title,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.tinta)),
              subtitle: Text(items[i].subtitle,
                  style: const TextStyle(color: AppColors.tintaLight, fontSize: 11)),
              trailing: items[i].onTap == null ? null : const Icon(Icons.chevron_right, color: AppColors.rojo, size: 18),
            ),
            if (i < items.length - 1)
              Container(height: 0.5, color: AppColors.gualda.withValues(alpha: 0.3)),
          ],
        ],
      ),
    );
  }
}

class _SettingItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  _SettingItem({required this.icon, required this.title, required this.subtitle, this.onTap});
}


/// 계정 칸 — Talkverse ID 로그인(선택)·로그아웃·계정 삭제 + 이용권(1개월·3개월·1년·평생, 2026-11-09)·구매 복원 (한자 앱 me_screen `_account` 방식, 2026-11-02).
class _AccountSection extends StatelessWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Map<String, dynamic>?>(
        valueListenable: Account.user,
        builder: (context, u, _) => ValueListenableBuilder<Map<String, int>>(
          valueListenable: Purchase.owned,
          builder: (context, _, _) => Column(children: [
          _SettingsGroup(items: [
            if (u == null)
              _SettingItem(
                  icon: Icons.account_circle_outlined,
                  title: t2('로그인', 'Sign in'),
                  subtitle: t2('선택 · Talkverse 계정 하나로 모든 앱에서', 'Optional · one Talkverse account for every app'),
                  onTap: () => LoginScreen.open(context))
            else ...[
              _SettingItem(
                  icon: Icons.account_circle,
                  title: (u['display_name'] as String?) ?? t2('이름 없음', 'No name'),
                  subtitle: (u['email'] as String?) ?? t2('Talkverse 계정', 'Talkverse account')),
              _SettingItem(icon: Icons.logout, title: t2('로그아웃', 'Sign out'), subtitle: '', onTap: () => Account.signOut()),
              _SettingItem(
                  icon: Icons.person_remove_outlined,
                  title: t2('계정 삭제', 'Delete account'),
                  subtitle: t2('모든 기기에서 계정과 로그인 정보를 지웁니다', 'Erase your account and sign-in on every device'),
                  onTap: () => _confirmDelete(context)),
            ],
            _SettingItem(
                icon: Icons.workspace_premium_outlined,
                title: tr('이용권'),
                subtitle: Entitlement.premium ? t2('이용 중', 'Active') : tr('1개월·3개월·1년·평생 · 구매 또는 이전 구매 복원'),
                onTap: () => Entitlement.showPaywall(context)),
            _SettingItem(
                icon: Icons.restore,
                title: t2('구매 복원', 'Restore purchases'),
                subtitle: t2('이전에 산 이용권을 이 기기에서 다시 엽니다', 'Unlock a pass you bought before'),
                onTap: () => Purchase.restore()),
          ]),
          if (u != null) const UsageRateTile(), // 유료 화면 열람률(환불 기준, 베트남어 기준 b333a09)
          ]),
        ),
      );

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t2('계정을 삭제할까요?', 'Delete your account?')),
        content: Text(t2(
            'Talkverse 계정과 이름·이메일·로그인 정보가 지워지고 모든 기기에서 로그아웃됩니다. 이 기기의 학습 기록은 그대로 남습니다. 되돌릴 수 없습니다.',
            'Your Talkverse account, name, email and sign-in methods will be erased and you will be signed out on every device. Study progress on this device stays. This cannot be undone.') +
            '\n\n${tr('구독은 계정을 지워도 해지되지 않아요. App Store 나 Google Play 에서 따로 해지해 주세요.')}'), // 외부 리뷰 12-13
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t2('취소', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(t2('삭제', 'Delete'), style: const TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Account.deleteAccount();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t2('삭제하지 못했습니다. 네트워크를 확인하고 다시 시도해 주세요.', 'Could not delete. Check your connection and try again.'))));
      }
    }
  }
}

/// 학습자 프로필 — 이름(회화 속 학습자 A)·성별(A 의 목소리). 일본어앱·인도네시아어앱과 같은 칸.
class _LearnerSection extends StatelessWidget {
  const _LearnerSection();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: LearnerPrefs.name,
        builder: (context, name, _) => ValueListenableBuilder<String>(
          valueListenable: LearnerPrefs.gender,
          builder: (context, gender, _) => _SettingsGroup(items: [
            _SettingItem(
                icon: Icons.badge_outlined,
                title: tr('이름'),
                subtitle: name.isNotEmpty ? trf('{0} — 회화 속 「나」로 나와요', [name]) : tr('없음 — 회화에서 「나」로 보여요'),
                onTap: () => _editName(context)),
            _SettingItem(
                icon: gender == 'female' ? Icons.face_3 : Icons.face,
                title: tr('성별'),
                subtitle: gender == 'female' ? tr('여성 — 학습자 대사를 여성 목소리로 · 탭하면 남성') : tr('남성 — 학습자 대사를 남성 목소리로 · 탭하면 여성'),
                onTap: () => LearnerPrefs.setGender(gender == 'female' ? 'male' : 'female')),
          ]),
        ),
      );

  Future<void> _editName(BuildContext context) async {
    final c = TextEditingController(text: LearnerPrefs.name.value);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('이름')),
        content: TextField(controller: c, autofocus: true, decoration: InputDecoration(hintText: tr('회화에서 불릴 이름'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('취소'))),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr('저장'))),
        ],
      ),
    );
    if (v != null) await LearnerPrefs.setName(v);
  }
}
