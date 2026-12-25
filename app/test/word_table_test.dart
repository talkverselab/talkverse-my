// 단어표 점검(uk 12-26): 겹친 낱말·뺀 낱말이 다시 들어오지 않고, 모든 낱말에 뜻·읽기·번역이 있는지.
import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:burmese_universe/services/art_service.dart';

/// 같은 글자인데 부호 순서만 다른 것(့ ် ↔ ် ့, ဥ+ီ ↔ ဦ)을 같게.
String same(String s) => s.replaceAll('\u103a\u1037', '\u1037\u103a').replaceAll('\u1025\u102e', '\u1026');

void main() {
  final rows = const CsvToListConverter(eol: '\n').convert(File('assets/data/freq/lang_es_top.csv').readAsStringSync()).skip(1).where((r) => r.length >= 9).toList();

  test('겹친 낱말이 없고 뺀 낱말이 없다', () {
    final words = [for (final r in rows) same('${r[1]}')];
    expect(words.toSet().length, words.length);
    for (final w in ['ချီး', 'ငတုံး', 'အရူး', 'အံ့သြ', 'တခုခု']) {
      expect(words, isNot(contains(same(w))));
    }
  });

  test('모든 낱말에 뜻과 라틴 읽기가 있고 뜻은 20개 언어에 번역돼 있다', () {
    final rd = json.decode(File('assets/data/freq/word_readings_my.json').readAsStringSync()) as Map;
    expect([for (final r in rows) if ('${rd[r[1]] ?? ''}'.isEmpty || RegExp('[가-힣]').hasMatch('${rd[r[1]]}')) r[1]], isEmpty);
    expect([for (final r in rows) if ('${r[4]}'.isEmpty) r[1]], isEmpty);
    final packs = Directory('assets/data/i18n').listSync().whereType<File>().where((f) => f.uri.pathSegments.last.startsWith('content_')).toList();
    expect(packs.length, 20);
    for (final f in packs) {
      final c = json.decode(f.readAsStringSync()) as Map, w = c['__w'] as Map;
      expect([for (final r in rows) if (c[r[4]] == null && w[r[4]] == null) r[4]], isEmpty, reason: f.path);
    }
  });

  test('철자를 바로잡은 낱말은 옛 철자로 올라 있는 그림을 쓴다', () async {
    ArtService.instance.setForTest('{"base":"https://x","items":[{"word":"တခုခု","key_512":"a.webp"}]}');
    expect(await ArtService.instance.urlFor('တစ်ခုခု'), 'https://x/a.webp');
  });
}
