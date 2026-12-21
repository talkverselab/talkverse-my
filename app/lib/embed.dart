import 'services/word_book.dart';
import 'services/dialogue_service.dart';
import 'services/pitch_coach.dart';
import 'services/achievements.dart';
import 'package:flutter/material.dart';
import 'core/platform.dart';
import 'screens/profile_screen.dart' show AppVersion;

import 'screens/sense_course_screen.dart' show SenseCourse;
import 'screens/l0_course_screen.dart' show L0Data;
import 'services/usage.dart';
import 'core/embed_env.dart';
import 'core/l10n.dart';
import 'core/theme.dart';
import 'data/account.dart';
import 'data/db/app_database.dart';
import 'data/db/seed_loader.dart';
import 'data/entitlement.dart';
import 'data/purchase.dart';
import 'screens/main_screen.dart';
import 'screens/sync_screen.dart';
import 'screens/topic_vocab_screen.dart' show VocabCatalog;
import 'screens/ui_lang_select_screen.dart';
import 'services/achievement_service.dart';
import 'services/content_sync.dart';
import 'services/ko_reading.dart';
import 'services/learner_prefs.dart';
import 'services/script_sync.dart';

export 'core/embed_env.dart' show embedded;

/// 통합 앱(Talkverse) 연결점 — 2026-11-09 talkverse-app EMBED_GUIDE.
/// 단독 앱 `main()` 도 이 두 함수를 쓴다: `await embedInit()` → `runApp(embedApp())`.
/// 통합 앱: `await embedInit(embedded: true)` → 이 언어 화면을 열 때 `embedApp(onSwitchLanguage: …)`.

late final AppDatabase appDb;
bool _inited = false;
bool _syncFirst = false;

/// 「다른 언어 배우기」 — 통합 앱이 넘긴 콜백(없으면 메뉴를 안 보인다).
VoidCallback? switchLanguage;

/// 초기화 전부(화면 방향·runApp 제외). 여러 번 불러도 한 번만 한다.
Future<void> embedInit({bool embedded = false}) async {
  if (_inited) return;
  _inited = true;
  setEmbedded(embedded);
  WidgetsFlutterBinding.ensureInitialized();
  await migrateLegacyFiles(); // 단독 앱만: 옛 DB 파일·그림 폴더 → my_ 접두 위치(한 번)
  appDb = AppDatabase();
  await SeedLoader(appDb).seedIfNeeded();
  Usage.init().ignore(); // 화면 열람 기록(환불 규정의 열람률) — 실패해도 앱에는 영향 없음
  await KoReadingPrefs.load();
  AppLangPrefs.onContentChange.add(() {
    SenseCourse.clear();
    L0Data.clear();
    PitchCoach.instance.clearData();
    WordBook.clear();
    VocabCatalog.instance.clear();
    DialogueService.instance.reloadGloss();
  });
  await AppLangPrefs.load();
  await LearnerPrefs.load();
  LearnerPrefs.gender.addListener(() => DialogueService.instance.reloadGloss()); // 알렉스판 ↔ 스텔라판 다시 고름
  await AchievementService.instance.load();
  Achieve.touch(); // 공부한 날(연속 일수)
  AppVersion.load().ignore(); // 프로필의 앱 버전 글자
  Account.load(); // 저장된 로그인 표시 + 뒤에서 토큰 갱신(기다리지 않음)
  // 가격·상품 ID = Talkverse 공통(talkverse/PRICING.md). 통합 앱이면 구매 스트림은 공용 결제가 넘겨준다(Purchase.onPurchaseUpdates).
  Purchase.configure(Entitlement.lang, Entitlement.plans);
  // 회화 원고는 켤 때마다 무조건 서버 판을 확인해 받는다 — 그림·음성 내려받기(선택·「나중에」)와 따로(일본어앱 빌드 114, 사용자 지시 2026-11-17).
  // 느린 망에서는 startupWait 까지만 기다리고 앱을 연다(받기는 뒤에서 이어지고, 끝나면 회화 목록을 다시 읽는다).
  try {
    final changed = await ScriptSync.instance.refresh().timeout(ScriptSync.startupWait);
    if (changed) {
      SenseCourse.clear(); // 언어감각 새 회차
      L0Data.clear();
      AppLangPrefs.reload(); // 화면 문구 번역 묶음
    }
  } catch (_) {}
  // 그림(장면 컷·단어 그림) 기기 내려받기: 버전이 다르면 로딩 화면에서 받고 시작
  final v = WidgetsBinding.instance.platformDispatcher.views.first;
  final wide = v.physicalSize.shortestSide / v.devicePixelRatio >= 600;
  try {
    // 느린 망에서 시작 화면에 오래 머물지 않게 10초까지만(외부 리뷰 12-13) — 넘으면 묶인 내용으로 먼저 연다
    _syncFirst = await ContentSync.instance.init(large: wide).timeout(const Duration(seconds: 10));
  } catch (_) {
    _syncFirst = false;
  }
}

/// runApp 에 넘기는 위젯(통합 앱은 이 언어 화면으로). [onSwitchLanguage] 가 있으면 설정 맨 위에 「다른 언어 배우기」.
/// [onOrientation] = 단독 앱이 화면 방향을 다시 계산할 때(통합 앱은 넘기지 않는다).
Widget embedApp({VoidCallback? onSwitchLanguage, void Function(double shortest)? onOrientation}) {
  switchLanguage = onSwitchLanguage;
  return BurmeseUniverseApp(syncFirst: _syncFirst, onOrientation: onOrientation);
}

class BurmeseUniverseApp extends StatelessWidget {
  final bool syncFirst;
  final void Function(double shortest)? onOrientation;
  const BurmeseUniverseApp({super.key, this.syncFirst = false, this.onOrientation});

  @override
  Widget build(BuildContext context) {
    // 표시 언어가 바뀌면 key 가 바뀌어 앱 전체가 새로 그려진다 (홈으로 돌아감).
    return ValueListenableBuilder<AppLang>(
      valueListenable: AppLangPrefs.lang,
      builder: (context, lang, _) => MaterialApp(
        key: ValueKey(lang),
        title: tr('미얀마어유니버스'),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        // 아이폰 Dynamic Type·갤럭시 글자 크기 설정이 커도 타일이 깨지지 않게 1.2배까지만
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          if (onOrientation != null) WidgetsBinding.instance.addPostFrameCallback((_) => onOrientation!(mq.size.shortestSide));
          return MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.2)),
            // 듀오 옆 상태 표시줄 등 좌우 시스템 여백·경첩을 앱 틀 한 곳에서 비킨다(외부 리뷰 12-13, ko 4525dd6)
            // 아랍어·페르시아어 화면은 오른쪽에서 왼쪽으로(12-13) — 대화상자·메뉴도 이 아래라 함께 바뀐다
            child: Directionality(
              textDirection: lang.rtl ? TextDirection.rtl : TextDirection.ltr,
              child: Builder(builder: (c) => avoidDisplayFeatures(c, child ?? const SizedBox.shrink())),
            ),
          );
        },
        // 처음 켤 때: 내려받기 → 화면 언어 고르기 → 홈(uk 12-08). 통합 앱 안에서는 언어를 고르지 않는다.
        home: Builder(builder: (_) {
          final main = embedded ? const MainScreen() : const FirstLangGate(next: MainScreen());
          return syncFirst && !ContentSync.instance.downloaded ? SyncScreen(next: main) : main;
        }),
      ),
    );
  }
}
