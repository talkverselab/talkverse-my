// 토크버스 필수 회화 — 편 파일(서버 원고)의 series 로만 맨 위 줄에 오른다. 빼면 내려간다(12-14 TV_ESSENTIAL_ROLLOUT).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/services/dialogue_service.dart';

void main() {
  final files = Directory('assets/data/dialogues/R1').listSync(recursive: true).whereType<File>().where((f) => f.path.contains('/tv_0')).toList();

  test('tv_01~05 다섯 편, 모두 series 와 free', () {
    expect(files.length, 5);
    for (final f in files) {
      final j = json.decode(f.readAsStringSync()) as Map<String, dynamic>;
      expect(j['series'], '토크버스 필수 회화');
      expect(j['free'], isTrue);
      expect(Dialogue.fromJson(j)!.essential, isTrue);
    }
  });

  test('series 를 빼면 필수가 아니다', () {
    final j = json.decode(files.first.readAsStringSync()) as Map<String, dynamic>..remove('series');
    expect(Dialogue.fromJson(j)!.essential, isFalse);
    j['series'] = '  ';
    expect(Dialogue.fromJson(j)!.essential, isFalse);
  });
}
