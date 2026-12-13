// 미얀마 글자 문장은 공백을 빼고 글자 단위로 견준다(외부 리뷰 12-13).
import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/services/speak_match.dart';

void main() {
  test('띄어쓰기가 달라도 통과', () {
    expect(SpeakMatch.pass('မင်္ဂလာပါ ခင်ဗျာ။', 'မင်္ဂလာ ပါခင်ဗျာ'), isTrue);
    expect(SpeakMatch.pass('ကျေးဇူးတင်ပါတယ်', 'ကျေးဇူး တင် ပါ တယ်'), isTrue);
  });
  test('다른 문장은 떨어짐', () {
    expect(SpeakMatch.pass('ကျေးဇူးတင်ပါတယ်', 'မင်္ဂလာပါ'), isFalse);
    expect(SpeakMatch.pass('ကျေးဇူးတင်ပါတယ်', ''), isFalse);
  });
  test('라틴 글자는 그대로 단어 단위', () {
    expect(SpeakMatch.pass('hello there my friend', 'hello there my friend'), isTrue);
    expect(SpeakMatch.units('a b'), ['a', 'b']);
  });
}
