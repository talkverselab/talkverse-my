import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'embed.dart';
import 'screens/start_screen.dart';

export 'embed.dart' show appDb, BurmeseUniverseApp;

/// 단독 앱(미얀마어유니버스). 초기화와 화면은 embed.dart — 통합 앱 Talkverse 도 같은 두 함수를 쓴다(2026-11-09).
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _setOrientations(); // 폰은 세로 고정, 태블릿·폴드 펼침(짧은 변 600 이상)은 회전 허용
  runApp(const StartScreen()); // 준비를 기다리는 동안 로고에 멈춰 보이지 않게 먼저 그린다(2026-12-25)
  try {
    await embedInit();
  } catch (e) {
    debugPrint('embedInit 실패: $e'); // 준비 중 오류가 나도 앱은 뜬다(외부 리뷰 12-13)
  }
  runApp(embedApp(onOrientation: _setOrientations));
}

bool? _wide;

/// 짧은 변 600 이상(아이패드·태블릿·폴드 펼침)이면 가로 회전 허용, 아니면 세로 고정.
/// 폴드를 접고 펼 때마다 builder 에서 다시 계산한다(일본어앱 main.dart 와 같음).
Future<void> _setOrientations([double? shortest]) async {
  shortest ??= () {
    final v = WidgetsBinding.instance.platformDispatcher.views.first;
    return v.physicalSize.shortestSide / v.devicePixelRatio;
  }();
  final wide = shortest >= 600;
  if (wide == _wide && shortest != 0) return;
  _wide = wide;
  await SystemChrome.setPreferredOrientations(wide ? DeviceOrientation.values : [DeviceOrientation.portraitUp]);
}
