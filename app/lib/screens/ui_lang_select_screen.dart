import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';

/// 화면 언어(설명 언어) 고르기 — 처음 로그인했을 때 한 번, 그 뒤로는 프로필에서(사용자 2026-12-03).
/// 줄마다 「그 언어로 쓴 이름 · 한국어 이름」. 고르면 앱 전체가 그 언어로 다시 그려진다.
class UiLangSelectScreen extends StatelessWidget {
  /// 처음 고르는 화면이면 true — 뒤로 가기 대신 「나중에」.
  final bool first;
  const UiLangSelectScreen({super.key, this.first = false});

  @override
  Widget build(BuildContext context) {
    final cur = AppLangPrefs.lang.value;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(
        automaticallyImplyLeading: !first,
        title: const Text('언어 / Language'),
        actions: [if (first) TextButton(key: const ValueKey('ui-lang-later'), onPressed: () => Navigator.of(context).pop(), child: Text(tr('나중에')))],
      ),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)), children: [
        for (final l in AppLang.values)
          Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              key: ValueKey('ui-lang-${l.code}'),
              title: Text(l.label, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.sumi)),
              subtitle: l.code == 'ko' ? null : Text(l.ko, style: const TextStyle(fontSize: 12)),
              trailing: l.code == cur.code ? const Icon(Icons.check, color: AppColors.matcha) : null,
              onTap: () async {
                final nav = Navigator.of(context);
                await AppLangPrefs.set(l);
                if (nav.canPop()) nav.pop(); // 언어가 바뀌면 앱 루트가 새로 그려져 이미 닫혔을 수 있다
              },
            ),
          ),
      ]),
    );
  }
}
