import 'package:burmese_universe/core/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppLangPrefs.debugSet(AppLang.values.first, const {}));

  test('화면 언어 29개 — 한국어 + 28개, 가르치는 말(my)은 없고 옛 zh 는 간체로', () {
    expect(AppLang.values.length, 29);
    expect({for (final l in AppLang.values) l.code}.length, 29);
    expect(AppLang.values.any((l) => l.code == 'my'), isFalse);
    expect(AppLang.values.skip(21).map((l) => l.code).toList(), ['zh-Hans', 'ru', 'tr', 'pl', 'hu', 'el', 'ar', 'fa']);
    expect(AppLang.values.where((l) => l.rtl).map((l) => l.code).toList(), ['ar', 'fa']);
    expect(AppLang.of('zh').code, 'zh-Hans');
    expect(AppLang.of('zh-Hant').code, 'zh-Hant');
    expect(AppLang.of('없는말').code, 'ko');
    expect(AppLang.of(null).code, 'ko');
  });

  test('찾는 차례 — 묶음 → 앱 안 사전 → 한국어, 자리표는 채운다', () {
    expect(tr('홈'), '홈');
    AppLangPrefs.debugSet(AppLang.of('fr'), const {'홈': 'Accueil', '{0}문장': '{0} phrases'});
    expect(tr('홈'), 'Accueil');
    expect(trf('{0}문장', [12]), '12 phrases');
    expect(tr('묶음에 없는 문구'), '묶음에 없는 문구');
    AppLangPrefs.debugSet(AppLang.of('en'), const {});
    expect(tr('홈') != '홈', isTrue); // 묶음이 비어도 앱 안 영어 사전
  });

  test('뜻풀이 — 번역이 있는 값만 바꾸고 미얀마어·독음·식별자 칸은 그대로', () {
    final j = {'id': '인사', 'title': '인사', 'lines': [{'my': 'မင်္ဂလာပါ', 'rd': '밍글라바', 'ko': '안녕하세요'}, {'ko': '번역 없는 줄'}]};
    expect(gloss(j), same(j)); // 한국어 — 그대로
    AppLangPrefs.debugSet(AppLang.of('en'), const {}, content: const {'인사': 'Greetings', '안녕하세요': 'Hello', '밍글라바': 'x'});
    final g = gloss(j);
    expect(g['id'], '인사');
    expect(g['title'], 'Greetings');
    final l = g['lines'] as List;
    expect((l[0] as Map)['ko'], 'Hello');
    expect((l[0] as Map)['rd'], ''); // 번역 언어에서는 한글 독음 숨김
    expect((l[0] as Map)['my'], 'မင်္ဂလာပါ');
    expect((l[1] as Map)['ko'], '번역 없는 줄');
    expect(trc('안녕하세요'), 'Hello');
  });
}
