import '../core/l10n.dart';
import '../data/db/app_database.dart';
import 'learner_prefs.dart';

/// DB `turns` 의 뜻·메모는 한국어로 들어 있다(화면 언어를 바꿔도 같은 값) — 화면에는 늘 이것으로 옮겨 보인다(12-26).
extension TurnText on TurnRow {
  String get koShown => LearnerPrefs.fill(trc(ko ?? ''), ko: true);
  String get noteShown => LearnerPrefs.fill(trc(note ?? ''), ko: true);
}
