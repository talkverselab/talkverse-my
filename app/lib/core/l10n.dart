import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../services/script_sync.dart';
import 'prefs.dart';

import 'l10n_dict.dart';

/// 화면 언어(설명 언어) — 출시 43개국에서 쓰는 말 21개(사용자 2026-12-03, 베트남어 앱 기준). 원문은 한국어.
/// 화면 문구(메뉴·버튼·안내)만 바뀐다. 처음 로그인할 때 고르고 프로필에서 바꾼다.
/// 번역 = 묶음 `assets/data/i18n/<코드>.json`(한국어 문구 → 그 언어 문구, 서버 원고로도 받아 빌드 없이 고침) → 없으면 앱 안 사전(en·ja·zh) → 한국어.
/// 이 앱이 가르치는 말(미얀마어)은 뺐다.
class AppLang {
  final String code, label, ko;
  const AppLang(this.code, this.label, this.ko);
  String get name => code;

  static const values = <AppLang>[
    AppLang('ko', '한국어', '한국어'),
    AppLang('en', 'English', '영어'),
    AppLang('ja', '日本語', '일본어'),
    AppLang('zh-Hant', '繁體中文', '중국어 번체'),
    AppLang('th', 'ไทย', '태국어'),
    AppLang('vi', 'Tiếng Việt', '베트남어'),
    AppLang('id', 'Bahasa Indonesia', '인도네시아어'),
    AppLang('ms', 'Bahasa Melayu', '말레이어'),
    AppLang('fil', 'Filipino', '필리핀어'),
    AppLang('km', 'ខ្មែរ', '크메르어'),
    AppLang('lo', 'ລາວ', '라오어'),
    AppLang('hi', 'हिन्दी', '힌디어'),
    AppLang('uz', 'Oʻzbekcha', '우즈베크어'),
    AppLang('kk', 'Қазақша', '카자흐어'),
    AppLang('mn', 'Монгол', '몽골어'),
    AppLang('es', 'Español', '스페인어'),
    AppLang('pt', 'Português', '포르투갈어'),
    AppLang('de', 'Deutsch', '독일어'),
    AppLang('fr', 'Français', '프랑스어'),
    AppLang('it', 'Italiano', '이탈리아어'),
    AppLang('nl', 'Nederlands', '네덜란드어'),
  ];

  /// 저장된 코드 → 언어(옛 `zh` 는 번체로). 모르는 값은 한국어.
  static AppLang of(String? code) {
    final c = code == 'zh' ? 'zh-Hant' : code;
    return values.firstWhere((l) => l.code == c, orElse: () => values.first);
  }

  @override
  String toString() => code;
}

/// 화면 언어 전역 설정. 바꾸면 앱 루트가 통째로 다시 그려진다.
class AppLangPrefs {
  AppLangPrefs._();

  static const _key = 'app_lang';
  static final ValueNotifier<AppLang> lang = ValueNotifier<AppLang>(AppLang.values.first);

  /// 사용자가 한 번이라도 골랐는가(처음 로그인 때 고르기 화면을 띄울지).
  static bool chosen = false;
  static Map<String, String> _bundle = const {};
  static Map<String, String> _words = const {}; // 낱말 뜻(절벽 단어 목록) — 뜻풀이 묶음의 `__w` 칸. 독음과 글자가 같은 뜻(「때」「신」)이 섞이지 않게 따로 둔다
  static Map<String, String> _content = const {}; // 학습 자료 뜻풀이(한국어 → 그 언어) — `i18n/content_<코드>.json`, 없으면 한국어 그대로

  /// 화면 언어가 바뀌었을 때 뜻풀이를 다시 읽어야 하는 곳(회화·L0·언어감각…)이 걸어 둔다.
  static final List<void Function()> onContentChange = [];

  static bool get isKo => lang.value.code == 'ko';
  static bool get isEn => lang.value.code == 'en';

  static Future<void> load() async {
    final p = await Prefs.getInstance();
    final v = p.getString(_key);
    chosen = v != null;
    final l = v != null ? AppLang.of(v) : deviceDefault(); // 처음 켤 때 = 기기 언어를 미리 골라 둔다(uk 12-08 첫 실행 통일)
    _target = l;
    await _loadBundle(l);
    lang.value = l;
  }

  /// 기기 언어에 맞는 화면 언어 — 목록에 없으면 영어, 한국어 기기는 한국어. 중국어는 번체 하나뿐이라 번체로.
  static AppLang deviceDefault() {
    final c = PlatformDispatcher.instance.locale.languageCode.toLowerCase();
    final code = switch (c) { 'zh' => 'zh-Hant', 'tl' => 'fil', 'in' => 'id', 'nb' || 'no' => 'en', _ => c };
    return AppLang.values.firstWhere((l) => l.code == code, orElse: () => AppLang.of('en'));
  }

  static Future<void> set(AppLang l) async {
    _target = l;
    await _loadBundle(l);
    chosen = true;
    lang.value = l;
    final p = await Prefs.getInstance();
    await p.setString(_key, l.code);
  }

  /// 서버 원고가 바뀌었을 때 — 지금 언어의 묶음을 다시 읽는다.
  static Future<void> reload() => _loadBundle(_target ?? lang.value);
  static AppLang? _target; // 고르는 중이면 새 언어
  static int _seq = 0; // 겹쳐 읽으면 마지막 것만 쓴다

  static Future<void> _loadBundle(AppLang l) async {
    // 다 읽은 뒤 한 번에 바꾼다 — 화면이 떠 있는 동안 다시 읽어도 한국어가 비치지 않게
    final seq = ++_seq;
    var bundle = const <String, String>{}, content = const <String, String>{}, words = const <String, String>{};
    if (l.code == 'ko') {
      _bundle = bundle;
      _content = content;
      _words = words;
      _fire();
      return;
    }
    try {
      final j = json.decode(await ScriptSync.instance.load('i18n/${l.code}.json')) as Map<String, dynamic>;
      bundle = {for (final e in ((j['s'] as Map?) ?? const {}).entries) if (e.value is String && (e.value as String).isNotEmpty) e.key as String: e.value as String};
    } catch (_) {
      // 묶음이 아직 없는 언어 — 앱 안 사전이나 한국어로
    }
    try {
      // 뜻풀이 묶음이 아직 없는 언어는 영어 뜻풀이로(베트남어 앱 기준)
      for (final c in {l.code, 'en'}) {
        try {
          final j = json.decode(await ScriptSync.instance.load('i18n/content_$c.json')) as Map<String, dynamic>;
          content = {for (final e in j.entries) if (e.value is String && (e.value as String).isNotEmpty) e.key: e.value as String};
          words = {for (final e in ((j['__w'] as Map?) ?? const {}).entries) if (e.value is String && (e.value as String).isNotEmpty) e.key as String: e.value as String};
          if (content.isNotEmpty) break;
        } catch (_) {}
      }
    } catch (_) {}
    if (seq != _seq) return;
    _bundle = bundle;
    _content = content;
    _words = words;
    _fire(); // 뜻풀이·독음 표시가 화면 언어를 따라가므로 언어가 바뀌면 늘 다시 읽게 한다
  }

  static void _fire() {
    for (final f in onContentChange) {
      f();
    }
  }

  /// 시험용 — 묶음을 직접 넣는다.
  @visibleForTesting
  static void debugSet(AppLang l, Map<String, String> bundle, {Map<String, String> content = const {}, Map<String, String> words = const {}}) {
    _bundle = bundle;
    _content = content;
    _words = words;
    lang.value = l;
  }
}

Map<String, String>? _dictFor(AppLang l) => switch (l.code) {
      'en' => kDictEn,
      'ja' => kDictJa,
      'zh-Hant' => kDictZh,
      _ => null,
    };

/// 학습 자료 뜻풀이 한 줄 — 번역이 있으면 그것, 없으면 한국어 그대로.
String trc(String ko) => AppLangPrefs._content[ko] ?? ko;

/// 낱말 뜻 한 줄(절벽 단어 목록·낱말 카드·낱말 칩) — 낱말 뜻 묶음 → 뜻풀이 묶음 → 한국어 그대로.
String trw(String ko) => AppLangPrefs.isKo ? ko : (AppLangPrefs._words[ko] ?? AppLangPrefs._content[ko] ?? ko);

const _glossSkip = {'id', 'key', 'file', 'asset', 'rd', 'reading', 'my', 'text', 'word', 'w', 'tl', 'es', 'audio', 'img', 'lemmas', '_meta', 'domain', 'island', 'kind', 'region', 'tags', '_note'};

/// 읽어 온 원고(JSON)의 한국어 뜻풀이 값을 화면 언어로 바꾼다(그 자리에서 고쳐 돌려준다). 식별자·미얀마어·독음 칸은 건드리지 않는다.
const _rdKeys = {'rd', 'reading', 'rdm', 'rdf'};

/// 한글 독음을 보여 줄 화면 언어인가 — 한국어일 때만(번역 언어에서는 숨긴다, 베트남어 앱 기준).
bool get showHangulReading => AppLangPrefs.isKo;

T gloss<T>(T j) {
  final c = AppLangPrefs._content;
  if (AppLangPrefs.isKo) return j;
  dynamic walk(dynamic o) {
    if (o is String) return c[o] ?? o;
    if (o is List) {
      for (var i = 0; i < o.length; i++) {
        o[i] = walk(o[i]);
      }
    } else if (o is Map) {
      for (final k in o.keys.toList()) {
        if (_rdKeys.contains(k) && o[k] is String) {
          o[k] = ''; // 한글 독음은 번역 언어에서 숨김
        } else if (!_glossSkip.contains(k)) {
          o[k] = walk(o[k]);
        }
      }
    }
    return o;
  }

  return walk(j) as T;
}

String? _find(String ko) => AppLangPrefs.isKo ? null : (AppLangPrefs._bundle[ko] ?? _dictFor(AppLangPrefs.lang.value)?[ko]);

/// UI 문구 — 지금 언어의 묶음 → 앱 안 사전 순으로 찾고, 없으면 한국어 그대로.
String tr(String ko) => _find(ko) ?? ko;

/// 보간 문구 — 템플릿의 `{0}`, `{1}`… 자리에 값을 채운다.
/// 예) trf('{0}단계 · 문장당 {1}초', [stage, sec])
String trf(String template, List<Object?> args) {
  var s = _find(template) ?? template;
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  // 영어 화면: 「1 episodes」「1 items」 → 단수(uk 리뷰 12-08). 번역 틀은 복수형 하나뿐이라 여기서 맞춘다.
  if (AppLangPrefs.lang.value.code == 'en' && args.any((a) => a == 1)) s = s.replaceAllMapped(_enOne, (m) => '${m[1]}1 ${m[2]}');
  return s;
}

final _enOne = RegExp(r'(^|[^\d.,])1 (episode|item|turn|line|sentence|day|word|card|session|pattern|example|point)s\b');

/// 한국어/영어 두 갈래 문구 — Talkverse ID 로그인·결제 화면(한자 앱에서 옮김, 2026-11-02).
/// 한국어가 아니면 영어(ja·zh 표시 언어도 영어로 보인다 — 계정·결제 문구는 스토어 심사 기준 한/영만 둔다).
String t2(String ko, String en) => AppLangPrefs.isKo ? ko : en;
