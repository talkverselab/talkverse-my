import 'dart:convert';
import 'dart:math';

import '../core/prefs.dart';
import 'dialogue_service.dart';

/// 토크버스 커리큘럼 — 전 언어 공통 기준 `~/talkverse/CURRICULUM_SPEC.md`(uk, 2026-11-22).
/// 사용자 원문 「해당 레벨에서 몇개의 다이얼로그를 고르게 하고 … 연습하고 복습해서 80% 이상이 넘으면 코스가 넘어가고 매일 분량을 주고」.
/// 레벨 = 회화 레벨(R1~R3), 코스 = 고른 편 3·5·10, 편마다 확인 문제, 복습 1·3·7일, 코스 시험 80% 이상 통과, 하루 목표 새 편 1·2·3 + 복습.
/// 저장 = 기기(`Prefs`) 키 `curriculum_v1`, 형식은 문서 §7 그대로(+ `today` — 오늘 한 새 편·복습 수, 매일 분량 표시용).

/// 날짜는 'yyyy-MM-dd' 문자열(기기 현지 날짜).
String dayOf(DateTime t) => '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
String addDays(String day, int n) {
  final p = day.split('-').map(int.parse).toList();
  return dayOf(DateTime(p[0], p[1], p[2] + n));
}

/// 점수 = 정답 수 / 문제 수, 소수점 버림(§5).
int scoreOf(int correct, int total) => total == 0 ? 0 : (correct * 100) ~/ total;
bool passes(int score) => score >= 80;

/// 복습 간격(§4): 1일 → 3일 → 7일. 맞히면 다음 간격, 틀리면 1일로. 7일 간격까지 맞히면 졸업(대기열에서 뺌).
const reviewSteps = [1, 3, 7];

class ReviewItem {
  final String lineId; // '<편id>#<턴번호>'
  final String due;
  final int step; // reviewSteps 의 자리
  const ReviewItem(this.lineId, this.due, this.step);
  Map<String, dynamic> toJson() => {'lineId': lineId, 'due': due, 'step': step};
  static ReviewItem fromJson(Map m) => ReviewItem('${m['lineId']}', '${m['due']}', (m['step'] as num?)?.toInt() ?? 0);

  /// 복습 답 하나 반영 → 다음 항목(null = 졸업).
  ReviewItem? answered(bool ok, String today) {
    if (!ok) return ReviewItem(lineId, addDays(today, reviewSteps[0]), 0);
    final next = step + 1;
    if (next >= reviewSteps.length) return null;
    return ReviewItem(lineId, addDays(today, reviewSteps[next]), next);
  }
}

class Course {
  final String id;
  final List<String> dialogueIds;
  final List<String> practiced;
  final List<int> examScores;
  final String? passedAt;
  const Course({required this.id, required this.dialogueIds, this.practiced = const [], this.examScores = const [], this.passedAt});
  bool get allPracticed => dialogueIds.every(practiced.contains);
  Map<String, dynamic> toJson() => {'id': id, 'dialogueIds': dialogueIds, 'practiced': practiced, 'examScores': examScores, 'passedAt': passedAt};
  static Course fromJson(Map m) => Course(
        id: '${m['id']}',
        dialogueIds: [for (final x in (m['dialogueIds'] as List? ?? const [])) '$x'],
        practiced: [for (final x in (m['practiced'] as List? ?? const [])) '$x'],
        examScores: [for (final x in (m['examScores'] as List? ?? const [])) (x as num).toInt()],
        passedAt: m['passedAt'] as String?,
      );
  Course copyWith({List<String>? practiced, List<int>? examScores, String? passedAt}) =>
      Course(id: id, dialogueIds: dialogueIds, practiced: practiced ?? this.practiced, examScores: examScores ?? this.examScores, passedAt: passedAt ?? this.passedAt);
}

class CurriculumState {
  String? level;
  int dailyGoal; // 새 편 수 1·2·3(기본 2 = 보통)
  Course? course;
  List<String> passedDialogues;
  List<ReviewItem> review;
  int streakCount;
  String? streakLastDay;
  String todayDay;
  int todayNew, todayReview;
  CurriculumState({
    this.level,
    this.dailyGoal = 2,
    this.course,
    List<String>? passedDialogues,
    List<ReviewItem>? review,
    this.streakCount = 0,
    this.streakLastDay,
    this.todayDay = '',
    this.todayNew = 0,
    this.todayReview = 0,
  })  : passedDialogues = passedDialogues ?? [],
        review = review ?? [];

  Map<String, dynamic> toJson() => {
        'level': level,
        'dailyGoal': dailyGoal,
        'course': course?.toJson(),
        'passedDialogues': passedDialogues,
        'review': [for (final r in review) r.toJson()],
        'streak': {'count': streakCount, 'lastDay': streakLastDay},
        'today': {'day': todayDay, 'new': todayNew, 'review': todayReview},
      };

  static CurriculumState fromJson(Map m) {
    final s = (m['streak'] as Map?) ?? const {};
    final t = (m['today'] as Map?) ?? const {};
    return CurriculumState(
      level: m['level'] as String?,
      dailyGoal: ((m['dailyGoal'] as num?)?.toInt() ?? 2).clamp(1, 3),
      course: m['course'] is Map ? Course.fromJson(m['course'] as Map) : null,
      passedDialogues: [for (final x in (m['passedDialogues'] as List? ?? const [])) '$x'],
      review: [for (final x in (m['review'] as List? ?? const [])) if (x is Map) ReviewItem.fromJson(x)],
      streakCount: (s['count'] as num?)?.toInt() ?? 0,
      streakLastDay: s['lastDay'] as String?,
      todayDay: '${t['day'] ?? ''}',
      todayNew: (t['new'] as num?)?.toInt() ?? 0,
      todayReview: (t['review'] as num?)?.toInt() ?? 0,
    );
  }

  /// 날짜가 바뀌었으면 오늘 칸을 비운다.
  void rollDay(String today) {
    if (todayDay == today) return;
    todayDay = today;
    todayNew = 0;
    todayReview = 0;
  }

  List<ReviewItem> dueOn(String today) => review.where((r) => r.due.compareTo(today) <= 0).toList();

  /// 오늘 남은 새 편 수(코스의 아직 연습 안 한 편과 하루 목표 중 작은 쪽).
  int newLeft(String today) {
    rollDay(today);
    final c = course;
    final left = c == null ? 0 : c.dialogueIds.where((d) => !c.practiced.contains(d)).length;
    return min(max(0, dailyGoal - todayNew), left);
  }

  bool dailyDone(String today) => dueOn(today).isEmpty && newLeft(today) == 0 && (todayNew > 0 || todayReview > 0);

  /// 오늘 분량을 다 했으면 연속 일수 갱신(하루 한 번).
  void touchStreak(String today) {
    if (!dailyDone(today) || streakLastDay == today) return;
    streakCount = streakLastDay == addDays(today, -1) ? streakCount + 1 : 1;
    streakLastDay = today;
  }

  /// 편 연습을 마침: 연습 표시, 그 편 줄 전부를 복습 대기열(1일 뒤)에 — 틀린 줄도 1일 뒤(§4).
  void practiceDone(Dialogue d, String today) {
    rollDay(today);
    final c = course;
    if (c != null && c.dialogueIds.contains(d.id) && !c.practiced.contains(d.id)) {
      course = c.copyWith(practiced: [...c.practiced, d.id]);
      todayNew++;
    }
    for (final t in d.turns) {
      final id = '${d.id}#${t.num}';
      review.removeWhere((r) => r.lineId == id);
      review.add(ReviewItem(id, addDays(today, reviewSteps[0]), 0));
    }
    touchStreak(today);
  }

  void reviewAnswered(String lineId, bool ok, String today) {
    rollDay(today);
    final i = review.indexWhere((r) => r.lineId == lineId);
    if (i < 0) return;
    final next = review[i].answered(ok, today);
    if (next == null) {
      review.removeAt(i);
    } else {
      review[i] = next;
    }
    todayReview++;
    touchStreak(today);
  }

  /// 코스 시험 결과. 통과면 편들을 통과 목록에, 아니면 틀린 편의 연습 표시를 지워 다시 연습하게(§5). 통과 여부를 돌려줌.
  bool examDone(int score, Set<String> wrongDialogues, String today) {
    final c = course;
    if (c == null) return false;
    if (passes(score)) {
      passedDialogues = {...passedDialogues, ...c.dialogueIds}.toList();
      course = c.copyWith(examScores: [...c.examScores, score], passedAt: today);
      return true;
    }
    course = c.copyWith(examScores: [...c.examScores, score], practiced: c.practiced.where((d) => !wrongDialogues.contains(d)).toList());
    return false;
  }
}

/// 확인 문제 하나 — 뜻 고르기(미얀마어 → 한국어 4지선다) · 빈칸 낱말 고르기(빈칸 문장 → 낱말 4지선다).
class CurriculumQuestion {
  final String lineId, dialogueId;
  final String kind; // 'meaning' · 'blank'
  final String prompt, sub;
  final List<String> choices;
  final int answer;
  const CurriculumQuestion({required this.lineId, required this.dialogueId, required this.kind, required this.prompt, this.sub = '', required this.choices, required this.answer});
}

class Curriculum {
  Curriculum._();
  static const prefKey = 'curriculum_v1';
  static const sizes = [3, 5, 10];

  static Future<CurriculumState> load() async {
    final p = await Prefs.getInstance();
    final raw = p.getString(prefKey);
    if (raw == null) return CurriculumState();
    try {
      return CurriculumState.fromJson(jsonDecode(raw) as Map);
    } catch (_) {
      return CurriculumState();
    }
  }

  static Future<void> save(CurriculumState s) async {
    final p = await Prefs.getInstance();
    await p.setString(prefKey, jsonEncode(s.toJson()));
  }

  static String today() => dayOf(DateTime.now());

  static String _clean(String s) => s.replaceAll(RegExp(r'\([^)]*\)|\{[a-z_]+\}'), '').trim();

  /// 「추천으로 채우기」: 아직 통과 안 한 편에서 주제가 겹치지 않게 차례로(모자라면 겹쳐서).
  static List<String> recommend(List<Dialogue> level, Set<String> passed, int n, {List<String> keep = const []}) {
    final pool = level.where((d) => !passed.contains(d.id) && !keep.contains(d.id)).toList();
    final out = [...keep];
    final used = {for (final id in keep) level.firstWhere((d) => d.id == id, orElse: () => pool.first).island};
    for (final pass in [0, 1]) {
      for (final d in pool) {
        if (out.length >= n) break;
        if (out.contains(d.id)) continue;
        if (pass == 0 && used.contains(d.island)) continue;
        out.add(d.id);
        used.add(d.island);
      }
    }
    return out.take(n).toList();
  }

  /// 한 줄로 문제 하나. [others] = 오답 후보를 뽑을 줄들.
  static CurriculumQuestion? question(Dialogue d, DialogueTurn t, List<DialogueTurn> others, Random rnd, {bool blank = false}) {
    final tl = _clean(t.tl);
    if (tl.isEmpty || t.ko.isEmpty) return null;
    if (blank) {
      final words = tl.split(RegExp(r'\s+')).where((w) => w.replaceAll(RegExp(r'[။၊?!.,]'), '').runes.length >= 2).toList();
      final pool = {for (final o in others) ..._clean(o.tl).split(RegExp(r'\s+'))}
          .map((w) => w.replaceAll(RegExp(r'[။၊?!.,]'), ''))
          .where((w) => w.runes.length >= 2)
          .toSet();
      if (words.isNotEmpty) {
        final w = words[rnd.nextInt(words.length)];
        final ans = w.replaceAll(RegExp(r'[။၊?!.,]'), '');
        final wrong = (pool..remove(ans)).toList()..shuffle(rnd);
        if (wrong.length >= 3) {
          final ch = [ans, ...wrong.take(3)]..shuffle(rnd);
          return CurriculumQuestion(
              lineId: '${d.id}#${t.num}', dialogueId: d.id, kind: 'blank',
              prompt: tl.replaceFirst(ans, '＿＿＿'), sub: t.ko, choices: ch, answer: ch.indexOf(ans));
        }
      }
    }
    final wrong = others.map((o) => o.ko).where((k) => k.isNotEmpty && k != t.ko).toSet().toList()..shuffle(rnd);
    if (wrong.length < 3) return null;
    final ch = [t.ko, ...wrong.take(3)]..shuffle(rnd);
    return CurriculumQuestion(lineId: '${d.id}#${t.num}', dialogueId: d.id, kind: 'meaning', prompt: tl, sub: t.rd, choices: ch, answer: ch.indexOf(t.ko));
  }

  /// 편 확인 문제: 줄 수만큼, 최대 10문제(§3). 뜻·빈칸을 번갈아.
  static List<CurriculumQuestion> practiceQuiz(Dialogue d, List<Dialogue> pool, {Random? rnd, int max = 10}) {
    final r = rnd ?? Random();
    final others = [...d.turns, for (final p in pool) if (p.id != d.id) ...p.turns];
    final turns = [...d.turns]..shuffle(r);
    final out = <CurriculumQuestion>[];
    for (final t in turns) {
      if (out.length >= max) break;
      final q = question(d, t, others.where((o) => !identical(o, t)).toList(), r, blank: out.length.isOdd);
      if (q != null) out.add(q);
    }
    return out;
  }

  /// 코스 시험: 편당 최소 3문제, 전체 최대 30문제(§5).
  static List<CurriculumQuestion> exam(List<Dialogue> ds, List<Dialogue> pool, {Random? rnd}) {
    final r = rnd ?? Random();
    final per = ds.isEmpty ? 0 : max(3, 30 ~/ ds.length);
    final out = <CurriculumQuestion>[];
    for (final d in ds) {
      out.addAll(practiceQuiz(d, pool, rnd: r, max: min(per, 30)));
    }
    out.shuffle(r);
    return out.take(30).toList();
  }

  /// 복습 문제 — 대기열 줄 하나에 뜻 고르기 한 문제.
  static CurriculumQuestion? reviewQuestion(String lineId, List<Dialogue> all, {Random? rnd}) {
    final i = lineId.lastIndexOf('#');
    if (i < 0) return null;
    final d = all.where((x) => x.id == lineId.substring(0, i)).firstOrNull;
    final n = int.tryParse(lineId.substring(i + 1));
    final t = d?.turns.where((x) => x.num == n).firstOrNull;
    if (d == null || t == null) return null;
    final others = [...d.turns.where((o) => !identical(o, t)), for (final p in all.where((p) => p.region == d.region && p.id != d.id).take(20)) ...p.turns];
    return question(d, t, others, rnd ?? Random());
  }
}

/// 다음 레벨(편이 있는 레벨 순서에서).
String? nextLevel(String level) {
  final rs = DialogueService.instance.regions;
  final i = rs.indexOf(level);
  return i >= 0 && i + 1 < rs.length ? rs[i + 1] : null;
}
