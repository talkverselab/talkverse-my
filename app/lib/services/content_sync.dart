import '../core/embed_env.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import '../core/prefs.dart';

/// 그림(장면 컷·단어 그림) 기기 내려받기 + 버전 관리 — 일본어앱 `content_sync.dart`(2026-11-04)를 미얀마어(`art/my`)로 옮김.
///
/// - 시작 때 매니페스트 둘(단어 그림 `/art/my/manifest`, 장면 컷 `/art/my/scene/manifest`)을 받아
///   기기에 맞는 크기(폰 584·512, 태블릿 1168·512)의 파일 목록을 만들고, 그 목록의 키·`?v=` 해시로 **그림 버전**을 계산한다.
///   장면 컷 매니페스트는 아직 비어 있거나(count 0) 없을 수 있다(404) — 그때는 단어 그림만으로 진행한다.
/// - 저장된 버전과 다르면(처음 설치 포함) 로딩 화면(`SyncScreen`)에서 바뀐 파일만 내려받는다(같은 키·`?v=` 는 건너뜀).
///   「나중에」를 누르면 받지 않고, 같은 버전이면 켤 때 다시 묻지 않는다(12-25). 이어 받기 = 프로필 → 설정 → 「학습 자료 내려받기」.
///   아직 없는 그림은 네트워크로 바로 보인다.
/// - 회화 음성(`/art/my/audio/manifest`)도 같은 목록·버전에 들어가 같은 폴더에 받는다(12-27). 목록은 `art/audio.json` 에 남겨 인터넷 없이도 재생한다.
/// - 파일은 앱 지원 폴더 `art/<키>` 에 두고, 색인 `art/index.json`(키 → v) 으로 관리한다.
/// - 그림을 그리는 쪽은 `artProvider(url)` 로 — 기기에 있으면 파일, 없으면 네트워크.
/// - 회화·단어 DB 버전은 번들 `assets/data/version.json` 의 `db` 번호(SeedLoader 가 비교).
/// 회화 음성 한 줄 = 편·턴·판(m 남 / f 여). key 는 `?v=` 포함, text = 그 녹음이 읽는 글(지금 대사와 같을 때만 쓴다).
class AudioLine {
  final String key, text;
  final int ms;
  const AudioLine(this.key, this.ms, this.text);
}

class SyncProgress {
  final String phase; // idle | manifest | download | done | offline
  final int done, total;
  final bool running;
  const SyncProgress(this.phase, this.done, this.total, this.running);
  double get ratio => total == 0 ? 0 : done / total;
}

class ContentSync {
  ContentSync._();
  static final ContentSync instance = ContentSync._();

  static const lang = 'my';
  static const wordsManifestUrl = 'https://auth.talkverse.uk/art/$lang/manifest';
  static const sceneManifestUrl = 'https://auth.talkverse.uk/art/$lang/scene/manifest';
  static const audioManifestUrl = 'https://auth.talkverse.uk/art/$lang/audio/manifest';
  static const _ua = 'talkverse-$lang/0.1';
  static const _prefVersion = 'art_version_v1';
  static const _prefLater = 'art_later_v1'; // 「나중에」를 고른 그림 버전
  static const _prefScene = 'art_scene_manifest_v1';
  static const _concurrency = 6;

  final ValueNotifier<SyncProgress> progress = ValueNotifier(const SyncProgress('idle', 0, 0, false));
  Directory? _dir;
  final Map<String, String> _index = {}; // 키(?v 뺀 것) → v
  final Map<String, String> _wanted = {}; // 키 → v (이번 버전 목록)
  String _base = 'https://auth.talkverse.uk/art';
  String? _wantedVersion;
  bool _large = false;
  bool _female = false;
  Map<String, Map<int, Map<String, AudioLine>>> audioIndex = {}; // 편id → {턴 → {m·f → 음성}} — DialogueAudio 가 본다
  bool _cancel = false;
  HttpClient? _client; // 받는 중인 연결 — 멈출 때 끊는다
  Map<String, Map<int, String>> sceneIndex = {}; // 편id → {컷 → 키(?v 포함)} — ArtService 가 네트워크 전에 본다
  String get base => _base;
  String? get wantedVersion => _wantedVersion;

  /// 시작 때 한 번. 색인을 읽고 매니페스트를 받아 "받을 게 있는지"를 돌려준다(오프라인이면 false).
  /// 이미 하는 중이면 그것을 함께 기다린다(켤 때 5초를 넘겨 뒤에서 돌고 있는데 설정에서 열 때).
  Future<bool> init({bool large = false, bool? female}) {
    _large = large;
    if (female != null) _female = female;
    return _initing ??= _init().whenComplete(() => _initing = null);
  }

  Future<bool>? _initing;

  Future<bool> _init() async {
    try {
      _dir = Directory('${await dataDir()}/art'); // Application Support/my/art — 통합 앱에서 다른 언어 그림 폴더와 분리(2026-11-09)
      if (!await _dir!.exists()) await _dir!.create(recursive: true);
      final f = File('${_dir!.path}/index.json');
      if (await f.exists()) _index.addAll((json.decode(await f.readAsString()) as Map).cast<String, String>());
    } catch (e) {
      debugPrint('ContentSync: 색인 읽기 실패 $e');
    }
    final prefs = await Prefs.getInstance();
    // 저장된 장면 매니페스트가 있으면 먼저 색인으로(오프라인 대비)
    final cachedScene = prefs.getString(_prefScene);
    if (cachedScene != null) _applyScene(cachedScene);
    progress.value = const SyncProgress('manifest', 0, 0, true);
    final ok = await _fetchManifests(prefs);
    if (!ok) {
      progress.value = const SyncProgress('offline', 0, 0, false);
      return false;
    }
    final stored = prefs.getString(_prefVersion);
    final need = missing > 0 && stored != _wantedVersion;
    progress.value = SyncProgress(need ? 'download' : 'done', _wanted.length - missing, _wanted.length, false);
    if (!need && stored != _wantedVersion) await prefs.setString(_prefVersion, _wantedVersion!);
    return need && prefs.getString(_prefLater) != _wantedVersion;
  }

  /// 그림 목록을 받아 두었는가(없으면 몇 장인지 모른다).
  bool get listed => _wantedVersion != null;

  Iterable<String> get _todo => [for (final e in _wanted.entries) if (_index[e.key] != e.value) e.key];

  /// 아직 받지 않은 그림 수.
  int get missing => _todo.length;

  /// 켤 때 목록을 못 받았으면 다시 받는다. 받았으면 true.
  Future<bool> ensureListed() async {
    if (!listed) await init(large: _large);
    return listed;
  }

  /// 「나중에」 — 받기를 멈추고, 이 그림 버전은 켤 때 다시 묻지 않는다.
  Future<void> later() async {
    cancel();
    final v = _wantedVersion;
    if (v != null) await (await Prefs.getInstance()).setString(_prefLater, v);
  }

  Future<bool> _fetchManifests(Prefs prefs) async {
    try {
      final audio = _get(audioManifestUrl).then<String?>((v) => v, onError: (Object _) => null); // 셋을 함께 받는다. 음성 목록은 실패해도 그림은 계속
      final (w, sc) = await (_get(wordsManifestUrl), _get(sceneManifestUrl)).wait;
      if (w == null) return false; // 단어 그림 목록이 없으면 오프라인으로 본다
      // 장면 컷 목록을 못 받으면(404·서버 잠깐 멈춤) 저장해 둔 것, 그것도 없으면 빈 목록으로 계속
      final s = sc ?? prefs.getString(_prefScene) ?? '{"items":[]}';
      _wanted.clear();
      final wj = json.decode(w) as Map<String, dynamic>;
      _base = (wj['base'] as String? ?? _base).replaceAll(RegExp(r'/$'), '');
      for (final it in (wj['items'] as List? ?? const [])) {
        final k = (it as Map)['key_512'] as String?;
        if (k != null) _put(k);
      }
      _applyScene(s);
      await prefs.setString(_prefScene, s);
      await _useAudio(await audio);
      _wantedVersion = versionHash(_wanted);
      return true;
    } catch (e) {
      debugPrint('ContentSync: 매니페스트 실패 $e');
      return false;
    }
  }

  /// 이번 버전 목록(키 → v) 의 해시 — 키·v 가 하나라도 바뀌면 다른 값(순서 무관). 순수 함수(테스트용 공개).
  static String versionHash(Map<String, String> wanted) {
    final keys = wanted.entries.map((e) => '${e.key}@${e.value}').toList()..sort();
    return sha1.convert(utf8.encode(keys.join('\n'))).toString().substring(0, 16);
  }

  /// `scene/ep1/cut1_584.jpg?v=abc` → (`scene/ep1/cut1_584.jpg`, `abc`). `?v=` 가 없으면 v = '0'.
  static (String, String) splitKey(String keyWithV) {
    final i = keyWithV.indexOf('?v=');
    final key = (i < 0 ? keyWithV : keyWithV.substring(0, i)).replaceFirst(RegExp(r'^/'), '');
    final v = i < 0 ? '0' : keyWithV.substring(i + 3);
    return (key, v);
  }

  void _applyScene(String body) {
    try {
      final sj = json.decode(body) as Map<String, dynamic>;
      final b = sj['base'] as String?;
      if (b != null && b.isNotEmpty) _base = b.replaceAll(RegExp(r'/$'), '');
      final idx = <String, Map<int, String>>{};
      for (final it in (sj['items'] as List? ?? const [])) {
        final m = it as Map<String, dynamic>;
        final k = (_large ? m['key_1168'] : m['key_584']) as String? ?? m['key_1168'] as String?;
        final ep = m['episode'] as String?;
        final cut = m['cut'];
        if (k == null || ep == null || cut is! int) continue;
        idx.putIfAbsent(ep, () => {})[cut] = k;
        _put(k);
      }
      sceneIndex = idx;
    } catch (e) {
      debugPrint('ContentSync: 장면 매니페스트 해석 실패 $e');
    }
  }

  // ── 회화 음성(크메르어·필리핀어앱에서 옮김, 2026-12-27) — 학습자 성별 판만 받아 두고, 다른 판·아직 없는 것은 주소로 바로 재생한다.

  File? get _audioFile => _dir == null ? null : File('${_dir!.path}/audio.json');

  bool _applyAudio(String body) {
    try {
      final idx = <String, Map<int, Map<String, AudioLine>>>{};
      for (final it in ((json.decode(body) as Map)['items'] as List? ?? const [])) {
        final m = it as Map;
        final ep = m['episode'], turn = m['turn'], voice = m['voice'], key = m['key'];
        if (ep is! String || turn is! int || voice is! String || key is! String) continue;
        idx.putIfAbsent(ep, () => {}).putIfAbsent(turn, () => {})[voice] = AudioLine(key, (m['ms'] as num?)?.toInt() ?? 4000, (m['text'] as String?) ?? '');
      }
      audioIndex = idx;
      _wantAudio();
      return true;
    } catch (e) {
      debugPrint('ContentSync: 음성 목록 해석 실패 $e');
      return false;
    }
  }

  /// 받을 목록의 음성 몫을 지금 성별 판으로 다시 채운다.
  void _wantAudio() {
    _wanted.removeWhere((k, _) => k.startsWith('audio/'));
    final mine = _female ? 'f' : 'm';
    for (final turns in audioIndex.values) {
      for (final v in turns.values) {
        final l = v[mine];
        if (l != null) _put(l.key);
      }
    }
  }

  /// 새로 받은 목록([fresh])을 쓰고 저장한다. 못 받았으면 저장해 둔 것.
  Future<void> _useAudio(String? fresh) async {
    final f = _audioFile;
    try {
      if (fresh != null && _applyAudio(fresh)) {
        if (f == null) return;
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(fresh, flush: true);
        await tmp.rename(f.path);
      } else if (audioIndex.isNotEmpty) {
        _wantAudio();
      } else if (f != null && await f.exists()) {
        _applyAudio(await f.readAsString());
      }
    } catch (e) {
      debugPrint('ContentSync: 음성 목록 저장 실패 $e');
    }
  }

  /// 재생할 때 — 음성 목록이 아직 없으면 저장해 둔 것, 그것도 없으면 받는다(켤 때 받는 중이면 그것을 기다린다).
  Future<void> ensureAudio() => audioIndex.isNotEmpty ? Future.value() : (_audioing ??= _loadAudio().whenComplete(() => _audioing = null));
  Future<void>? _audioing;
  Future<void> _loadAudio() async {
    await _useAudio(null); // 저장해 둔 목록이 있으면 바로 쓴다 — 연결이 막힌 곳에서 서버를 기다리지 않게
    if (audioIndex.isEmpty) await _initing;
    if (audioIndex.isNotEmpty) return _relist();
    String? a;
    try {
      a = await _get(audioManifestUrl);
    } catch (_) {}
    await _useAudio(a);
    _relist();
  }

  /// 학습자 성별이 바뀌었다 — 받을 음성도 그 판으로.
  void setVoice(bool female) {
    if (_female == female) return;
    _female = female;
    _wantAudio();
    _relist();
  }

  /// 받을 목록이 바뀐 뒤 버전과 설정 줄을 맞춘다.
  void _relist() {
    if (!listed) return;
    _wantedVersion = versionHash(_wanted);
    if (_running != null) return; // 받는 중이면 끝날 때 다시 센다
    final n = missing;
    progress.value = SyncProgress(n > 0 ? 'download' : 'done', _wanted.length - n, _wanted.length, false);
  }

  void _put(String keyWithV) {
    final (key, v) = splitKey(keyWithV);
    _wanted[key] = v;
  }

  /// 모자란 파일을 내려받는다(여러 번 불러도 한 번만 돈다). 끝나면 버전을 저장.
  Future<void>? _running;
  /// 이번 실행에서 첫 내려받기를 마쳤는지 — 언어를 바꿔 앱 루트가 다시 그려져도 내려받기 화면을 또 띄우지 않게.
  bool downloaded = false;
  Future<void> download() async {
    final r = _running;
    if (r != null) {
      if (!_cancel) return r;
      final stops = _stops;
      await r; // 멈추는 중인 옛 작업에 붙지 않고, 정리된 뒤 새로 받는다
      if (stops != _stops) return; // 기다리는 사이 또 그만뒀다
    }
    await (_running ??= _download().whenComplete(() {
      _running = null;
      downloaded = true;
    }));
  }

  Future<void> _download() async {
    _cancel = false;
    if (_dir == null) return;
    final todo = _wanted.entries.where((e) => _index[e.key] != e.value).toList();
    var done = _wanted.length - todo.length;
    progress.value = SyncProgress('download', done, _wanted.length, true);
    final q = List.of(todo);
    var since = 0;
    final client = _client = HttpClient()..connectionTimeout = const Duration(seconds: 10); // 파일마다 새로 연결하지 않는다
    Future<void> worker() async {
      while (q.isNotEmpty && !_cancel) {
        final e = q.removeAt(0);
        final ok = await _fetchFile(client, e.key, e.value);
        if (_cancel && !ok) break;
        if (ok) {
          _index[e.key] = e.value;
          since++;
        }
        done++;
        progress.value = SyncProgress('download', done, _wanted.length, true);
        if (since >= 20) {
          since = 0;
          await _saveIndex();
        }
      }
    }
    try {
      await Future.wait([for (var i = 0; i < _concurrency; i++) worker()]);
    } finally {
      client.close(force: true);
      _client = null;
    }
    await _saveIndex();
    final left = missing;
    if (left == 0 && _wantedVersion != null) {
      (await Prefs.getInstance()).setString(_prefVersion, _wantedVersion!);
    }
    progress.value = SyncProgress(left == 0 ? 'done' : 'download', _wanted.length - left, _wanted.length, false);
  }

  int _stops = 0;
  /// 멈춘다 — 받던 파일도 바로 끊는다(몽골어앱에서 옮김, 12-27). 다 받은 것은 남아 이어 받는다.
  void cancel() {
    _cancel = true;
    _stops++;
    _client?.close(force: true);
  }

  Future<bool> _fetchFile(HttpClient client, String key, String v) async {
    try {
      final f = File('${_dir!.path}/$key');
      await f.parent.create(recursive: true);
      final req = await client.getUrl(Uri.parse('$_base/$key${v == '0' ? '' : '?v=$v'}'));
      req.headers.set(HttpHeaders.userAgentHeader, _ua);
      final res = await req.close().timeout(const Duration(seconds: 40));
      if (res.statusCode != 200) {
        await res.drain<void>();
        return false;
      }
      final tmp = File('${f.path}.part');
      final sink = tmp.openWrite();
      await res.pipe(sink).timeout(const Duration(seconds: 60)); // 받다가 끊긴 채 멈춰 있지 않게
      await tmp.rename(f.path);
      return true;
    } catch (e) {
      if (!_cancel) debugPrint('ContentSync: 받기 실패 $key $e');
      return false;
    }
  }

  Future<void> _saveIndex() async {
    try {
      await File('${_dir!.path}/index.json').writeAsString(json.encode(_index), flush: true);
    } catch (_) {}
  }

  /// 그림 주소(또는 키) → 기기 파일이 있으면 FileImage, 없으면 NetworkImage.
  ImageProvider provider(String url) {
    final f = localFile(url);
    return f != null ? FileImage(f) : NetworkImage(url);
  }

  File? localFile(String url) {
    if (_dir == null) return null;
    var key = url;
    if (key.startsWith(_base)) key = key.substring(_base.length);
    final (k, v) = splitKey(key);
    if (_index[k] != v) return null;
    final f = File('${_dir!.path}/$k');
    return f.existsSync() ? f : null;
  }

  Future<String?> _get(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, _ua);
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
    } finally {
      client.close(force: true);
    }
  }

  /// 앞으로 받을 그림 수·음성 수·대략 크기(MB) — 묻는 화면과 설정 줄에 보인다.
  /// 평균 크기는 서버 파일을 재서 정함: 단어 그림 18KB, 장면 컷 폰 47KB·태블릿 254KB(12-25), 회화 음성 22KB(12-27, 160개).
  ({int pics, int audio, int mb}) get estimate {
    var cuts = 0, words = 0, audio = 0;
    for (final e in _wanted.entries) {
      if (_index[e.key] == e.value) continue;
      if (e.key.startsWith('audio/')) {
        audio++;
      } else if (e.key.startsWith('scene/')) {
        cuts++;
      } else {
        words++;
      }
    }
    final kb = cuts * (_large ? 254 : 47) + words * 18 + audio * 22;
    return (pics: cuts + words, audio: audio, mb: (kb / 1024).ceil());
  }
}

/// 그림 주소 → 기기 파일 우선 ImageProvider(모든 그림 자리에서 `Image(image: artProvider(url))` 로 쓴다).
ImageProvider artProvider(String url) => ContentSync.instance.provider(url);
