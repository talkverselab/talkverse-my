// ContentSync 순수 함수 — 그림 버전 해시(키·v 집합이 같으면 같은 값, 하나라도 바뀌면 다른 값)와 키 분리.
import 'package:flutter_test/flutter_test.dart';

import 'package:burmese_universe/services/content_sync.dart';

void main() {
  test('versionHash — 순서 무관·결정적, 키나 v 가 바뀌면 다름', () {
    final a = ContentSync.versionHash({'my/512/1_a.webp': '0', 'scene/ep1/cut1_584.jpg': 'abc'});
    final b = ContentSync.versionHash({'scene/ep1/cut1_584.jpg': 'abc', 'my/512/1_a.webp': '0'});
    expect(a, b);
    expect(a.length, 16);
    expect(ContentSync.versionHash({'my/512/1_a.webp': '0', 'scene/ep1/cut1_584.jpg': 'abd'}), isNot(a));
    expect(ContentSync.versionHash({'my/512/1_a.webp': '0'}), isNot(a));
    expect(ContentSync.versionHash({}), ContentSync.versionHash({}));
  });

  test('splitKey — ?v= 분리, 없으면 0, 앞 슬래시 제거', () {
    expect(ContentSync.splitKey('scene/ep1/cut1_584.jpg?v=abc'), ('scene/ep1/cut1_584.jpg', 'abc'));
    expect(ContentSync.splitKey('th/512/29_thing.webp'), ('th/512/29_thing.webp', '0'));
    expect(ContentSync.splitKey('/ja/512/18_watashi.webp?v=9'), ('ja/512/18_watashi.webp', '9'));
  });

  test('매니페스트 주소는 미얀마어(my)', () {
    expect(ContentSync.wordsManifestUrl, 'https://auth.talkverse.uk/art/my/manifest');
    expect(ContentSync.sceneManifestUrl, 'https://auth.talkverse.uk/art/my/scene/manifest');
  });
}
