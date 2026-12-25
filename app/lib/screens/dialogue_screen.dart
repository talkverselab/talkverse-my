import '../services/word_book.dart';
import 'l0_course_screen.dart' show L0Word, L0WordIntro;
import '../widgets/locked_episode.dart';
import '../data/entitlement.dart';
import '../services/usage.dart';
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/pane.dart';
import '../core/theme.dart';
import '../services/dialogue_audio.dart';
import '../services/dialogue_service.dart';
import '../services/learner_prefs.dart';
import '../services/tts_service.dart';
import '../widgets/episode_play_pane.dart';
import '../widgets/glyph_sheet.dart';
import '../widgets/lemma_sentence.dart';
import '../widgets/reading_toggle.dart';
import '../widgets/spanish_decor.dart';
import 'dialogue_card_screen.dart';

/// 회화 홈(주제 목록) → 편 목록 → 편 화면 — 일본어앱 Grok UXUI 시안 02 「만화책 읽기형」을 옮김(2026-11-02).
/// 회화 = 편 파일 `assets/data/dialogues/R<1|2|3>/<주제>/<편>.json`(2026-11-07 새 구조, `dialogue_service.dart`) — 구간(R1 초급·R2 중급·R3 고급) → 주제 → 편.
/// 아이패드: 홈 맨 위 「오늘의 컷」, 편 화면 = 왼쪽 대화 스크립트 + 오른쪽 큰 장면 컷(말풍선) + 하단 재생 컨트롤.
/// 폰: 각 단계가 push, 재생은 전체 화면(컷 위·스크립트 아래).
class DialogueHomeScreen extends StatefulWidget {
  const DialogueHomeScreen({super.key});
  @override
  State<DialogueHomeScreen> createState() => _DialogueHomeScreenState();
}

class _DialogueHomeScreenState extends State<DialogueHomeScreen> {
  late bool _loading = !DialogueService.instance.isLoaded; // 이미 읽었으면 스피너 없이 바로

  @override
  void initState() {
    super.initState();
    if (_loading) {
      DialogueService.instance.ensureLoaded().then((_) {
        if (mounted) setState(() => _loading = false);
      });
    }
  }

  /// 켠 뒤에 온 서버 원고도 열려 있는 목록에 바로 보이게 [DialogueService.revision] 을 듣는다.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(valueListenable: DialogueService.instance.revision, builder: (context, rev, _) => _body(context, rev));

  Widget _body(BuildContext context, int rev) {
    final svc = DialogueService.instance;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text(tr('회화'), style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.beni))
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
              children: [
                _TodayCut(rev),
                const SizedBox(height: 10),
                if (svc.essentials.isNotEmpty) _EssentialRow(rev),
                for (final lv in svc.regions)
                  if (svc.count(lv) > 0) ...[
                    _LevelHeader(lv: lv, count: svc.count(lv)),
                    for (final isl in svc.islandsOf(lv))
                      _IslandRow(
                        lv: lv,
                        island: isl,
                        count: svc.topicList(lv, isl).length,
                        onTap: () => openPane(context, (_) => DialogueListScreen(region: lv, island: isl)),
                      ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
    );
  }
}

/// 「오늘의 컷」 — 마지막으로 열었던 편(없으면 현재 레벨 첫 편)의 장면 컷 + 읽기 시작(시안 02 홈). 말풍선 없음(사용자 결정 2026-11-03).
class _TodayCut extends StatelessWidget {
  final int rev; // 원고 판 — 바뀌면 다시 그린다
  const _TodayCut(this.rev);

  @override
  Widget build(BuildContext context) {
    final svc = DialogueService.instance;
    final last = svc.lastOpenedId != null ? svc.byId(svc.lastOpenedId!) : null;
    final d = last ?? (svc.all.isNotEmpty ? svc.all.first : null);
    if (d == null) return const SizedBox.shrink();
    final wide = isWide(context);
    final t = d.turns.first;
    final info = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(last == null ? tr('오늘의 컷') : tr('이어서 읽기'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.beni, letterSpacing: 1)),
      const SizedBox(height: 4),
      Text('${d.emoji} ${d.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.sumi)),
      const SizedBox(height: 2),
      Text('${DialogueService.levelName(d.region)} · ${DialogueService.islandName(d.island)} · ${trf('{0}줄', [d.turns.length])}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      const SizedBox(height: 6),
      Text(d.sceneShown, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.sumiLight, height: 1.4)),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: () async {
          if (await Entitlement.gate(context, Entitlement.dialogueOpen(d)) && context.mounted) openPane(context, (_) => DialogueScreen(dialogue: d));
        },
        style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, shape: const StadiumBorder(), visualDensity: VisualDensity.compact),
        icon: const Icon(Icons.menu_book_rounded, size: 18),
        label: Text(tr('읽기 시작'), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    ]);
    final cut = SizedBox(height: wide ? 230 : 196, child: SceneCut(dialogue: d, turn: t, bubble: true)); // 그림 + 아래 대사 띠(그림을 덮지 않음)
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(16), boxShadow: kCardShadow),
      child: wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(flex: 5, child: cut), const SizedBox(width: 14), Expanded(flex: 6, child: info)])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [cut, const SizedBox(height: 10), info]),
    );
  }
}

/// 맨 위 줄 「⭐ 토크버스 필수 회화」 — 서버 원고 `series` 가 있는 편(본보기 ko 68c3d3e). 편마다 「★ 필수 N」 뱃지.
class _EssentialRow extends StatelessWidget {
  final int rev; // 원고 판 — 바뀌면 다시 그린다
  const _EssentialRow(this.rev);
  @override
  Widget build(BuildContext context) {
    final eps = DialogueService.instance.essentials;
    return Padding(
      key: const ValueKey('essential-row'),
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
          child: Row(children: [
            Expanded(child: Text('⭐  ${tr('토크버스 필수 회화')}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.sumi))),
            Text(trf('{0}편', [eps.length]), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ]),
        ),
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: eps.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _EssentialCard(d: eps[i], no: i + 1),
          ),
        ),
      ]),
    );
  }
}

class _EssentialCard extends StatelessWidget {
  final Dialogue d;
  final int no;
  const _EssentialCard({required this.d, required this.no});
  @override
  Widget build(BuildContext context) {
    final open = Entitlement.dialogueOpen(d);
    return SizedBox(
      width: 170,
      child: Material(
        color: AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.line)),
        child: InkWell(
          key: ValueKey('essential-${d.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            if (await Entitlement.gate(context, open) && context.mounted) openPane(context, (_) => DialogueScreen(dialogue: d));
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFFC44536), borderRadius: BorderRadius.circular(10)),
                  child: Text('★ ${tr('필수')} $no', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                ),
                const Spacer(),
                if (!open) const Icon(Icons.lock_outline, size: 16, color: AppColors.muted),
                Text(d.emoji, style: const TextStyle(fontSize: 20)),
              ]),
              const SizedBox(height: 8),
              Text(d.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, height: 1.25, fontWeight: FontWeight.w800, color: AppColors.sumi)),
              const Spacer(),
              Text('${DialogueService.levelName(d.region)} · ${trf('{0}줄', [d.turns.length])}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _LevelHeader extends StatelessWidget {
  final String lv;
  final int count;
  const _LevelHeader({required this.lv, required this.count});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
        child: Row(children: [
          GradText(DialogueService.levelName(lv), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(width: 8),
          Text(trf('{0}편', [count]), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        ]),
      );
}

class _IslandRow extends StatelessWidget {
  final String lv;
  final String island;
  final int count;
  final VoidCallback onTap;
  const _IslandRow({required this.lv, required this.island, required this.count, required this.onTap});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14), boxShadow: kCardShadow),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            onTap: onTap,
            leading: Text(DialogueService.islandEmoji[island] ?? '💬', style: const TextStyle(fontSize: 26)),
            title: Text(DialogueService.islandName(island), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
            subtitle: Text(trf('{0}편', [count]), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
          ),
        ),
      );
}

/// 주제의 편 목록.
class DialogueListScreen extends StatelessWidget {
  final String region;
  final String island;
  const DialogueListScreen({super.key, required this.region, required this.island});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(valueListenable: DialogueService.instance.revision, builder: (context, _, _) => _body(context));

  Widget _body(BuildContext context) {
    final list = DialogueService.instance.topicList(region, island);
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text('${DialogueService.islandEmoji[island] ?? ''} ${DialogueService.islandName(island)} · ${DialogueService.levelName(region)}',
            style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 15)),
      ),
      body: ListView.separated(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final d = list[i];
          return Container(
            decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14), boxShadow: kCardShadow),
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                onTap: () async {
                  if (await Entitlement.gate(context, Entitlement.dialogueOpen(d)) && context.mounted) openPane(context, (_) => DialogueScreen(dialogue: d));
                },
                leading: Text(d.emoji, style: const TextStyle(fontSize: 24)),
                title: Text(d.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                subtitle: Text(d.sceneShown, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.muted, height: 1.3)),
                trailing: Entitlement.dialogueOpen(d)
                    ? Text(trf('{0}줄', [d.turns.length]), style: const TextStyle(fontSize: 11, color: AppColors.muted))
                    : const Icon(Icons.lock_outline, size: 18, color: AppColors.muted), // 이용권 — 숨기지 않고 자물쇠(PAYWALL_SPEC §3)
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 편 화면 — 시안 02 만화책 읽기형. 아이패드: 왼쪽 대화 스크립트 + 오른쪽 큰 장면 컷(같은 패널, ▶ 로 순차 재생).
/// 폰: 버블 목록 + 맨 위 「▶ 모든 문장 듣기」(전체 화면 재생).
class DialogueScreen extends StatefulWidget {
  final Dialogue dialogue;
  const DialogueScreen({super.key, required this.dialogue});
  @override
  State<DialogueScreen> createState() => _DialogueScreenState();
}

class _DialogueScreenState extends State<DialogueScreen> {
  Dialogue get d => widget.dialogue;
  List<L0Word>? _newWords; // 회화 앞 「새 단어」 — 처음 여는 편만(다시 보기는 위 단추)

  Future<void> _wordIntro({bool force = false}) async {
    if (!WordBook.introEnabled || !Entitlement.dialogueOpen(d)) return;
    if (!force && await WordBook.seen(d.id)) return;
    final w = await WordBook.newWordsOf(d);
    if (mounted && w.isNotEmpty) setState(() => _newWords = w);
  }

  void _introDone() {
    WordBook.markSeen(d.id);
    setState(() => _newWords = null);
  }

  @override
  void initState() {
    super.initState();
    _wordIntro();
    DialogueService.instance.setLastOpened(d.id);
    if (Entitlement.dialogueOpen(d)) Usage.dialogue(d.id); // 잠겨서 안내만 본 편은 세지 않는다
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  void _openPlay({int at = 0}) => openFull(context, (_) => _PlayFull(dialogue: d, at: at));

  @override
  Widget build(BuildContext context) {
    if (!Entitlement.dialogueOpen(d)) return LockedEpisode(title: '${d.emoji} ${d.title}', onUnlocked: () { if (mounted) setState(() {}); });
    if (_newWords != null) {
      return Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(trf('새 단어 · {0}', [d.title]), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi))),
        body: L0WordIntro(key: const ValueKey('ep-word-intro'), words: _newWords!, onDone: _introDone, lastLabel: tr('회화 보기')),
      );
    }
    final wide = isWide(context);
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${d.emoji} ${d.title}', style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 2),
          Text('${DialogueService.levelName(d.region)} · ${DialogueService.islandName(d.island)} · ${trf('{0}줄', [d.turns.length])}',
              style: const TextStyle(color: AppColors.muted, fontSize: 10, letterSpacing: 1)),
        ]),
        actions: [
          const ReadingToggleAction(),
          IconButton(
            key: const ValueKey('ep-new-words'),
            tooltip: tr('새 단어'),
            icon: const Icon(Icons.abc, color: AppColors.ai),
            onPressed: () => _wordIntro(force: true),
          ),
          IconButton(
            tooltip: tr('그림 카드(글자 없이)'),
            icon: const Icon(Icons.style_outlined, color: AppColors.ai),
            onPressed: () => openFull(context, (_) => DialogueCardScreen(dialogue: d)),
          ),
        ],
      ),
      body: wide
          ? EpisodePlayPane(key: ValueKey(d.id), dialogue: d, autoPlay: false)
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _openPlay(),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: const StadiumBorder()),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(tr('모든 문장 듣기'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Text(d.sceneShown, style: const TextStyle(fontSize: 12, color: AppColors.sumiLight, height: 1.4)),
              ),
              const BrushDivider(height: 2),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
                  itemCount: d.turns.length,
                  itemBuilder: (context, i) => _Bubble(d: d, t: d.turns[i], onPlayFrom: () => _openPlay(at: i)),
                ),
              ),
            ]),
    );
  }
}

class _PlayFull extends StatelessWidget {
  final Dialogue dialogue;
  final int at;
  const _PlayFull({required this.dialogue, required this.at});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(
          title: Text('${dialogue.emoji} ${dialogue.title}', style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 15)),
          actions: const [ReadingToggleAction()],
        ),
        body: EpisodePlayPane(dialogue: dialogue, initialIndex: at),
      );
}

class _Bubble extends StatelessWidget {
  final Dialogue d;
  final DialogueTurn t;
  final VoidCallback onPlayFrom;
  const _Bubble({required this.d, required this.t, required this.onPlayFrom});

  @override
  Widget build(BuildContext context) {
    final me = t.speaker == 'A';
    final name = d.speakerName(t.speaker);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: me ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!me) _avatar(name),
          Flexible(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                color: me ? AppColors.beni.withValues(alpha: 0.08) : AppColors.washi,
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(me ? 16 : 4),
                  bottomRight: Radius.circular(me ? 4 : 16),
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(name, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => speakTurn(d, t),
                    child: const Icon(Icons.volume_up, size: 16, color: AppColors.beni),
                  ),
                  const SizedBox(width: 4),
                  InkWell(onTap: onPlayFrom, child: const Icon(Icons.play_circle_outline, size: 16, color: AppColors.ai)),
                ]),
                const SizedBox(height: 4),
                LemmaSentence(
                  text: LearnerPrefs.fill(t.tl),
                  lemmas: t.lemmas,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.4),
                  onLongPress: () => GlyphSheet.show(context, d, t),
                ),
                if (t.gloss.isNotEmpty) Text(t.gloss, style: const TextStyle(fontSize: 11.5, color: AppColors.ai, fontWeight: FontWeight.w600)),
                if (t.rd.isNotEmpty) ReadingAidText(LearnerPrefs.fill(t.rd, ko: true), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 3),
                Text(LearnerPrefs.fill(t.ko, ko: true), style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.35)),
                if (t.note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('💡 ${t.note}', style: const TextStyle(fontSize: 11, color: AppColors.beniDeep, height: 1.35)),
                ],
              ]),
            ),
          ),
          if (me) _avatar(name),
        ],
      ),
    );
  }

  Widget _avatar(String name) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.washiDeep,
          child: Text(name.isEmpty ? '?' : name.characters.first, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.sumi)),
        ),
      );
}
