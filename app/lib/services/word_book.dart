import 'dart:convert';

import '../core/l10n.dart';
import '../core/prefs.dart';
import '../screens/l0_course_screen.dart' show L0Word;
import 'dialogue_service.dart';
import 'script_sync.dart';

/// 절벽 낱말 사전(`words_my.json`, 순위 차례 909개 — 낱말·독음·뜻) — 회화 앞 「새 단어」가 쓴다(사용자 12-02, 베트남어 기준).
/// 새 단어 = 그 편에 나오는 낱말 가운데 L0(자주 쓰는 문장으로 이미 배우는 1~45위)가 아니고 뜻이 있는 것, 나오는 차례·겹침 없이.
class WordBook {
  WordBook._();
  static Map<String, (int, L0Word)>? _m;
  static int l0End = 45;

  /// 시험에서는 끈다 — 편을 열 때마다 새 단어 화면이 먼저 나오지 않게.
  static bool introEnabled = true;

  static void clear() => _m = null;

  static Future<Map<String, (int, L0Word)>> load() async {
    if (_m != null) return _m!;
    final m = <String, (int, L0Word)>{};
    try {
      // 여기서 gloss() 로 옮기지 않는다 — 아래 trw() 가 한 번만 옮긴다(두 번 찾으면 다른 뜻이 나올 수 있다, uk 12-26)
      final j = json.decode(await ScriptSync.instance.load('words_my.json')) as Map<String, dynamic>;
      l0End = ((j['ends'] as List).first as num).toInt();
      var r = 0;
      for (final w in (j['words'] as List).cast<List>()) {
        r++;
        if ('${w[2]}'.isEmpty) continue;
        m['${w[0]}'] = (r, L0Word('${w[0]}', showHangulReading ? '${w[1]}' : '', trw('${w[2]}')));
      }
    } catch (_) {}
    return _m = m;
  }

  static Future<List<L0Word>> newWordsOf(Dialogue d, {int max = 12}) async {
    final m = await load();
    final seen = <String>{};
    final out = <L0Word>[];
    for (final t in d.turns) {
      for (final l in t.lemmas) {
        final e = m[l.base];
        if (e == null || l.sense.isNotEmpty || e.$1 <= l0End || !seen.add(l.base)) continue; // 이 문장에서 다른 뜻이면 새 단어로 소개하지 않는다
        out.add(e.$2);
        if (out.length >= max) return out;
      }
    }
    return out;
  }

  static String _k(String id) => 'word_intro_seen_$id';
  static Future<bool> seen(String id) async => (await Prefs.getInstance()).getBool(_k(id)) ?? false;
  static Future<void> markSeen(String id) async => (await Prefs.getInstance()).setBool(_k(id), true);
}
