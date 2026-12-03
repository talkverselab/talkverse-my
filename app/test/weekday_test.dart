import 'package:burmese_universe/core/l10n.dart';
import 'package:burmese_universe/widgets/achievement_desk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('요일 띠는 화면 언어마다 7개 이름이 있고 한국어 밖에서는 한글이 없다', () {
    for (final l in AppLang.values) {
      final n = weekdayNames(l.code);
      expect(n.length, 7, reason: l.code);
      if (l.code != 'ko') expect(n.join().contains(RegExp('[가-힣]')), isFalse, reason: l.code);
    }
  });
}
