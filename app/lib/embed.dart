import 'services/chunk_index_service.dart';
import 'services/word_book.dart';
import 'services/dialogue_service.dart';
import 'services/pitch_coach.dart';
import 'services/achievements.dart';
import 'package:flutter/foundation.dart';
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
import 'screens/start_screen.dart';
import 'screens/sync_screen.dart';
import 'screens/topic_vocab_screen.dart' show VocabCatalog;
import 'screens/ui_lang_select_screen.dart';
import 'services/achievement_service.dart';
import 'services/content_sync.dart';
import 'services/ko_reading.dart';
import 'services/learner_prefs.dart';
import 'services/script_sync.dart';
import 'widgets/no_audio_notice.dart';

export 'core/embed_env.dart' show embedded;

/// 통합 앱(Talkverse) 연결점 — 2026-11-09 talkverse-app EMBED_GUIDE.
/// 단독 앱 `main()` 도 이 두 함수를 쓴다: `await embedInit()` → `runApp(embedApp())`.
/// 통합 앱: `await embedInit(embedded: true)` → 이 언어 화면을 열 때 `embedApp(onSwitchLanguage: …)`.

late final AppDatabase appDb;
bool _inited = false;

/// 「다른 언어 배우기」 — 통합 앱이 넘긴 콜백(없으면 메뉴를 안 보인다).
VoidCallback? switchLanguage;

/// 켤 때 시간이 걸리는 일(자료 넣기·서버 원고·그림 목록)의 결과 — null = 하는 중(시작 화면), 끝나면 그림 내려받기 화면을 띄울지.
ValueNotifier<bool?> _startup = ValueNotifier(false);

/// 그림 목록은 이만큼만 기다린다 — 넘으면 그림은 네트워크로 보이고, 내려받기는 다음에 켤 때 묻는다.
const artWait = Duration(seconds: 5);

/// 시험용 — DB 를 바꿔 끼운다.
@visibleForTesting
AppDatabase Function() openDb = AppDatabase.new;

/// 시험용 — 초기화를 처음부터 다시.
@visibleForTesting
void resetEmbedForTest() => _inited = false;

Future<void> _safe(String what, Future<void> Function() f) async {
  try {
    await f();
  } catch (e) {
    debugPrint('embedInit: $what 실패 $e'); // 하나가 실패해도 앱은 열린다
  }
}

/// 초기화 전부(화면 방향·runApp 제외). 여러 번 불러도 한 번만 한다.
/// 기기 안 설정만 기다리고 돌아온다 — 오래 걸리는 일은 [_startupWork] 가 시작 화면 뒤에서 한다(통합 앱도 같다, 2026-12-25).
Future<void> embedInit({bool embedded = false}) async {
  if (_inited) return;
  _inited = true;
  setEmbedded(embedded);
  WidgetsFlutterBinding.ensureInitialized();
  await _safe('옛 파일 옮기기', migrateLegacyFiles); // 단독 앱만: 옛 DB 파일·그림 폴더 → my_ 접두 위치(한 번)
  appDb = openDb();
  Usage.init().ignore(); // 화면 열람 기록(환불 규정의 열람률) — 실패해도 앱에는 영향 없음
  await _safe('독음 설정', KoReadingPrefs.load);
  AppLangPrefs.onContentChange.add(() {
    SenseCourse.clear();
    L0Data.clear();
    PitchCoach.instance.clearData();
    WordBook.clear();
    ChunkIndexService.instance.markStale();
    VocabCatalog.instance.clear();
    DialogueService.instance.reloadGloss();
  });
  // 서버 원고가 언제 다 받아지든(기다린 뒤라도) 번역 묶음·회화·언어감각을 새 판으로 다시 읽는다
  ScriptSync.instance.applied.addListener(() => AppLangPrefs.reload().ignore());
  await _safe('화면 언어', AppLangPrefs.load);
  await _safe('학습자', LearnerPrefs.load);
  LearnerPrefs.name.addListener(ChunkIndexService.instance.markStale);
  LearnerPrefs.gender.addListener(() => DialogueService.instance.reloadGloss()); // 알렉스판 ↔ 스텔라판 다시 고름
  LearnerPrefs.gender.addListener(() => ContentSync.instance.setVoice(LearnerPrefs.isFemale)); // 받을 음성도 그 성별 판으로
  await _safe('성과', AchievementService.instance.load);
  Achieve.touch(); // 공부한 날(연속 일수)
  AppVersion.load().ignore(); // 프로필의 앱 버전 글자
  Account.load(); // 저장된 로그인 표시 + 뒤에서 토큰 갱신(기다리지 않음)
  // 가격·상품 ID = Talkverse 공통(talkverse/PRICING.md). 통합 앱이면 구매 스트림은 공용 결제가 넘겨준다(Purchase.onPurchaseUpdates).
  Purchase.configure(Entitlement.lang, Entitlement.plans);
  final startup = _startup = ValueNotifier<bool?>(null);
  _startupWork().then((v) => startup.value = v, onError: (Object _) => startup.value = false);
}

/// 시간이 걸리는 시작 일 셋을 함께 한다. 느린 망에서도 [ScriptSync.startupWait]·[artWait] 까지만 기다린다.
Future<bool> _startupWork() async {
  var syncFirst = false;
  await Future.wait([
    _safe('자료 넣기', () => SeedLoader(appDb).seedIfNeeded()),
    // 회화 원고는 켤 때마다 무조건 서버 판을 확인해 받는다 — 그림·음성 내려받기(선택·「나중에」)와 따로(일본어앱 빌드 114, 사용자 지시 2026-11-17).
    // 못 끝내면 앱을 먼저 열고 뒤에서 이어 받는다.
    _safe('서버 원고', () => ScriptSync.instance.refresh().timeout(ScriptSync.startupWait)),
    // 그림(장면 컷·단어 그림) 기기 내려받기: 버전이 다르면 로딩 화면에서 받고 시작
    _safe('그림 목록', () async {
      final v = WidgetsBinding.instance.platformDispatcher.views.first;
      final wide = v.physicalSize.shortestSide / v.devicePixelRatio >= 600;
      syncFirst = await ContentSync.instance.init(large: wide, female: LearnerPrefs.isFemale).timeout(artWait);
    }),
  ]);
  return syncFirst;
}

/// runApp 에 넘기는 위젯(통합 앱은 이 언어 화면으로). [onSwitchLanguage] 가 있으면 설정 맨 위에 「다른 언어 배우기」.
/// [onOrientation] = 단독 앱이 화면 방향을 다시 계산할 때(통합 앱은 넘기지 않는다).
Widget embedApp({VoidCallback? onSwitchLanguage, void Function(double shortest)? onOrientation}) {
  switchLanguage = onSwitchLanguage;
  return BurmeseUniverseApp(startup: _startup, onOrientation: onOrientation);
}

class BurmeseUniverseApp extends StatelessWidget {
  /// 켤 때 할 일의 결과(null = 하는 중 → 시작 화면). 없으면 바로 연다.
  final ValueListenable<bool?>? startup;
  final void Function(double shortest)? onOrientation;
  const BurmeseUniverseApp({super.key, this.startup, this.onOrientation});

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
            child: Builder(builder: (c) => avoidDisplayFeatures(c, NoAudioNotice(child: child ?? const SizedBox.shrink()))),
          );
        },
        // 처음 켤 때: 내려받기 → 화면 언어 고르기 → 홈(uk 12-08). 통합 앱 안에서는 언어를 고르지 않는다.
        home: Builder(builder: (_) {
          final main = embedded ? const MainScreen() : const FirstLangGate(next: MainScreen());
          Widget open(bool sync) => sync && !SyncScreen.passed && !ContentSync.instance.downloaded ? SyncScreen(next: main) : main;
          final st = startup;
          if (st == null) return open(false);
          return ValueListenableBuilder<bool?>(valueListenable: st, builder: (_, sync, _) => sync == null ? const StartScreen() : open(sync));
        }),
      ),
    );
  }
}
