// 낱말 뜻 번역(uk 12-26): 모든 화면 언어에서 화면에 나올 글자 = 낱말 뜻 번역. 화면 문구 번역이 끼어들거나(회사 → Office) 옮긴 글자를 또 찾지(main → principal) 않는지.
import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:burmese_universe/core/l10n.dart';

Map<String, String> strs(Map m) => {for (final e in m.entries) if (e.value is String) '${e.key}': '${e.value}'};

void main() {
  tearDown(() => AppLangPrefs.debugSet(AppLang.values.first, const {}));

  final words = <String>{
    for (final r in const CsvToListConverter(eol: '\n').convert(File('assets/data/freq/lang_es_top.csv').readAsStringSync()).skip(1)) if (r.length >= 9) '${r[4]}',
    for (final w in (json.decode(File('assets/data/words_my.json').readAsStringSync())['words'] as List)) if ('${w[2]}'.isNotEmpty) '${w[2]}',
  };
  // 회화 낱말 칩의 「이 문장에서의 뜻」(lemmas 넷째 칸)
  final senses = <String>{};
  void turns(dynamic o) {
    if (o is List) o.forEach(turns);
    if (o is Map) {
      for (final l in (o['lemmas'] as List? ?? const [])) {
        if (l is List && l.length > 3) senses.add('${l[3]}');
      }
      o.values.forEach(turns);
    }
  }

  for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
    turns(json.decode(f.readAsStringSync()));
  }
  words.addAll(senses);
  // 낱말 카드·주제별·외국어 단어·성조연습 자료의 뜻(gloss() 로 옮기는 것)
  final listed = <String>{};
  void walk(dynamic o) {
    if (o is List) o.forEach(walk);
    if (o is Map) {
      if (o['ko'] is String && (o['my'] ?? o['tx'] ?? o['word']) is String && RegExp('[가-힣]').hasMatch('${o['ko']}')) listed.add('${o['ko']}'); // 숫자 뜻은 옮길 것이 없다
      o.values.forEach(walk);
    }
  }

  for (final f in [...Directory('assets/data/vocab').listSync().whereType<File>().where((f) => f.path.endsWith('.json')), File('assets/data/tone_drill.json'), File('assets/data/freq/conv_words_my.json')]) {
    walk(json.decode(f.readAsStringSync()));
  }

  test('자료가 읽힌다', () {
    expect(words.length, greaterThan(1400));
    expect(listed.length, greaterThan(100));
    expect(senses.length, greaterThan(100));
  });

  for (final f in Directory('assets/data/i18n').listSync().whereType<File>().where((f) => f.uri.pathSegments.last.startsWith('content_'))) {
    final code = f.uri.pathSegments.last.replaceAll('content_', '').replaceAll('.json', '');
    test('$code — 낱말 뜻은 낱말 뜻 번역 그대로, 두 번 옮기지 않는다', () {
      final j = json.decode(f.readAsStringSync()) as Map;
      final content = strs(j), w = strs(j['__w'] as Map);
      final ui = strs(json.decode(File('assets/data/i18n/$code.json').readAsStringSync())['s'] as Map);
      AppLangPrefs.debugSet(AppLang.of(code), ui, content: content, words: w);
      final keys = {...content.keys, ...w.keys, ...ui.keys};
      for (final k in words) {
        expect(w[k] ?? content[k], isNotNull, reason: k);
        expect(trw(k), w[k] ?? content[k], reason: k);
      }
      for (final k in listed) {
        expect((gloss({'ko': k}))['ko'], content[k], reason: k);
      }
      // 옮긴 글자가 다시 열쇠가 되면 두 번 찾았을 때 다른 뜻이 나온다
      expect([for (final v in [...content.values, ...w.values, ...ui.values]) if (keys.contains(v)) v], isEmpty);
    });
  }
}
