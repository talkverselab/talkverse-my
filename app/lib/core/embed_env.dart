import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:path_provider/path_provider.dart';

/// 통합 앱(Talkverse, com.talkverse.app) 안에 패키지로 들어갔는지 — `embedInit()` 이 정한다(2026-11-09, talkverse-app EMBED_GUIDE).
/// 단독 앱(미얀마어유니버스)에서는 false 이고 모든 동작이 예전과 같다.
bool get embedded => _embedded;
bool _embedded = false;

/// `embedInit()` 과 시험에서만 부른다.
void setEmbedded(bool v) => _embedded = v;

/// 이 언어 코드·저장 이름 접두(설정 키·기기 폴더·DB 파일). 다른 언어 패키지와 겹치지 않게.
const storeCode = 'my';
const storePrefix = '${storeCode}_';

/// pubspec `name` — 패키지로 들어가면 에셋이 `packages/<이 이름>/` 아래에 놓인다.
const packageName = 'burmese_universe';
const _pkgPrefix = 'packages/$packageName/';

/// 에셋 경로 — rootBundle·AssetManifest·오디오 에셋은 모두 이것을 거친다.
String assetPath(String p) => embedded && !p.startsWith('packages/') ? '$_pkgPrefix$p' : p;

/// AssetManifest 키 → 앱 기준 `assets/…`. 우리 패키지 접두는 떼고, 통합 앱에서 다른 패키지 에셋이면 null.
String? unpackAsset(String key) {
  if (key.startsWith(_pkgPrefix)) return key.substring(_pkgPrefix.length);
  return embedded ? null : key;
}

/// Drift DB 이름(파일 = 문서 폴더의 `<이름>.sqlite`). 옛 단독 앱 이름 `burmese_universe` 는 [migrateLegacyFiles] 가 옮긴다.
const dbName = '${storePrefix}burmese_universe';
const _legacyDbName = 'burmese_universe';

String? _dir;

@visibleForTesting
void resetDataDirCache() => _dir = null;

/// 이 언어 전용 기기 저장 폴더(Application Support/my).
Future<String> dataDir() async {
  if (_dir != null) return _dir!;
  final base = (await getApplicationSupportDirectory()).path;
  final d = Directory('$base/$storeCode');
  if (!d.existsSync()) d.createSync(recursive: true);
  return _dir = d.path;
}

/// 단독 앱만, 처음 한 번: 옛 위치의 DB 파일(문서 폴더 burmese_universe.sqlite*)과 그림 폴더(Application Support/art)를
/// 접두 붙은 새 위치로 옮긴다. 새 위치에 이미 있으면 건드리지 않는다. 통합 앱에서는 아무것도 안 한다.
Future<void> migrateLegacyFiles() async {
  if (embedded) return;
  try {
    final docs = (await getApplicationDocumentsDirectory()).path;
    for (final ext in const ['', '-wal', '-shm', '-journal']) {
      final old = File('$docs/$_legacyDbName.sqlite$ext'), neu = File('$docs/$dbName.sqlite$ext');
      if (old.existsSync() && !neu.existsSync()) await old.rename(neu.path);
    }
    final base = (await getApplicationSupportDirectory()).path;
    final art = Directory('$base/art'), artNew = Directory('${await dataDir()}/art');
    if (art.existsSync() && !artNew.existsSync()) await art.rename(artNew.path);
  } catch (e) {
    debugPrint('migrateLegacyFiles: $e');
  }
}
