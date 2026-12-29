import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/data/account.dart';

void main() {
  // 시험 환경의 http 는 늘 빈 400 답 — 목록을 못 받은 것과 같다
  testWidgets('로그인 방법 목록을 못 받아도 네 가지를 모두 눌러 볼 수 있다', (t) async {
    expect(await t.runAsync(Account.providers), ['apple', 'google', 'kakao', 'naver']);
  });
}
