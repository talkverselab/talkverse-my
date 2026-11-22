import 'dart:async';

import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/curriculum.dart';
import '../services/dialogue_audio.dart';
import '../services/dialogue_service.dart';

/// 토크버스 커리큘럼(전 언어 공통 기준 `~/talkverse/CURRICULUM_SPEC.md`, 2026-11-22) — 레벨 고르기 → 코스(편 고르기) → 편 연습 → 복습 → 코스 시험.
/// 로직·저장은 `services/curriculum.dart`. 기존 화면은 그대로 두고 새 메뉴만 더함(심사 빌드 보호).
class CurriculumScreen extends StatefulWidget {
  const CurriculumScreen({super.key});
  @override
  State<CurriculumScreen> createState() => _CurriculumScreenState();
}

class _CurriculumScreenState extends State<CurriculumScreen> {
  CurriculumState? _s;
  bool _pickLevel = false, _picking = false, _confirmNew = false;
  int _size = 5;
  final List<String> _chosen = [];
  String? _notice;

  DialogueService get _ds => DialogueService.instance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _ds.ensureLoaded();
    final s = await Curriculum.load();
    s.rollDay(Curriculum.today());
    if (!mounted) return;
    setState(() => _s = s);
  }

  Future<void> _save() async {
    await Curriculum.save(_s!);
    curriculumChanged.value++;
    if (mounted) setState(() {});
  }

  List<Dialogue> get _levelEps => _s?.level == null ? const [] : _ds.list(region: _s!.level);

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(tr('토크버스 커리큘럼'))),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
              children: [
                if (_notice != null) _box(Text(_notice!, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.matcha)), color: const Color(0xFFE8F6F3)),
                if (s.level == null || _pickLevel)
                  ..._levelView(s)
                else if (s.course == null || s.course!.passedAt != null || _picking)
                  ..._pickView(s)
                else
                  ..._courseView(s),
              ],
            ),
    );
  }

  Widget _box(Widget child, {Color color = AppColors.washi}) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14)),
        child: child,
      );

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 1)),
      );

  // ── 레벨 고르기 ──
  List<Widget> _levelView(CurriculumState s) {
    final rs = _ds.regions;
    return [
      _head(tr('회화 레벨 고르기')),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Text(tr('레벨의 회화에서 편을 골라 코스를 만들고, 연습·복습한 뒤 코스 시험 80% 이상이면 다음 코스로 넘어가요.'),
            style: const TextStyle(fontSize: 13, color: AppColors.tintaLight)),
      ),
      for (final r in rs)
        Builder(builder: (_) {
          final eps = _ds.list(region: r);
          final passed = eps.where((d) => s.passedDialogues.contains(d.id)).length;
          final rec = s.level == null && r == rs.first;
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: rec ? AppColors.beni : AppColors.line)),
            child: ListTile(
              onTap: () {
                s.level = r;
                _pickLevel = false;
                _save();
              },
              title: Text('$r · ${tr(DialogueService.levelKo[r] ?? r)}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(trf('회화 {0}편 · 통과 {1}편', [eps.length, passed])),
              trailing: rec
                  ? Text(tr('추천'), style: const TextStyle(color: AppColors.beni, fontWeight: FontWeight.w800))
                  : (s.level == r ? const Icon(Icons.check, color: AppColors.matcha) : const Icon(Icons.chevron_right)),
            ),
          );
        }),
    ];
  }

  // ── 코스 만들기(편 고르기) ──
  List<Widget> _pickView(CurriculumState s) {
    final eps = _levelEps;
    final passed = s.passedDialogues.toSet();
    final active = s.course != null && s.course!.passedAt == null;
    return [
      Row(children: [
        Expanded(child: _head(trf('{0} 코스 만들기 — 편 고르기', [s.level]))),
        TextButton(onPressed: () => setState(() => _pickLevel = true), child: Text(tr('레벨 바꾸기'))),
      ]),
      Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(tr('고를 개수'), style: const TextStyle(fontWeight: FontWeight.w700)),
        for (final n in Curriculum.sizes)
          ChoiceChip(
            label: Text(trf('{0}편', [n])),
            selected: _size == n,
            onSelected: (_) => setState(() {
              _size = n;
              if (_chosen.length > n) _chosen.removeRange(n, _chosen.length);
            }),
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.auto_awesome, size: 16),
          label: Text(tr('추천으로 채우기')),
          onPressed: () => setState(() {
            final r = Curriculum.recommend(eps, passed, _size, keep: [..._chosen]);
            _chosen
              ..clear()
              ..addAll(r);
          }),
        ),
      ]),
      const SizedBox(height: 8),
      if (_confirmNew)
        _box(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('지금 진행 중인 코스를 버리고 새 코스를 시작할까요? 통과한 편과 복습은 그대로 남아요.'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(children: [
              FilledButton(onPressed: _start, child: Text(tr('새 코스 시작'))),
              const SizedBox(width: 8),
              TextButton(onPressed: () => setState(() => _confirmNew = false), child: Text(tr('취소'))),
            ]),
          ]),
          color: const Color(0xFFFFF6E5),
        ),
      Row(children: [
        Expanded(child: Text(trf('고른 편 {0} / {1}', [_chosen.length, _size]), style: const TextStyle(fontWeight: FontWeight.w800))),
        if (active && !_confirmNew) TextButton(onPressed: () => setState(() => _picking = false), child: Text(tr('지금 코스로'))),
        FilledButton(
          onPressed: _chosen.length == _size ? () => active ? setState(() => _confirmNew = true) : _start() : null,
          child: Text(tr('코스 시작')),
        ),
      ]),
      const SizedBox(height: 6),
      for (final d in eps)
        CheckboxListTile(
          dense: true,
          value: _chosen.contains(d.id),
          onChanged: (v) => setState(() {
            if (v == true && _chosen.length < _size) _chosen.add(d.id);
            if (v != true) _chosen.remove(d.id);
          }),
          title: Text('${d.emoji} ${d.title}', maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('${tr(DialogueService.islandKo[d.island] ?? d.island)} · ${trf('{0}줄', [d.turns.length])}${passed.contains(d.id) ? ' · ${tr('통과')}' : ''}'),
          secondary: passed.contains(d.id) ? const Icon(Icons.verified, color: AppColors.matcha) : null,
        ),
    ];
  }

  void _start() {
    final s = _s!;
    s.course = Course(id: '${DateTime.now().millisecondsSinceEpoch}', dialogueIds: [..._chosen]);
    _chosen.clear();
    _picking = false;
    _confirmNew = false;
    _notice = null;
    _save();
  }

  // ── 진행 중 코스 ──
  List<Widget> _courseView(CurriculumState s) {
    final c = s.course!;
    final today = Curriculum.today();
    final due = s.dueOn(today);
    final newLeft = s.newLeft(today);
    final total = s.todayNew + s.todayReview + due.length + newLeft;
    final done = s.todayNew + s.todayReview;
    final eps = [for (final id in c.dialogueIds) if (_ds.byId(id) != null) _ds.byId(id)!];
    final nextNew = eps.where((d) => !c.practiced.contains(d.id)).take(newLeft).toList();
    return [
      Row(children: [
        Expanded(child: _head(trf('{0} · 코스 {1}편', [s.level, c.dialogueIds.length]))),
        TextButton(onPressed: () => setState(() => _picking = true), child: Text(tr('새 코스'))),
      ]),
      _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(trf('오늘: 복습 {0} · 새 편 {1}', [due.length, newLeft]), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          if (s.streakCount > 0) Text(trf('연속 {0}일', [s.streakCount]), style: const TextStyle(color: AppColors.beni, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: total == 0 ? 0 : done / total, minHeight: 6, borderRadius: BorderRadius.circular(3)),
        if (s.dailyDone(today)) ...[
          const SizedBox(height: 6),
          Text(tr('오늘 분량 끝'), style: const TextStyle(color: AppColors.matcha, fontWeight: FontWeight.w800)),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, children: [
          if (due.isNotEmpty) FilledButton.icon(icon: const Icon(Icons.replay, size: 18), label: Text(trf('복습 {0}', [due.length])), onPressed: () => _review(due)),
          for (final d in nextNew) OutlinedButton(onPressed: () => _practice(d), child: Text('${d.emoji} ${d.title}', maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(tr('하루 목표'), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          for (final (n, label) in [(1, tr('가볍게')), (2, tr('보통')), (3, tr('집중'))])
            ChoiceChip(
              visualDensity: VisualDensity.compact,
              label: Text(label),
              selected: s.dailyGoal == n,
              onSelected: (_) {
                s.dailyGoal = n;
                _save();
              },
            ),
        ]),
      ])),
      _head(tr('코스의 편')),
      for (final d in eps)
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
          child: ListTile(
            onTap: () => _practice(d),
            leading: Icon(c.practiced.contains(d.id) ? Icons.check_circle : Icons.radio_button_unchecked, color: c.practiced.contains(d.id) ? AppColors.matcha : AppColors.muted),
            title: Text('${d.emoji} ${d.title}', maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(c.practiced.contains(d.id) ? tr('연습 끝 · 다시 연습') : tr('연습하기')),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      const SizedBox(height: 10),
      _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('코스 시험'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 4),
        Text(c.allPracticed ? tr('고른 편들에서 섞어 출제 · 80% 이상이면 통과') : trf('모든 편 연습을 마치면 열려요 ({0}/{1})', [c.practiced.length, c.dialogueIds.length]),
            style: const TextStyle(fontSize: 13, color: AppColors.tintaLight)),
        if (c.examScores.isNotEmpty) Text(trf('지난 점수: {0}', [c.examScores.map((x) => '$x%').join(' · ')]), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        const SizedBox(height: 8),
        FilledButton(onPressed: c.allPracticed ? () => _exam(eps) : null, child: Text(tr('시험 보기'))),
      ])),
    ];
  }

  Future<void> _practice(Dialogue d) async {
    final ok = await openFull<bool>(context, (_) => CurriculumPracticeScreen(dialogue: d, pool: _levelEps));
    if (ok == true && mounted) {
      _s!.practiceDone(d, Curriculum.today());
      await _save();
    }
  }

  Future<void> _review(List<ReviewItem> due) async {
    final qs = [for (final r in due.take(20)) Curriculum.reviewQuestion(r.lineId, _ds.all)].whereType<CurriculumQuestion>().toList();
    // 문제를 만들 수 없는 줄(대사가 바뀌어 없어짐)은 대기열에서 뺀다.
    final ok = qs.map((q) => q.lineId).toSet();
    _s!.review.removeWhere((r) => due.take(20).any((d) => d.lineId == r.lineId) && !ok.contains(r.lineId));
    if (qs.isEmpty) return _save();
    final res = await openFull<List<bool>>(context, (_) => CurriculumQuizScreen(title: tr('복습'), questions: qs));
    if (res == null || !mounted) return;
    final today = Curriculum.today();
    for (var i = 0; i < res.length; i++) {
      _s!.reviewAnswered(qs[i].lineId, res[i], today);
    }
    await _save();
  }

  Future<void> _exam(List<Dialogue> eps) async {
    final qs = Curriculum.exam(eps, _levelEps);
    final res = await openFull<List<bool>>(context, (_) => CurriculumQuizScreen(title: tr('코스 시험'), questions: qs, exam: true));
    if (res == null || res.length != qs.length || !mounted) return;
    final correct = res.where((x) => x).length;
    final score = scoreOf(correct, qs.length);
    final wrong = {for (var i = 0; i < qs.length; i++) if (!res[i]) qs[i].dialogueId};
    final s = _s!;
    final passed = s.examDone(score, wrong, Curriculum.today());
    if (passed) {
      final left = _levelEps.where((d) => !s.passedDialogues.contains(d.id)).length;
      final nx = left == 0 ? nextLevel(s.level!) : null;
      if (nx != null) s.level = nx;
      _notice = left == 0
          ? (nx != null ? trf('{0}% 통과! 레벨의 편을 모두 통과해 {1} 레벨이 열렸어요.', [score, nx]) : trf('{0}% 통과! 모든 레벨을 마쳤어요.', [score]))
          : trf('{0}% 통과! 다음 코스를 골라 주세요.', [score]);
    } else {
      _notice = trf('{0}% — 80% 이상이면 통과예요. 틀린 편 {1}개를 다시 연습한 뒤 시험을 다시 봐요.', [score, wrong.length]);
    }
    await _save();
  }
}

/// 홈·학습 화면이 커리큘럼 카드를 다시 그리게 하는 신호.
final curriculumChanged = ValueNotifier<int>(0);

/// 홈 카드: 「오늘: 복습 N · 새 편 N」 + 진행 막대(§6). 누르면 커리큘럼.
class CurriculumHomeCard extends StatefulWidget {
  const CurriculumHomeCard({super.key});
  @override
  State<CurriculumHomeCard> createState() => _CurriculumHomeCardState();
}

class _CurriculumHomeCardState extends State<CurriculumHomeCard> {
  CurriculumState? _s;
  @override
  void initState() {
    super.initState();
    curriculumChanged.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    curriculumChanged.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final s = await Curriculum.load();
    if (mounted) setState(() => _s = s);
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final today = Curriculum.today();
    String line = tr('레벨에서 회화를 골라 매일 연습 · 복습 · 코스 시험');
    double? prog;
    var doneToday = false;
    if (s != null && s.course != null && s.course!.passedAt == null) {
      final due = s.dueOn(today).length;
      final nl = s.newLeft(today);
      final done = s.todayNew + s.todayReview;
      final total = done + due + nl;
      prog = total == 0 ? 0 : done / total;
      doneToday = s.dailyDone(today);
      line = doneToday ? trf('오늘 분량 끝 · 연속 {0}일', [s.streakCount]) : trf('오늘: 복습 {0} · 새 편 {1}', [due, nl]);
    } else if (s != null && s.level != null) {
      line = trf('{0} · 다음 코스를 골라 주세요', [s.level]);
    }
    return InkWell(
      onTap: () => openPane(context, (_) => const CurriculumScreen()),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.beniLight), borderRadius: BorderRadius.circular(14), boxShadow: kCardShadow),
        child: Row(children: [
          const Icon(Icons.school_outlined, color: AppColors.beni, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('토크버스 커리큘럼'), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.sumi, fontSize: 15)),
              const SizedBox(height: 2),
              Text(line, style: TextStyle(fontSize: 12, color: doneToday ? AppColors.matcha : AppColors.tintaLight, fontWeight: FontWeight.w600)),
              if (prog != null) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(value: prog, minHeight: 5, borderRadius: BorderRadius.circular(3)),
              ],
            ]),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ]),
      ),
    );
  }
}

/// 편 연습: ① 듣기·읽기(전체 재생, 줄마다 뜻) ② 따라 말하기(줄 반복 듣기, 채점 없음) ③ 확인 문제. 끝까지 하면 true 를 돌려준다.
class CurriculumPracticeScreen extends StatefulWidget {
  final Dialogue dialogue;
  final List<Dialogue> pool;
  const CurriculumPracticeScreen({super.key, required this.dialogue, required this.pool});
  @override
  State<CurriculumPracticeScreen> createState() => _CurriculumPracticeScreenState();
}

class _CurriculumPracticeScreenState extends State<CurriculumPracticeScreen> {
  final Set<int> _shown = {};
  int? _playing;
  bool _all = false;

  @override
  void dispose() {
    _all = false;
    DialogueAudio.instance.stop();
    super.dispose();
  }

  Future<void> _playAll() async {
    if (_all) {
      setState(() => _all = false);
      await DialogueAudio.instance.stop();
      setState(() => _playing = null);
      return;
    }
    setState(() => _all = true);
    for (final t in widget.dialogue.turns) {
      if (!_all || !mounted) break;
      setState(() => _playing = t.num);
      await speakTurn(widget.dialogue, t);
    }
    if (mounted) {
      setState(() {
        _all = false;
        _playing = null;
      });
    }
  }

  Future<void> _one(DialogueTurn t, {int times = 1}) async {
    _all = false;
    await DialogueAudio.instance.stop();
    for (var i = 0; i < times && mounted; i++) {
      setState(() => _playing = t.num);
      await speakTurn(widget.dialogue, t);
    }
    if (mounted) setState(() => _playing = null);
  }

  Future<void> _quiz() async {
    _all = false;
    await DialogueAudio.instance.stop();
    if (!mounted) return;
    final qs = Curriculum.practiceQuiz(widget.dialogue, widget.pool);
    final res = await Navigator.of(context).push<List<bool>>(MaterialPageRoute(builder: (_) => CurriculumQuizScreen(title: widget.dialogue.title, questions: qs)));
    if (res != null && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dialogue;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text('${d.emoji} ${d.title}')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 100 + bottomInset(context)),
        children: [
          if (d.scene.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(d.sceneShown, style: const TextStyle(color: AppColors.tintaLight, fontSize: 13))),
          Text(tr('① 듣고 읽기 — 줄을 누르면 뜻 · 🔁 은 세 번 따라 듣기'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 6),
          for (final t in d.turns)
            Card(
              elevation: 0,
              color: _playing == t.num ? const Color(0xFFFFF8E1) : AppColors.washi,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
              child: ListTile(
                onTap: () {
                  setState(() => _shown.contains(t.num) ? _shown.remove(t.num) : _shown.add(t.num));
                  _one(t);
                },
                leading: Text(d.speakerName(t.speaker), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.muted)),
                title: Text(t.tl.replaceAll(RegExp(r'\{[a-z_]+\}'), ''), style: const TextStyle(fontSize: 17)),
                subtitle: _shown.contains(t.num) ? Text([if (t.rd.isNotEmpty) t.rd, t.ko].join('\n')) : null,
                trailing: IconButton(tooltip: tr('세 번 따라 듣기'), icon: const Icon(Icons.repeat), onPressed: () => _one(t, times: 3)),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            Expanded(child: OutlinedButton.icon(icon: Icon(_all ? Icons.stop : Icons.play_arrow), label: Text(_all ? tr('멈춤') : tr('전체 듣기')), onPressed: _playAll)),
            const SizedBox(width: 10),
            Expanded(child: FilledButton(onPressed: _quiz, child: Text(tr('③ 확인 문제')))),
          ]),
        ),
      ),
    );
  }
}

/// 4지선다 문제 풀기 — 답마다 맞음/틀림을 보이고 다음으로. 끝나면 결과(문제마다 true/false)를 돌려준다.
class CurriculumQuizScreen extends StatefulWidget {
  final String title;
  final List<CurriculumQuestion> questions;
  final bool exam;
  const CurriculumQuizScreen({super.key, required this.title, required this.questions, this.exam = false});
  @override
  State<CurriculumQuizScreen> createState() => _CurriculumQuizScreenState();
}

class _CurriculumQuizScreenState extends State<CurriculumQuizScreen> {
  int _i = 0;
  int? _picked;
  final List<bool> _res = [];

  void _pick(int c) {
    if (_picked != null) return;
    setState(() {
      _picked = c;
      _res.add(c == widget.questions[_i].answer);
    });
  }

  void _next() {
    if (_i + 1 >= widget.questions.length) {
      setState(() => _i++);
      return;
    }
    setState(() {
      _i++;
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final qs = widget.questions;
    final done = _i >= qs.length;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(widget.title)),
      body: qs.isEmpty
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(tr('이 편은 문제를 만들 줄이 모자라요.')),
                const SizedBox(height: 8),
                FilledButton(onPressed: () => Navigator.pop(context, <bool>[]), child: Text(tr('끝내기'))),
              ]),
            )
          : done
              ? _result()
              : _question(qs[_i]),
    );
  }

  Widget _result() {
    final c = _res.where((x) => x).length;
    final sc = scoreOf(c, _res.length);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$sc%', style: TextStyle(fontSize: 48, fontWeight: FontWeight.w800, color: passes(sc) ? AppColors.matcha : AppColors.beni)),
          Text(trf('{0} / {1} 정답', [c, _res.length])),
          if (widget.exam) Text(passes(sc) ? tr('통과!') : tr('80% 이상이면 통과예요'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.pop(context, List<bool>.from(_res)), child: Text(tr('끝내기'))),
        ]),
      ),
    );
  }

  Widget _question(CurriculumQuestion q) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)),
      children: [
        LinearProgressIndicator(value: _i / widget.questions.length, minHeight: 4),
        const SizedBox(height: 6),
        Text('${_i + 1} / ${widget.questions.length} · ${q.kind == 'blank' ? tr('빈칸에 들어갈 낱말') : tr('알맞은 뜻')}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 14),
        Text(q.prompt, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
        if (q.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(q.sub, style: const TextStyle(color: AppColors.tintaLight))),
        const SizedBox(height: 18),
        for (var c = 0; c < q.choices.length; c++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                backgroundColor: _picked == null
                    ? null
                    : c == q.answer
                        ? const Color(0xFFE3F5EC)
                        : (c == _picked ? const Color(0xFFFDE7E7) : null),
              ),
              onPressed: () => _pick(c),
              child: Text(q.choices[c], style: TextStyle(fontSize: q.kind == 'blank' ? 18 : 15, color: AppColors.sumi)),
            ),
          ),
        if (_picked != null)
          FilledButton(onPressed: _next, child: Text(_i + 1 >= widget.questions.length ? tr('결과 보기') : tr('다음'))),
      ],
    );
  }
}
