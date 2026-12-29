import '../core/l10n.dart';
import '../data/db/app_database.dart';
import 'dialogue_audio.dart';
import 'dialogue_service.dart';
import 'learner_prefs.dart';
import 'tts_service.dart';

/// DB `turns` 의 뜻·메모는 한국어로 들어 있다(화면 언어를 바꿔도 같은 값) — 화면에는 늘 이것으로 옮겨 보인다(12-26).
extension TurnText on TurnRow {
  String get koShown => LearnerPrefs.fill(trc(ko ?? ''), ko: true);
  String get noteShown => LearnerPrefs.fill(trc(note ?? ''), ko: true);
}

/// 문장 카드·문장 말하기·검색의 듣기 단추 — 녹음(기기에 받아 둔 파일 먼저) → 없으면 기기 음성(12-29).
/// 아이폰에는 미얀마어 음성이 없어, 녹음을 쓰지 않으면 이 화면들은 소리가 나지 않는다.
Future<void> speakRow(TurnRow t) async {
  final d = t.episodeId == null ? null : DialogueService.instance.byId(t.episodeId!);
  final now = d?.turns.where((x) => x.num == t.num).firstOrNull;
  if (d != null && now != null && await DialogueAudio.instance.play(d.id, now)) return;
  await TtsService.instance.speakAs(t.es, gender: d?.voiceGender(t.speaker) ?? 'female');
}

Future<void> stopRow() => DialogueAudio.instance.stop();
