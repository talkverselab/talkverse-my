import 'dart:convert';
import 'dart:io';

import 'package:burmese_universe/screens/grammar_lesson_screen.dart';
import 'package:flutter_test/flutter_test.dart';

/// 문법 스텝 1~10 틀(사용자 지시 2026-11-23): 내용은 데이터(서버 원고 → 없으면 앱 묶음), 빈 스텝 숨김.
void main() {
  final bundled = {for (final f in Directory('assets/data/grammar').listSync().whereType<File>()) 'grammar/${f.uri.pathSegments.last}': f.readAsStringSync()};
  Future<String> Function(String) reader(Map<String, String> files) => (rel) async {
        final v = files[rel];
        if (v == null) throw Exception('없음 $rel');
        return v;
      };
  String lesson(String title, int patterns) => json.encode({
        'title': title,
        'patterns': [for (var i = 0; i < patterns; i++) {'id': 'p$i', 'examples': []}],
      });

  test('앱 묶음 steps.json = 스텝 1~15, 내용 있는 스텝만 보임', () async {
    final steps = (json.decode(bundled['grammar/steps.json']!) as Map)['steps'] as List;
    expect([for (final s in steps) s['step']], List.generate(15, (i) => i + 1));
    final ls = await GrammarLesson.loadAll(read: reader(bundled));
    expect(ls, isNotEmpty);
    expect(ls.first.number, 1);
    expect(ls.length, bundled.keys.where((k) => RegExp(r'lesson\d+\.json$').hasMatch(k)).length);
  });

  test('서버에 새 스텝 내용이 오면 나타나고, 서버 판이 묶음을 덮어씀 · 빈 스텝 숨김', () async {
    final server = {
      ...bundled,
      'grammar/lesson1.json': lesson('서버판 1', 2),
      'grammar/lesson3.json': lesson('새 스텝 3', 1),
      'grammar/lesson4.json': lesson('빈 스텝', 0),
    };
    final ls = await GrammarLesson.loadAll(read: reader(server));
    expect([for (final l in ls) l.number], [1, 3]);
    expect(ls.first.title, '서버판 1');
  });

  test('스텝 목록·제목·순서도 서버 파일에서', () async {
    final server = {
      'grammar/steps.json': json.encode({
        'steps': [
          {'step': 2, 'title': '둘', 'file': 'grammar/b.json'},
          {'step': 1, 'title': '하나', 'file': 'grammar/a.json'},
        ]
      }),
      'grammar/a.json': json.encode({'patterns': [{'id': 'x'}]}),
      'grammar/b.json': json.encode({'patterns': [{'id': 'y'}]}),
    };
    final ls = await GrammarLesson.loadAll(read: reader(server));
    expect([for (final l in ls) '${l.number}${l.title}'], ['2둘', '1하나']);
  });

  test('steps.json 이 없거나 깨져도 lesson1~10 으로', () async {
    final ls = await GrammarLesson.loadAll(read: reader({'grammar/steps.json': '{', 'grammar/lesson2.json': lesson('둘', 1)}));
    expect([for (final l in ls) l.number], [2]);
  });

  test('서버 목록에서 스텝이 빠지면 안 보임 · 더해지면 보임(15 넘어도)', () async {
    final steps = ((json.decode(bundled['grammar/steps.json']!) as Map)['steps'] as List).cast<Map>();
    final server = {
      ...bundled,
      'grammar/steps.json': json.encode({
        'steps': [
          for (final s in steps) if (s['step'] != 1) s,
          {'step': 16, 'title': '열여섯', 'file': 'grammar/lesson16.json'},
        ]
      }),
      'grammar/lesson16.json': lesson('열여섯', 1),
    };
    final ls = await GrammarLesson.loadAll(read: reader(server));
    expect(ls.map((l) => l.number), isNot(contains(1)));
    expect(ls.last.number, 16);
  });
}
