import 'dart:convert';

import 'package:burmese_universe/services/art_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// 낱말 그림은 낱말이 정확히 맞을 때만 — 순위 번호가 같은 다른 낱말의 그림을 붙이지 않는다(uk 12-26).
void main() {
  test('그림이 없는 낱말에는 그림을 붙이지 않는다', () async {
    final art = ArtService.instance
      ..setForTest(json.encode({
        'base': 'https://x/art/',
        'items': [
          {'word': 'မုန့်ဟင်းခါး', 'rank': 1, 'key_512': 'm.webp'},
        ],
      }));
    expect(await art.urlFor('မုန့်ဟင်းခါး'), 'https://x/art/m.webp');
    expect(await art.urlFor('ကို'), isNull); // 낱말표 1위
    expect(art.urlForSync('ကို'), isNull);
    expect(await art.urlInText('ကို က'), isNull);
  });
}
