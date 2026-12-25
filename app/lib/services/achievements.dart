import 'package:flutter/foundation.dart';

import '../core/l10n.dart';
import '../core/prefs.dart';
import '../screens/l0_course_screen.dart';
import '../screens/sense_course_screen.dart';
import 'achievement_service.dart';
import 'dialogue_service.dart';

/// 달성률·배지(사용자 2026-12-03 「넣음」 — 베트남어 달성률 탭을 미얀마어 앱의 기록으로 다시 만든 것).
/// 새로 저장하는 것은 공부한 날(`ach_days`)뿐이고, 나머지는 각 화면이 이미 남기는 기록을 읽는다.
class AchArea {
  final String title;
  final int done, total;
  const AchArea(this.title, this.done, this.total);
  double get rate => total == 0 ? 0 : (done / total).clamp(0, 1).toDouble();
  bool get complete => total > 0 && done >= total;
}

class AchBadge {
  final String id, emoji, title, how;
  final bool earned;
  const AchBadge(this.id, this.emoji, this.title, this.how, this.earned);
}

class AchSnapshot {
  final List<AchArea> areas;
  final List<AchBadge> badges;
  final int streak;
  const AchSnapshot(this.areas, this.badges, this.streak);

  /// 전체 % — 갈래마다 같은 무게로 평균.
  int get percent => areas.isEmpty ? 0 : (areas.fold<double>(0, (a, b) => a + b.rate) * 100 / areas.length).round();
  int get earned => badges.where((b) => b.earned).length;
}

class Achieve {
  Achieve._();
  static const _kDays = 'ach_days';

  /// 기록이 바뀌어 다시 그려야 할 때 오른다.
  static final ValueNotifier<int> tick = ValueNotifier<int>(0);

  static String _day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// 오늘 공부했다고 적는다(앱을 열 때·달성률을 볼 때).
  static Future<void> touch({DateTime? now}) async {
    final p = await Prefs.getInstance();
    final s = {...?p.getStringList(_kDays)};
    if (s.add(_day(now ?? DateTime.now()))) {
      await p.setStringList(_kDays, s.toList());
      tick.value++;
    }
  }

  /// 오늘(또는 어제)까지 이어진 날 수 — 오늘 아직 안 했어도 어제까지 이어졌으면 끊기지 않은 것으로 센다.
  static int streakOf(Set<String> days, DateTime now) {
    var d = DateTime(now.year, now.month, now.day);
    if (!days.contains(_day(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(_day(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  /// 지금 연속 공부 일수(홈 불꽃 칩).
  static Future<int> streak() async {
    try {
      return streakOf({...?(await Prefs.getInstance()).getStringList(_kDays)}, DateTime.now());
    } catch (_) {
      return 0;
    }
  }

  static Future<T> _safe<T>(Future<T> Function() f, T fallback) async {
    try {
      return await f();
    } catch (_) {
      return fallback;
    }
  }

  static Future<AchSnapshot> snapshot({DateTime? now}) async {
    final p = await Prefs.getInstance();
    final days = {...?p.getStringList(_kDays)};
    final streak = streakOf(days, now ?? DateTime.now());

    // L0 자주 쓰는 문장
    final l0 = await _safe<L0Set?>(() => L0Data.load(), null);
    final l0Units = l0?.units.length ?? 0;
    final l0Done = l0 == null ? 0 : (await _safe(() => L0Progress.units(l0), <int>{})).length;
    final l0Known = (await _safe(L0Progress.known, <String>{})).length;

    // 언어감각(참고 회차는 세지 않는다)
    final sense = await _safe<Map<String, dynamic>?>(() => SenseCourse.load(), null);
    final senseIds = sense == null ? <String>[] : [for (final e in SenseCourse.flat(sense)) if (e.$2['kind'] != 'ref') e.$2['id'] as String];
    final senseDoneSet = await _safe(SenseCourse.done, <String>{});
    final senseDone = senseIds.where(senseDoneSet.contains).length;

    // 회화
    await _safe(() => DialogueService.instance.ensureLoaded(), null);
    await AchievementService.instance.load();
    final all = DialogueService.instance.all;
    final dlgDone = all.where((d) => AchievementService.instance.isDone(d.id)).length;
    final l1 = all.where((d) => d.region == 'R1').toList();
    final l1Done = l1.where((d) => AchievementService.instance.isDone(d.id)).length;

    // 문장 말하기 — 통과한 문장 수(저장 키 speak_best_<구간/편/턴 번호>)
    final spoken = p.getKeys().where((k) => k.startsWith('speak_best_')).length;
    final turns = DialogueService.instance.turnTotal;
    final glyphs = AchievementService.instance.glyphsSeen;

    final areas = [
      AchArea(tr('자주 쓰는 문장'), l0Done, l0Units),
      AchArea(tr('언어감각 익히기'), senseDone, senseIds.length),
      AchArea(tr('회화'), dlgDone, all.length),
      AchArea(tr('문장 말하기'), spoken, turns),
    ];
    final badges = [
      AchBadge('l0d1', '🌱', tr('L0 첫 묶음'), tr('자주 쓰는 문장 한 묶음 끝내기'), l0Done >= 1),
      AchBadge('l0half', '🌿', tr('L0 절반'), tr('자주 쓰는 문장 묶음을 절반 끝내기'), l0Units > 0 && l0Done * 2 >= l0Units),
      AchBadge('l0', '🌳', tr('L0 완주'), tr('자주 쓰는 문장을 끝까지 보기'), areas[0].complete),
      AchBadge('l0k100', '💯', tr('문장 100개'), tr('복습에서 바로 떠오른 문장 100개'), l0Known >= 100),
      AchBadge('sense1', '🧠', tr('감각의 시작'), tr('언어감각 한 회 읽기'), senseDone >= 1),
      AchBadge('sense', '🎓', tr('언어감각 완주'), tr('언어감각을 모두 읽기'), areas[1].complete),
      AchBadge('dlg1', '💬', tr('첫 회화'), tr('회화 한 편 끝까지 듣기'), dlgDone >= 1),
      AchBadge('dlg10', '🗨️', tr('회화 10편'), tr('회화 10편 끝까지 듣기'), dlgDone >= 10),
      AchBadge('dlg50', '📚', tr('회화 50편'), tr('회화 50편 끝까지 듣기'), dlgDone >= 50),
      AchBadge('dlgL1', '🥉', tr('L1 정복'), tr('L1 회화를 모두 듣기'), l1.isNotEmpty && l1Done >= l1.length),
      AchBadge('dlgAll', '🏆', tr('회화 정복'), tr('회화를 모두 듣기'), areas[2].complete),
      AchBadge('speak1', '🎉', tr('첫 말하기'), tr('문장 말하기에서 한 문장 통과'), spoken >= 1),
      AchBadge('speak30', '🏅', tr('말하기 30문장'), tr('문장 말하기 30문장 통과'), spoken >= 30),
      AchBadge('speak100', '🎖️', tr('말하기 100문장'), tr('문장 말하기 100문장 통과'), spoken >= 100),
      AchBadge('glyph10', '🔡', tr('글자 10개'), tr('글자 조립에서 글자 10개 보기'), glyphs >= 10),
      AchBadge('glyph50', '🔤', tr('글자 50개'), tr('글자 조립에서 글자 50개 보기'), glyphs >= 50),
      AchBadge('streak3', '✨', tr('3일 연속'), tr('3일 이어서 공부하기'), streak >= 3),
      AchBadge('streak7', '🔥', tr('7일 연속'), tr('7일 이어서 공부하기'), streak >= 7),
      AchBadge('streak30', '🌟', tr('30일 연속'), tr('30일 이어서 공부하기'), streak >= 30),
      AchBadge('all', '👑', tr('미얀마어 유니버스'), tr('모든 갈래를 100% 채우기'), areas.every((a) => a.complete)),
    ];
    return AchSnapshot(areas, badges, streak);
  }
}
