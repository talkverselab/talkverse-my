import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 회화 폴더를 새로 만들고 pubspec.yaml 의 assets 에 안 적으면 그 편들이 앱에 조용히 빠진다(몽골어 R2/chat 30편, 2026-12-27).
void main() {
  test('회화 파일이 든 폴더는 모두 pubspec.yaml assets 에 적혀 있다', () {
    final listed = RegExp(r'^\s*-\s+(assets/\S+)', multiLine: true).allMatches(File('pubspec.yaml').readAsStringSync()).map((m) => m[1]!).toSet();
    final missing = <String>{};
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.json')) continue;
      final dir = '${f.parent.path.replaceAll(r'\', '/')}/';
      if (!listed.contains(dir) && !listed.contains(f.path)) missing.add(dir);
    }
    expect(missing, isEmpty);
  });
}
