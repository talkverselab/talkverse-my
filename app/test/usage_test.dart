import 'dart:convert';
import 'dart:io';

import 'package:burmese_universe/screens/sense_course_screen.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/usage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('화면 목록 — ID 꼴·겹침 없음·무료/유료 경계(베트남어 기준 §3·§4)', () {
    final j = json.decode(File('tool/usage_catalog.json').readAsStringSync()) as Map<String, dynamic>;
    final pages = (j['pages'] as List).cast<Map<String, dynamic>>();
    final re = RegExp(r'^[\w./:#-]{1,120}$');
    expect(pages.every((p) => re.hasMatch(p['page'] as String) && ['free', 'pro'].contains(p['tier'])), isTrue);
    expect({for (final p in pages) p['page']}.length, pages.length);
    String? tier(String id) => pages.where((p) => p['page'] == id).firstOrNull?['tier'] as String?;
    expect(tier('conv/r1_survival_s1'), 'free');
    expect(tier('conv/r2_love_b1'), 'pro');
    expect(tier('sense/L5-talk'), 'free'); // 무료 S1~S5
    expect(tier('sense/L6-talk'), 'pro');
    expect(tier('grammar/1'), 'free');
    expect(tier('l0/day1'), 'free'); // 자주 쓰는 문장은 무료
    expect(tier('l0/day11'), 'free');
  });

  test('환불 문구·표기', () {
    expect(Usage.refundLine(), contains('${Usage.refundCutPct}%'));
    expect(Usage.storeRefundLine, '환불 심사 때 이용 기록이 스토어에 제공될 수 있습니다.');
    expect(DialogueService.stageLabel('R1'), 'L1');
    expect([for (final r in ['R1', 'R2', 'R3', 'EXT']) DialogueService.cliffLabel(r)], ['L0A', 'L0B', 'L1', 'EXT']);
    expect(senseLabel('L10'), 'S10');
  });
}
