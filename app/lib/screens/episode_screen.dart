import '../services/turn_text.dart';
import '../data/entitlement.dart';
import '../widgets/locked_episode.dart';
import 'dart:convert';

import '../services/usage.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/db/app_database.dart';
import '../main.dart';
import '../services/dialogue_service.dart';
import '../services/tts_service.dart';
import '../services/ko_reading.dart';
import '../widgets/spanish_decor.dart';
import 'sentence_flashcard_screen.dart';
import '../core/platform.dart';
import '../core/l10n.dart';

/// 에피소드/다이얼로그 메타 (Learn 탭·회화 허브·홈 공용).
class EpisodeMeta {
  final String level; // 절벽 구간 'R1' | 'R2' | 'R3'
  final String id;
  final String title;
  final String emoji;
  final String island; // 주제(survival·friends·…)
  const EpisodeMeta(this.level, this.id, this.title, this.emoji, {this.island = ''});
}

/// 화자 메타 (이름·성별) — TTS 보이스 선택용.
class SpeakerMeta {
  final String name;
  final String gender; // 'male' | 'female'
  const SpeakerMeta(this.name, this.gender);
}

/// 편 목록·화자 — 2026-11-07 부터 `DialogueService`(편 파일 `dialogues/R*/<주제>/<편>.json`)의 얇은 껍데기.
/// 옛 템플릿 화면(「문장 말하기」·「문장 카드」·청크 검색·홈 「오늘의 학습」)이 Drift `turns` 와 함께 쓴다.
class EpisodeCatalog {
  EpisodeCatalog._();
  static final EpisodeCatalog instance = EpisodeCatalog._();

  static List<String> get levels => DialogueService.instance.regions;

  static Map<String, String> get levelLabels => {for (final r in levels) r: '${DialogueService.stageLabel(r)} ${DialogueService.levelName(r)}'};

  static EpisodeMeta _meta(Dialogue d) => EpisodeMeta(d.region, d.id, d.title, d.emoji, island: d.island);

  List<EpisodeMeta> forLevel(String level) => DialogueService.instance.list(region: level).map(_meta).toList(growable: false);
  List<EpisodeMeta> get all => DialogueService.instance.all.map(_meta).toList(growable: false);

  /// 화자 이름·목소리 성별. [episodeId] 를 주면 그 편의 `speakers`(B 가 편마다 다른 사람 — စုစု·မေ·ကိုကို·ဇော်·역할명)로,
  /// 없으면 A = 학습자(남 고정, `Dialogue.voiceGender`), 그 밖 = 여.
  SpeakerMeta speaker(String level, String key, {String? episodeId}) {
    final d = episodeId == null ? null : DialogueService.instance.byId(episodeId);
    if (d != null) return SpeakerMeta(d.speakerName(key), d.voiceGender(key));
    if (key == 'A') return SpeakerMeta(tr('알렉스'), 'male');
    return SpeakerMeta(key, 'female');
  }

  Future<void> ensureLoaded() => DialogueService.instance.ensureLoaded();
}

/// 에피소드 학습 화면 — 채팅 버블 + TTS + 턴별 학습 체크.
class EpisodeScreen extends StatefulWidget {
  final EpisodeMeta meta;
  const EpisodeScreen({super.key, required this.meta});

  @override
  State<EpisodeScreen> createState() => _EpisodeScreenState();
}

class _EpisodeScreenState extends State<EpisodeScreen> {
  List<TurnRow> _turns = const [];
  Set<int> _learned = {};
  bool _showKo = true;
  String? _speakingEs;

  @override
  void initState() {
    super.initState();
    if (Entitlement.idOpen(widget.meta.id)) Usage.dialogue(widget.meta.id); // 잠겨서 안내만 본 편은 세지 않는다
    _load();
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _load() async {
    final turns = await (appDb.select(appDb.turns)
          ..where((t) => t.level.equals(widget.meta.level) & t.episodeId.equals(widget.meta.id))
          ..orderBy([(t) => OrderingTerm.asc(t.num)]))
        .get();
    final ids = turns.map((t) => t.id).toList();
    final progress = await (appDb.select(appDb.userProgress)
          ..where((p) => p.turnId.isIn(ids)))
        .get();
    if (!mounted) return;
    setState(() {
      _turns = turns;
      _learned = progress.where((p) => p.learned).map((p) => p.turnId).toSet();
    });
  }

  Future<void> _toggleLearned(TurnRow t) async {
    final now = !_learned.contains(t.id);
    await appDb.into(appDb.userProgress).insertOnConflictUpdate(
          UserProgressCompanion(
            turnId: Value(t.id),
            learned: Value(now),
            lastReviewed: Value(DateTime.now()),
          ),
        );
    setState(() {
      if (now) {
        _learned.add(t.id);
      } else {
        _learned.remove(t.id);
      }
    });
  }

  Future<void> _speak(TurnRow t) async {
    final sp = EpisodeCatalog.instance.speaker(t.level, t.speaker, episodeId: t.episodeId);
    setState(() => _speakingEs = t.es);
    await TtsService.instance.speakAs(t.es, gender: sp.gender);
    if (mounted) setState(() => _speakingEs = null);
  }

  @override
  Widget build(BuildContext context) {
    if (!Entitlement.idOpen(widget.meta.id)) return LockedEpisode(title: widget.meta.title, onUnlocked: () { if (mounted) setState(() {}); });
    final total = _turns.length;
    final done = _turns.where((t) => _learned.contains(t.id)).length;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(
        title: Text('${DialogueService.stageLabel(widget.meta.level)} · ${widget.meta.title}'),
        actions: [
          IconButton(
            tooltip: tr('문장 카드로 연습'),
            icon: const Icon(Icons.style),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SentenceFlashcardScreen(
                  level: widget.meta.level, episodeId: widget.meta.id, title: widget.meta.title)),
            ),
          ),
          IconButton(
            tooltip: tr('한국어 번역 토글'),
            icon: Icon(_showKo ? Icons.translate : Icons.translate_outlined),
            onPressed: () => setState(() => _showKo = !_showKo),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            backgroundColor: AppColors.calDeep,
            color: AppColors.rojo,
            minHeight: 4,
          ),
        ),
      ),
      body: _turns.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: EdgeInsets.fromLTRB(12, 12, 12, 80 + bottomInset(context)),
              itemCount: _turns.length,
              itemBuilder: (context, i) {
                final t = _turns[i];
                return _EpisodeBubble(
                  turn: t,
                  speaker: EpisodeCatalog.instance.speaker(t.level, t.speaker, episodeId: t.episodeId),
                  showKo: _showKo,
                  learned: _learned.contains(t.id),
                  speaking: _speakingEs == t.es,
                  onSpeak: () => _speak(t),
                  onToggleLearned: () => _toggleLearned(t),
                );
              },
            ),
    );
  }
}

class _EpisodeBubble extends StatelessWidget {
  final TurnRow turn;
  final SpeakerMeta speaker;
  final bool showKo;
  final bool learned;
  final bool speaking;
  final VoidCallback onSpeak;
  final VoidCallback onToggleLearned;

  const _EpisodeBubble({
    required this.turn,
    required this.speaker,
    required this.showKo,
    required this.learned,
    required this.speaking,
    required this.onSpeak,
    required this.onToggleLearned,
  });

  @override
  Widget build(BuildContext context) {
    final isA = turn.speaker == 'A';
    final color = isA ? AppColors.mar : AppColors.rojo;
    final tags = !_showTags || turn.tagsJson == null
        ? const <String>[]
        : (json.decode(turn.tagsJson!) as List).map((e) => '$e').toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: isA ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isA) ...[
            TileBadge(text: speaker.name.substring(0, 1), size: 32, color: color),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: GestureDetector(
              onTap: onSpeak,
              onLongPress: onToggleLearned,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                decoration: BoxDecoration(
                  color: learned ? AppColors.calDeep : Colors.white,
                  border: Border.all(
                    color: speaking ? AppColors.gualda : color.withValues(alpha: 0.4),
                    width: speaking ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(14),
                    topRight: const Radius.circular(14),
                    bottomLeft: Radius.circular(isA ? 2 : 14),
                    bottomRight: Radius.circular(isA ? 14 : 2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${turn.num}. ${speaker.name}',
                          style: TextStyle(
                            fontSize: 10,
                            color: color,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          speaking ? Icons.volume_up : Icons.volume_up_outlined,
                          size: 14,
                          color: speaking ? AppColors.gualdaDeep : AppColors.tintaLight,
                        ),
                        if (learned) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.check_circle, size: 14, color: AppColors.oliva),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      turn.es,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.tinta,
                        height: 1.35,
                      ),
                    ),
                    if ((turn.rd ?? '').isNotEmpty)
                      KoReadingText(turn.rd!,
                          style: const TextStyle(fontSize: 12, color: AppColors.rojoDeep)),
                    if (showKo && turn.ko != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        turn.koShown,
                        style: const TextStyle(fontSize: 13, color: AppColors.tintaLight),
                      ),
                    ],
                    if (turn.note != null && turn.note!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.gualda.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '✎ ${turn.noteShown}',
                          style: const TextStyle(fontSize: 11, color: AppColors.tinta),
                        ),
                      ),
                    ],
                    // 턴 태그(expr:·form:·twist·callback)는 작가용 내부 표시 — 학습자 화면에 내지 않는다(uk 판정 12-08).
                    if (_showTags && tags.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        runSpacing: 2,
                        children: [
                          for (final tag in tags)
                            Text(
                              '#$tag',
                              style: TextStyle(
                                fontSize: 10,
                                color: color.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (!isA) ...[
            const SizedBox(width: 8),
            TileBadge(text: speaker.name.substring(0, 1), size: 32, color: color),
          ],
        ],
      ),
    );
  }
}

/// 턴 태그 칩 — 작가 확인용으로만 켠다(학습자 화면에서는 꺼 둔다).
const bool _showTags = bool.fromEnvironment('SHOW_TURN_TAGS');
