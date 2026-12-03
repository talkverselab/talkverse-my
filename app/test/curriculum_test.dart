import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/data/entitlement.dart';
import 'package:burmese_universe/core/theme.dart';
import 'package:burmese_universe/screens/curriculum_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:burmese_universe/services/curriculum_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';

Dialogue _d(String id, String island, int n) => Dialogue.fromJson({
      'id': id,
      'region': 'R1',
      'island': island,
      'turns': [
        for (var i = 1; i <= n; i++) {'num': i, 'speaker': i.isOdd ? 'A' : 'B', 'my': 'စာ$id$i', 'ko': '뜻$id$i'}
      ],
    })!;

void main() {
  group('§12 단계·편 목록은 JSON(서버 판 우선)', () {
    final svc = CurriculumService.instance;
    Map<String, dynamic> content(int rev, List<List<String>> stages) => {
          'rev': rev,
          'stages': [
            for (var i = 0; i < stages.length; i++) {'n': i + 1, 'title': '${i + 1}단계', 'dialogueIds': stages[i]}
          ],
          'prep': [],
        };
    setUp(() => SharedPreferences.setMockInitialValues({}));
    Future<void> load(WidgetTester t) async {
      if (!DialogueService.instance.isLoaded) await t.runAsync(() => DialogueService.instance.ensureLoaded());
    }
    tearDown(() => svc.content = null);

    testWidgets('앱에 없는 편 id 는 건너뛰고, 편 0개 단계는 숨김', (t) async {
      await load(t);
      Entitlement.testPremium = true; // 단계 읽기 시험 — 잠금은 아래 시험에서
      addTearDown(() => Entitlement.testPremium = null);
      final real = DialogueService.instance.all.take(3).map((d) => d.id).toList();
      svc.content = content(1, [real, ['없는편_x'], [real.last]]);
      expect(svc.levels, ['1', '3']);
      expect(svc.levelList('1').map((d) => d.id), real);
      expect(svc.nextLevel('1'), '3');
      expect(svc.levelTitle('3'), '3단계');
    });

    testWidgets('이용권이 없으면 단계의 편 = 열 수 있는 편만(잠긴 편은 건너뜀)', (t) async {
      await load(t);
      final r1 = DialogueService.instance.list(region: 'R1');
      final free = r1.firstWhere((d) => d.free).id, locked = r1.firstWhere((d) => !d.free).id;
      svc.content = content(1, [[free, locked]]);
      Entitlement.testPremium = false;
      addTearDown(() => Entitlement.testPremium = null);
      expect(svc.levelList('1').map((d) => d.id), [free]);
      Entitlement.testPremium = true;
      expect(svc.levelList('1').map((d) => d.id), [free, locked]);
    });

    testWidgets('JSON 이 없거나 쓸 단계가 없으면 옛 회화 레벨', (t) async {
      await load(t);
      svc.content = null;
      expect(svc.usesStages, isFalse);
      expect(svc.levels, contains('R1'));
      svc.content = content(1, [['없는편']]);
      expect(svc.usesStages, isFalse);
    });

    testWidgets('서버 rev 가 더 높을 때만 받아 바꿈, 옛 R 레벨은 단계로', (t) async {
      await load(t);
      final real = DialogueService.instance.all.take(2).map((d) => d.id).toList();
      svc.content = content(5, [real]);
      svc.state.level = '1';
      expect(await t.runAsync(() => svc.refreshContent(fetch: (_) async => json.encode(content(4, [real, real])))), isFalse);
      expect(svc.levels, ['1']);
      expect(await t.runAsync(() => svc.refreshContent(fetch: (_) async => json.encode(content(6, [real, real])))), isTrue);
      expect(svc.levels, ['1', '2']);
      expect(await t.runAsync(() => svc.refreshContent(fetch: (_) async => null)), isFalse); // 404·오프라인
      expect(CurriculumService.stageOfRegion('R0'), '1');
      expect(CurriculumService.stageOfRegion('R1'), '1');
      expect(CurriculumService.stageOfRegion('R3'), '3');
    });

    testWidgets('단계 JSON 의 pick·pass·daily·desc 를 씀(없으면 3·5·10 / 80 / 1·2·3)', (t) async {
      await load(t);
      final real = DialogueService.instance.all.take(3).map((d) => d.id).toList();
      svc.content = {
        'rev': 1,
        'stages': [
          {'n': 1, 'title': '첫 단계', 'desc': '설명', 'dialogueIds': real, 'pick': [2, 4], 'pass': 70, 'daily': {'light': 2, 'normal': 4, 'focus': 6}},
          {'n': 2, 'dialogueIds': real},
        ],
      };
      expect(svc.pickSizes('1'), [2, 4]);
      expect(svc.passFor('1'), 70);
      expect(svc.dailyCounts('1'), [2, 4, 6]);
      expect(svc.levelDesc('1'), '설명');
      expect(svc.pickSizes('2'), [3, 5, 10]);
      expect(svc.passFor('2'), 80);
      expect(svc.dailyCounts('2'), [1, 2, 3]);
      expect(svc.levelTitle('2'), '2단계');
      final st = CurriculumState(level: '1')..course = Course('c', ['a']);
      expect(st.recordExam(7, 10, {}, '2026-11-23', pass: 70), isTrue);
      final st2 = CurriculumState(level: '1')..course = Course('c', ['a']);
      expect(st2.recordExam(7, 10, {'a'}, '2026-11-23'), isFalse);
      st.dailyCounts = svc.dailyCounts('1');
      st.dailyGoal = 2;
      expect(st.newLeft('2026-11-24'), 4);
    });

    testWidgets('앱 묶음 curriculum_my.json 의 편 id 는 모두 앱 편', (t) async {
      await load(t);
      final j = json.decode(File('assets/curriculum_my.json').readAsStringSync()) as Map;
      final ids = DialogueService.instance.all.map((d) => d.id).toSet();
      for (final st in j['stages'] as List) {
        for (final id in st['dialogueIds'] as List) {
          expect(ids, contains(id));
        }
      }
    });
  });

  group('점수 80% 경계', () {
    test('소수점 버림', () {
      expect(scorePercent(7, 9), 77);
      expect(scorePercent(2, 3), 66);
      expect(scorePercent(0, 0), 0);
    });
    test('80% 이상만 통과', () {
      expect(isPass(8, 10), isTrue);
      expect(isPass(79, 100), isFalse);
      expect(isPass(4, 5), isTrue);
      expect(isPass(23, 29), isFalse); // 79.3 → 79
      expect(isPass(24, 30), isTrue);
    });
    test('시험 기록 — 통과면 편 통과, 아니면 틀린 편 연습 다시', () {
      final st = CurriculumState(course: Course('c', ['a', 'b'], practiced: ['a', 'b']));
      expect(st.recordExam(7, 10, {'b'}, '2026-11-22'), isFalse);
      expect(st.course!.practiced, ['a']);
      expect(st.passedDialogues, isEmpty);
      st.course!.practiced.add('b');
      expect(st.recordExam(8, 10, {}, '2026-11-23'), isTrue);
      expect(st.course!.passedAt, '2026-11-23');
      expect(st.passedDialogues, ['a', 'b']);
      expect(st.course!.examScores, [70, 80]);
    });
  });

  group('간격 반복 날짜', () {
    test('1일 → 3일 → 7일 → 졸업', () {
      final st = CurriculumState();
      st.enqueue('x#1', '2026-11-22');
      expect(st.review.single.due, '2026-11-23');
      st.grade('x#1', true, '2026-11-23');
      expect(st.review.single.due, '2026-11-26');
      st.grade('x#1', true, '2026-11-26');
      expect(st.review.single.due, '2026-12-03');
      st.grade('x#1', true, '2026-12-03');
      expect(st.review, isEmpty);
    });
    test('틀리면 1일 뒤 처음 간격으로', () {
      final st = CurriculumState();
      st.enqueue('x#1', '2026-11-22');
      st.grade('x#1', true, '2026-11-23');
      st.grade('x#1', false, '2026-11-26');
      expect(st.review.single.step, 0);
      expect(st.review.single.due, '2026-11-27');
    });
    test('달·해 넘김', () {
      expect(addDays('2026-12-30', 3), '2027-01-02');
      expect(addDays('2028-02-28', 1), '2028-02-29');
    });
  });

  group('하루 분량·연속', () {
    test('새 편 목표를 채우고 복습이 없으면 끝, 연속 일수', () {
      final st = CurriculumState(dailyGoal: 1, course: Course('c', ['a', 'b']));
      expect(st.dayDone('2026-11-22'), isFalse);
      st.markPracticed('a', [1, 2], '2026-11-22');
      expect(st.dayDone('2026-11-22'), isTrue);
      expect(st.streakShown('2026-11-22'), 1);
      // 다음 날: 복습 2줄 + 새 편 1
      expect(st.dueReview('2026-11-23').length, 2);
      st.grade('a#1', true, '2026-11-23');
      st.grade('a#2', true, '2026-11-23');
      st.markPracticed('b', [1], '2026-11-23');
      expect(st.todayReview, 2);
      expect(st.streakShown('2026-11-23'), 2);
      expect(st.streakShown('2026-11-25'), 0);
    });
    test('저장 형식 왕복', () {
      final st = CurriculumState(level: 'R1', course: Course('c', ['a']));
      st.markPracticed('a', [1], '2026-11-22');
      final back = CurriculumState.fromJson(st.toJson());
      expect(back.toJson(), st.toJson());
      expect(st.toJson().keys, containsAll(['level', 'dailyGoal', 'course', 'passedDialogues', 'review', 'streak']));
    });
  });

  group('문제·추천', () {
    test('편마다 줄 수만큼, 최대 10, 보기 4개 중 정답 1', () {
      final a = _d('a', 'friends', 12), b = _d('b', 'life', 4);
      final qs = buildQuestions(a, limit: 10, pool: [b]);
      expect(qs.length, 10);
      for (final q in qs) {
        expect(q.choices.length, 4);
        expect(q.choices.toSet().length, 4);
        expect(q.choices[q.answer], '뜻a${q.turn}');
      }
      expect(buildQuestions(b, limit: 10, pool: [a]).length, 4);
    });
    test('시험 문제 수: 편당 최소 3, 전체 최대 30', () {
      expect(examPerDialogue(3), 10);
      expect(examPerDialogue(5), 6);
      expect(examPerDialogue(10), 3);
    });
    test('추천 = 안 한 편, 주제 겹치지 않게', () {
      final list = [_d('f1', 'friends', 2), _d('f2', 'friends', 2), _d('l1', 'life', 2), _d('w1', 'work', 2)];
      final r = recommend(list, {'l1'}, {}, 3);
      expect(r, ['f1', 'w1', 'f2']);
    });
  });

  testWidgets('시험 화면 — 고르고 결과까지', (t) async {
    final a = _d('a', 'friends', 5);
    final qs = buildQuestions(a, limit: 2);
    await t.pumpWidget(MaterialApp(home: CurriculumQuizScreen(title: 'T', questions: qs, mode: QuizMode.exam)));
    for (var i = 0; i < 2; i++) {
      await t.tap(find.text(qs[i].choices[qs[i].answer]));
      await t.pump();
      await t.tap(find.byType(FilledButton).last);
      await t.pump();
    }
    expect(find.textContaining('100'), findsOneWidget);
  });

  testWidgets('커리큘럼 화면: 레벨 → 추천으로 채우기, 폰 폭·300 칸에서 넘치지 않음', (t) async {
    SharedPreferences.setMockInitialValues({});
    // 앞 시험이 바꿔 둔 싱글턴 상태를 되돌림(진도 비움, 내용 = 앱 묶음 JSON)
    CurriculumService.instance.state = CurriculumState();
    CurriculumService.instance.content = json.decode(File('assets/curriculum_my.json').readAsStringSync()) as Map<String, dynamic>;
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(300, 900);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const CurriculumScreen()));
    for (var i = 0; i < 40 && find.text('회화 레벨을 골라요').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    expect(find.text('회화 레벨을 골라요'), findsOneWidget);
    await t.tap(find.text('1단계').first);
    for (var i = 0; i < 20 && find.text('추천으로 채우기').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    await t.tap(find.text('추천으로 채우기'));
    await t.pump();
    expect(find.text('5/5편으로 코스 시작'), findsOneWidget);
    for (final w in [300.0, 390.0, 744.0]) {
      t.view.physicalSize = Size(w, 900);
      await t.pump();
      expect(t.takeException(), isNull, reason: '폭 $w');
    }
  });
}
