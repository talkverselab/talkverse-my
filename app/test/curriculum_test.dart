import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:burmese_universe/services/curriculum.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// 토크버스 커리큘럼(CURRICULUM_SPEC.md) — 80% 경계, 간격 반복 날짜, 저장 형식, 문제 생성.
List<Dialogue> loadR1() => [
      for (final f in Directory('assets/data/dialogues/R1').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json')))
        Dialogue.fromJson(json.decode(f.readAsStringSync()) as Map<String, dynamic>),
    ].whereType<Dialogue>().toList();

void main() {
  test('점수 = 정답/문제 소수점 버림, 80% 이상 통과', () {
    expect(scoreOf(8, 10), 80);
    expect(passes(scoreOf(8, 10)), isTrue);
    expect(scoreOf(79, 99), 79); // 79.79… → 79
    expect(passes(scoreOf(79, 99)), isFalse);
    expect(scoreOf(4, 5), 80);
    expect(passes(scoreOf(23, 29)), isFalse); // 79.3
    expect(passes(scoreOf(24, 30)), isTrue);
    expect(scoreOf(0, 0), 0);
  });

  test('복습 간격 1 → 3 → 7일, 틀리면 1일, 7일까지 맞히면 졸업', () {
    const today = '2026-11-22';
    var r = const ReviewItem('x#1', today, 0);
    r = r.answered(true, today)!;
    expect((r.step, r.due), (1, '2026-11-25'));
    r = r.answered(true, '2026-11-25')!;
    expect((r.step, r.due), (2, '2026-12-02'));
    expect(r.answered(true, '2026-12-02'), isNull);
    final w = r.answered(false, '2026-12-02')!;
    expect((w.step, w.due), (0, '2026-12-03'));
    expect(addDays('2026-12-31', 1), '2027-01-01');
  });

  test('연습 → 복습 대기열 1일 뒤, 시험 통과·불합격, 저장 형식 왕복', () {
    final eps = loadR1().take(3).toList();
    final s = CurriculumState(level: 'R1')..course = Course(id: 'c1', dialogueIds: [for (final d in eps) d.id]);
    const today = '2026-11-22';
    expect(s.newLeft(today), 2);
    for (final d in eps) {
      s.practiceDone(d, today);
    }
    expect(s.course!.allPracticed, isTrue);
    expect(s.review.every((r) => r.due == '2026-11-23'), isTrue);
    expect(s.dueOn(today), isEmpty);
    expect(s.dueOn('2026-11-23').length, s.review.length);
    expect(s.streakCount, 1);
    expect(s.examDone(79, {eps[0].id}, today), isFalse);
    expect(s.course!.practiced, isNot(contains(eps[0].id)));
    s.practiceDone(eps[0], today);
    expect(s.examDone(80, {}, today), isTrue);
    expect(s.passedDialogues.toSet(), {for (final d in eps) d.id});
    final back = CurriculumState.fromJson(json.decode(json.encode(s.toJson())) as Map);
    expect(back.toJson(), s.toJson());
    expect(s.toJson().keys, containsAll(['level', 'dailyGoal', 'course', 'passedDialogues', 'review', 'streak']));
    expect(Curriculum.prefKey, 'curriculum_v1');
  });

  test('문제 생성: 편 최대 10문제·정답 하나, 시험 편당 3↑·최대 30, 추천은 주제 안 겹침', () {
    final eps = loadR1();
    final r = Random(1);
    for (final d in eps.take(20)) {
      final qs = Curriculum.practiceQuiz(d, eps, rnd: r);
      expect(qs.length, inInclusiveRange(1, 10), reason: d.id);
      expect(qs.length, lessThanOrEqualTo(d.turns.length));
      for (final q in qs) {
        expect(q.choices.length, 4);
        expect(q.choices.toSet().length, 4, reason: '${q.lineId} ${q.choices}');
        expect(q.answer, inInclusiveRange(0, 3));
      }
    }
    final ex = Curriculum.exam(eps.take(10).toList(), eps, rnd: r);
    expect(ex.length, 30);
    for (final d in eps.take(10)) {
      expect(ex.where((q) => q.dialogueId == d.id).length, greaterThanOrEqualTo(2));
    }
    final ex3 = Curriculum.exam(eps.take(3).toList(), eps, rnd: r);
    for (final d in eps.take(3)) {
      expect(ex3.where((q) => q.dialogueId == d.id).length, greaterThanOrEqualTo(3));
    }
    final rec = Curriculum.recommend(eps, {}, 5);
    expect(rec.length, 5);
    expect(rec.map((id) => eps.firstWhere((d) => d.id == id).island).toSet().length, 5);
  });
}
