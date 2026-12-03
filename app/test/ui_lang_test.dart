import 'package:burmese_universe/core/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppLangPrefs.debugSet(AppLang.values.first, const {}));

  test('화면 언어 21개 — 한국어 + 20개, 가르치는 말(my)은 없고 옛 zh 는 번체로', () {
    expect(AppLang.values.length, 21);
    expect({for (final l in AppLang.values) l.code}.length, 21);
    expect(AppLang.values.any((l) => l.code == 'my'), isFalse);
    expect(AppLang.of('zh').code, 'zh-Hant');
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
}
