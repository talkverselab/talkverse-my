import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 새 회화(n*)는 남자 학습자판(`id`)·여자 학습자판(`id_f`) 한 쌍 — 앱은 프로필 성별로 한 판만 보인다.
void main() {
  test('새 회화는 편마다 남녀판이 짝을 이루고 줄 수·뜻이 같은 자리에 있다', () {
    final files = Directory('assets/data/dialogues')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => RegExp(r'/n\d_\d\d(_f)?\.json$').hasMatch(f.path))
        .toList();
    final byId = {for (final f in files) (jsonDecode(f.readAsStringSync()) as Map)['id'] as String: f};
    final males = byId.keys.where((k) => !k.endsWith('_f')).toList();
    expect(males.length, 50);
    for (final id in males) {
      final m = jsonDecode(byId[id]!.readAsStringSync()) as Map;
      expect(byId.containsKey('${id}_f'), isTrue, reason: '$id 여자판 없음');
      final f = jsonDecode(byId['${id}_f']!.readAsStringSync()) as Map;
      expect(m['gender'], 'm');
      expect(f['gender'], 'f');
      expect((f['turns'] as List).length, (m['turns'] as List).length, reason: id);
      expect(f['free'], m['free'], reason: id);
      expect(byId['${id}_f']!.parent.path, byId[id]!.parent.path);
      for (final t in f['turns'] as List) {
        if (t['speaker'] != 'A') continue;
        final w = (t['my'] as String).split(' ');
        expect(w.any((x) => const ['ကျွန်တော်', 'ခင်ဗျာ', 'ခင်ဗျ'].contains(x)), isFalse, reason: '$id ${t['num']}');
      }
    }
  });
}
