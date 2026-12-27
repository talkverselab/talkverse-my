import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:burmese_universe/services/content_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 회화 음성도 기기에 받는다(크메르어·필리핀어앱에서 옮김, 12-27): 내 성별 판만, 성별을 바꾸면 그 판으로, 인터넷이 없어도 목록과 파일이 남는다.
class _Net extends HttpOverrides {
  bool down = false;
  final files = <String>[];
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client(this);
}

class _Client implements HttpClient {
  _Client(this.n);
  final _Net n;
  @override
  Duration? connectionTimeout;
  @override
  void close({bool force = false}) {}
  @override
  Future<HttpClientRequest> getUrl(Uri u) async {
    if (n.down) throw const SocketException('끊김');
    if (u.path.endsWith('/scene/manifest')) return _Req('', 404); // 장면 목록이 없어도 음성은 받는다
    if (u.path.endsWith('/audio/manifest')) {
      return _Req(json.encode({
        'items': [
          for (final t in [1, 2])
            for (final v in ['m', 'f']) {'episode': 'e1', 'turn': t, 'voice': v, 'key': 'audio/x/e1/${t}_$v.mp4?v=1', 'ms': 900, 'text': 'a$t'},
        ]
      }));
    }
    if (u.path.endsWith('/manifest')) return _Req('{"items":[]}');
    n.files.add(u.path.split('/').last);
    return _Req('x');
  }

  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Headers implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Req implements HttpClientRequest {
  _Req(this.body, [this.code = 200]);
  final String body;
  final int code;
  @override
  final HttpHeaders headers = _Headers();
  @override
  Future<HttpClientResponse> close() async => _Res(body, code);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Res extends StreamView<List<int>> implements HttpClientResponse {
  _Res(String b, this.statusCode) : super(Stream.value(utf8.encode(b)));
  @override
  final int statusCode;
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('내 성별 판만 받고, 인터넷이 없어도 목록과 파일이 남는다', () async {
    final dir = Directory.systemTemp.createTempSync('audio');
    addTearDown(() => dir.deleteSync(recursive: true));
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    final net = _Net();
    HttpOverrides.global = net;
    addTearDown(() => HttpOverrides.global = null);
    final sync = ContentSync.instance;
    File? file(String v) => sync.localFile('${sync.base}/${sync.audioIndex['e1']![1]![v]!.key}');

    expect(await sync.init(female: false), isTrue);
    expect(sync.estimate, (pics: 0, audio: 2, mb: 1));
    expect(net.files, isEmpty, reason: '누르기 전에는 받지 않는다');
    await sync.download();
    expect(net.files.toSet(), {'1_m.mp4', '2_m.mp4'});
    expect(file('m'), isNotNull);
    expect(file('f'), isNull);
    expect(await sync.init(), isFalse, reason: '다 받았으면 묻지 않는다');

    sync.setVoice(true);
    expect(sync.estimate.audio, 2, reason: '성별을 바꾸면 그 판을 받는다');
    sync.setVoice(false);
    expect(sync.estimate.audio, 0);

    // 인터넷 없이 다시 켠 것처럼
    net.down = true;
    sync.audioIndex = {};
    expect(await sync.init(), isFalse);
    await sync.ensureAudio();
    expect(sync.audioIndex['e1']![2]!['m']!.text, 'a2');
    expect(file('m'), isNotNull);
  });
}
