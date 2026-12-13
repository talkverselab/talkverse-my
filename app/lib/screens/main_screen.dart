import '../data/account.dart';
import 'ui_lang_select_screen.dart';
import '../widgets/achievement_panel.dart';
import '../data/entitlement.dart';
import 'package:flutter/material.dart';
import '../services/achievements.dart';

import '../core/pane.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../main.dart';
import '../widgets/spanish_decor.dart';
import 'about_screen.dart';
import 'chunk_search_screen.dart';
import 'curriculum_screen.dart';
import 'custom_script_screen.dart';
import '../services/dialogue_service.dart';
import 'dialogue_screen.dart';
import 'episode_screen.dart';
import 'gairaigo_screen.dart';
import 'grammar_lesson_screen.dart';
import 'l0_course_screen.dart';
import 'letter_chart_screen.dart';
import 'tone_drill_screen.dart';
import 'profile_screen.dart';
import 'sense_course_screen.dart';
import 'sentence_flashcard_screen.dart';
import 'speaking_practice_screen.dart';
import 'progress_screen.dart';
import 'topic_vocab_screen.dart';
import 'word_flashcard_screen.dart';
import 'word_freq_screen.dart';
import '../core/l10n.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;

  // 처음 로그인하면 화면 언어를 한 번 묻는다(사용자 12-03). 이미 고른 사람·로그인 전에는 묻지 않는다.
  @override
  void initState() {
    super.initState();
    Account.user.addListener(_askLang);
    WidgetsBinding.instance.addPostFrameCallback((_) => _askLang());
  }

  @override
  void dispose() {
    Account.user.removeListener(_askLang);
    super.dispose();
  }

  static bool _asking = false;
  Future<void> _askLang() async {
    if (!mounted || _asking || AppLangPrefs.chosen || !Account.signedIn) return;
    _asking = true;
    await Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const UiLangSelectScreen(first: true)));
    if (!AppLangPrefs.chosen) await AppLangPrefs.set(AppLangPrefs.lang.value); // 「나중에」 — 다시 묻지 않는다(프로필에서 바꿈)
    _asking = false;
  }

  static const List<Widget> _screens = [
    HomeScreen(),
    LearnScreen(),
    ProgressScreen(),
    ProfileScreen(),
  ];

  static List<NavigationDestination> get _tabs => [
    NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: tr('홈')),
    NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: tr('학습')),
    NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: tr('달성률')),
    NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: tr('프로필')),
  ];

  final _pane = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final stack = IndexedStack(index: _index, children: _screens);
    // 폰(한 화면): 하단 탭 + 내용 전체 화면
    if (!isWide(context)) {
      return Scaffold(
        body: stack,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: _tabs,
        ),
      );
    }
    // 넓은 화면(아이패드·태블릿·폴드 펼침): 레일 + 왼쪽 칸(탭 화면) | 오른쪽 칸(연 화면) — 일본어앱 main_screen 과 같은 구조(2026-11-03).
    // 회화 재생·카드 같은 학습은 openFull 로 전체 화면.
    final w = MediaQuery.sizeOf(context).width;
    final left = (w * 0.34).clamp(300.0, 440.0);
    final tabs = _tabs;
    return Pane(
      navKey: _pane,
      child: NavigatorPopHandler(
        onPopWithResult: (_) => _pane.currentState?.maybePop(),
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  labelType: w >= 900 ? NavigationRailLabelType.all : NavigationRailLabelType.selected,
                  backgroundColor: AppColors.washiDeep,
                  indicatorColor: AppColors.beni.withValues(alpha: 0.14),
                  selectedIconTheme: const IconThemeData(color: AppColors.beniDeep),
                  unselectedIconTheme: const IconThemeData(color: AppColors.muted),
                  selectedLabelTextStyle: const TextStyle(color: AppColors.beniDeep, fontSize: 11, fontWeight: FontWeight.w600),
                  unselectedLabelTextStyle: const TextStyle(color: AppColors.muted, fontSize: 11, fontWeight: FontWeight.w600),
                  destinations: [
                    for (final t in tabs)
                      NavigationRailDestination(icon: t.icon, selectedIcon: t.selectedIcon, label: Text(t.label)),
                  ],
                  // 맨 아래 「앱 소개」 — 절벽구간 설명
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: InkWell(
                          onTap: () => _pane.currentState?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AboutScreen()), (r) => false),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.info_outline, color: AppColors.muted, size: 22),
                                const SizedBox(height: 4),
                                Text(tr('앱 소개'), style: const TextStyle(color: AppColors.muted, fontSize: 11, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1, color: AppColors.line),
                SizedBox(width: left, child: stack),
                const VerticalDivider(width: 1, thickness: 1, color: AppColors.line),
                Expanded(
                  child: ClipRect(
                    child: Navigator(
                      key: _pane,
                      onGenerateInitialRoutes: (_, _) => [MaterialPageRoute(builder: (_) => const _PanePlaceholder())],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 오른쪽 칸이 비어 있을 때.
class _PanePlaceholder extends StatelessWidget {
  const _PanePlaceholder();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TileBadge(text: 'က', size: 56, color: AppColors.beni),
                const SizedBox(height: 14),
                Text(
                  tr('왼쪽에서 고르면 여기에 열립니다 · 회화 재생·카드는 전체 화면'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      );
}

/// 학습 탭 — 기초 → 문법 → 회화 → 단어 순서의 메뉴(2026-11-07, 일본어앱 메뉴 정리). 「회화」 = 만화책 읽기 리더.
class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sections = <(String, List<(String, String, IconData, Color, WidgetBuilder)>)>[
      (tr('기초'), [
        (tr('글자와 발음'), tr('자음 33 · 모음 부호 · 받침 · 성조 · 반모음'), Icons.record_voice_over_outlined, AppColors.er, (_) => const LetterChartScreen()),
        (tr('성조연습'), tr('성조 조합 16 · 낱말 2 → 3 → 4개 → 문장 · 따라 말하기'), Icons.graphic_eq, AppColors.mar, (_) => const ToneDrillHubScreen()),
      ]),
      (tr('문법'), [
        (tr('문법'), tr('회화 속 표현 포인트'), Icons.account_tree_outlined, AppColors.rojoDeep, (_) => const GrammarHubScreen()),
      ]),
      (tr('회화'), [
        (tr('자주 쓰는 문장'), tr('가장 많이 쓰는 문장 · 12문장씩 묶음'), Icons.chat_bubble_outline, AppColors.lusa, (_) => const L0CourseScreen()),
        (tr('토크버스 커리큘럼'), tr('레벨에서 회화를 골라 연습 · 복습 · 코스 시험'), Icons.school_outlined, AppColors.beni, (_) => const CurriculumScreen()),
        (tr('회화'), tr('만화책 읽기 · 장면 컷 + 대화 스크립트 · 그림 카드'), Icons.auto_stories_outlined, AppColors.beni, (_) => const DialogueHomeScreen()),
        // AI 회화 작성(일본어앱 맞춤 회화와 같은 화면, CURRICULUM_SPEC §11) — 사용자 결정 11-29 로 보임(kCustomScriptLive=true).
        if (kCustomScriptLive)
          (tr('맞춤 회화 만들기'), tr('주제·상황·레벨 → 나만의 1편 · 첫 편 무료'), Icons.auto_awesome, AppColors.kinDeep, (_) => const CustomScriptScreen()),
        (tr('문장 말하기'), tr('한글 보고 미얀마어로'), Icons.mic_none, AppColors.rojo, (_) => const SpeakingPracticeScreen()),
        (tr('문장 카드'), tr('카드로 외우기'), Icons.style_outlined, AppColors.tinta, (_) => const SentenceFlashcardScreen()),
      ]),
      (tr('단어'), [
        (tr('절벽 단어'), tr('가장 자주 나오는 낱말'), Icons.format_list_numbered, AppColors.lusa, (_) => const WordFreqScreen()),
        (tr('주제별 단어'), tr('여행에서 쓰는 낱말'), Icons.grid_view, AppColors.oliva, (_) => const TopicVocabScreen()),
        (tr('단어 카드'), tr('카드로 외우기'), Icons.flip_outlined, AppColors.gualdaDeep, (_) => const WordFlashcardScreen()),
      ]),
    ];
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(tr('학습'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottomInset(context)),
        children: [
          // 달성률 요약 — 누르면 달성률 화면(사용자 12-03)
          Padding(padding: const EdgeInsets.only(top: 8), child: AchievementPanel(compact: true, onTap: () => openPane(context, (_) => const ProgressScreen()))),
          for (final (head, items) in sections) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
              child: Text(head, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 1)),
            ),
            for (final (title, sub, icon, color, builder) in items)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14), boxShadow: kCardShadow),
                child: Material(
                  color: Colors.transparent,
                  child: ListTile(
                    onTap: () => openPane(context, builder),
                    leading: Icon(icon, color: color),
                    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.sumi)),
                    subtitle: Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cal,
      body: Stack(
        children: [
          const Positioned(top: 0, left: 0, right: 0, height: 260, child: MeshBackdrop()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Text(
                                'မင်္ဂလာပါ!',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.tinta,
                                  letterSpacing: -1,
                                ),
                              ),
                              SizedBox(width: 6),
                              Text('👋', style: TextStyle(fontSize: 22)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tr('오늘도 시작해요'),
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.tintaLight,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 실제 연속 공부 일수 — 0 이면 칩을 숨긴다(외부 리뷰 12-13, 늘 1 이던 것)
                    ValueListenableBuilder<int>(
                      valueListenable: Achieve.tick,
                      builder: (_, _, _) => FutureBuilder<int>(
                        future: Achieve.streak(),
                        builder: (_, s) => (s.data ?? 0) > 0 ? StreakChip(days: s.data!) : const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.cal,
                        border: Border.all(color: AppColors.gualda),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person, color: AppColors.rojo, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  tr('오늘의 학습'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.rojo,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 8),
                const _TodayMission(),
                const SizedBox(height: 12),
                const CurriculumHomeCard(),
                const SizedBox(height: 22),
                Row(
                  children: [
                    SolMark(size: 22),
                    SizedBox(width: 8),
                    Text(
                      tr('메인 메뉴'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tinta,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _MenuGrid(),
                const SizedBox(height: 28),
                const BandDivider(),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    tr('미얀마어유니버스 · 2026'),
                    style: TextStyle(
                      color: AppColors.tintaLight,
                      fontSize: 11,
                      letterSpacing: 4,
                    ),
                  ),
                ),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 홈 '오늘의 학습' — 첫 미완료 에피소드와 실제 진행도 연결.
class _TodayMission extends StatefulWidget {
  const _TodayMission();

  @override
  State<_TodayMission> createState() => _TodayMissionState();
}

class _TodayMissionState extends State<_TodayMission> {
  EpisodeMeta? _meta;
  int _learned = 0;
  int _total = 40;

  @override
  void initState() {
    super.initState();
    _load();
    // 화면 언어를 바꾸면 회화 원고가 뒤늦게 새 언어로 다시 읽힌다 — 그때 카드 제목도 다시 읽는다(영어 화면에 한국어 제목이 남던 것)
    DialogueService.instance.revision.addListener(_load);
  }

  @override
  void dispose() {
    DialogueService.instance.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    await EpisodeCatalog.instance.ensureLoaded();
    final all = EpisodeCatalog.instance.all;
    if (all.isEmpty) return;
    final turns = await appDb.select(appDb.turns).get();
    final progress = await appDb.select(appDb.userProgress).get();
    final learnedIds = progress.where((p) => p.learned).map((p) => p.turnId).toSet();
    for (final meta in all) {
      final epTurns = turns
          .where((t) => t.level == meta.level && t.episodeId == meta.id)
          .toList();
      final total = epTurns.length;
      final learned = epTurns.where((t) => learnedIds.contains(t.id)).length;
      if (total == 0 || learned < total || meta == all.last) {
        if (mounted) {
          setState(() {
            _meta = meta;
            _learned = learned;
            _total = total == 0 ? 40 : total;
          });
        }
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    if (meta == null) return const SizedBox(height: 120);
    final ratio = _total == 0 ? 0.0 : _learned / _total;
    return InkWell(
      onTap: () async {
        final d = DialogueService.instance.byId(meta.id);
        if (d != null && !await Entitlement.gate(context, Entitlement.dialogueOpen(d))) return;
        if (!context.mounted) return;
        await openPane(context, (_) => EpisodeScreen(meta: meta));
        _load();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.rojoDeep, AppColors.rojo],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0x1A32325D), blurRadius: 5, offset: Offset(0, 2), spreadRadius: -1),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DialogueService.levelName(meta.level),
              style: const TextStyle(
                color: AppColors.gualdaBright,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              meta.title,
              style: const TextStyle(
                color: AppColors.cal,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${DialogueService.islandName(meta.island)} ${meta.emoji}',
              style: TextStyle(color: AppColors.cal.withValues(alpha: 0.85), fontSize: 12),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: AppColors.rojoDeep,
                color: AppColors.gualdaBright,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              trf('{0} / {1}줄', [_learned, _total]),
              style: const TextStyle(color: AppColors.cal, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = <_MenuItem>[
      _MenuItem(label: tr('언어감각 익히기'), sub: tr('S1~S10 · 대화 외우기'), badge: 'LS', color: AppColors.ai,
        builder: (_) => const SenseCourseScreen()),
      _MenuItem(label: tr('자주 쓰는 문장'), sub: tr('하루 20문장'), badge: 'L0', color: AppColors.lusa,
        builder: (_) => const L0CourseScreen()),
      _MenuItem(label: tr('회화'), sub: tr('만화책 읽기'), badge: 'Ch', color: AppColors.beni,
        builder: (_) => const DialogueHomeScreen()),
      _MenuItem(label: tr('문장 말하기'), sub: tr('한글 보고 미얀마어로'), badge: '🎙', color: AppColors.rojo,
        builder: (_) => const SpeakingPracticeScreen()),
      _MenuItem(label: tr('문법'), sub: tr('회화 속 표현 포인트'), badge: 'G', color: AppColors.rojoDeep,
        builder: (_) => const GrammarHubScreen()),
      _MenuItem(label: tr('문장 카드'), sub: tr('카드로 외우기'), badge: 'S', color: AppColors.tinta,
        builder: (_) => const SentenceFlashcardScreen()),
      _MenuItem(label: tr('청크 검색'), sub: tr('문장 찾기'), badge: '🔍', color: AppColors.gualdaDeep,
        builder: (_) => const ChunkSearchScreen()),
      _MenuItem(label: tr('단어'), sub: tr('여행에서 쓰는 낱말'), badge: 'W', color: AppColors.oliva,
        builder: (_) => const TopicVocabScreen()),
      _MenuItem(label: tr('표현'), sub: tr('여행에서 쓰는 말'), badge: 'E', color: AppColors.rojoLight,
        builder: (_) => TopicVocabScreen(
            title: tr('주제별 표현'),
            asset: 'assets/data/vocab/travel_expressions.json')),
      _MenuItem(label: tr('절벽 단어'), sub: tr('가장 자주 나오는 낱말'), badge: 'F', color: AppColors.lusa,
        builder: (_) => const WordFreqScreen()),
      _MenuItem(label: tr('외국어 단어'), sub: tr('영어에서 온 말 · 퀴즈'), badge: 'En', color: AppColors.mar,
        builder: (_) => const GairaigoScreen()),
      _MenuItem(label: tr('글자와 발음'), sub: tr('자음·모음·성조'), badge: 'ါး', color: AppColors.er,
        builder: (_) => const LetterChartScreen()),
      _MenuItem(label: tr('단어 카드'), sub: tr('카드로 외우기'), badge: 'R', color: AppColors.gualdaDeep,
        builder: (_) => const WordFlashcardScreen()),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: 136, // 고정 높이 — 아이패드 왼쪽 좁은 칸(300~440)에서 비율로 잡으면 아래가 넘친다
      ),
      itemCount: items.length,
      itemBuilder: (context, i) => _MenuTile(item: items[i]),
    );
  }
}

class _MenuItem {
  final String label;
  final String sub;
  final String badge;
  final Color color;
  final WidgetBuilder builder;
  _MenuItem({
    required this.label,
    required this.sub,
    required this.badge,
    required this.color,
    required this.builder,
  });
}

class _MenuTile extends StatelessWidget {
  final _MenuItem item;
  const _MenuTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openPane(context, item.builder),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cal,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.gualda),
          boxShadow: const [
            BoxShadow(color: Color(0x1A32325D), blurRadius: 5, offset: Offset(0, 2), spreadRadius: -1),
            BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1), spreadRadius: -1),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TileBadge(text: item.badge, size: 44, color: item.color),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.tinta,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.sub,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: AppColors.tintaLight),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
