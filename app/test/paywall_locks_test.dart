import 'package:burmese_universe/services/word_book.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';

import 'package:burmese_universe/screens/curriculum_screen.dart';
import 'package:burmese_universe/screens/dialogue_screen.dart';
import 'package:burmese_universe/data/entitlement.dart';
import 'package:burmese_universe/services/curriculum_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 이용권 잠금 경계(PAYWALL_SPEC §2·§5): 1단계 열림 · 2단계 잠김 · 이용권 있으면 열림. 값은 커리큘럼 JSON(free·freeSteps·freeSenseLevels).
void main() {
  WordBook.introEnabled = false; // 새 단어 화면은 word_intro_test 에서 본다
  final svc = CurriculumService.instance;
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    Entitlement.testPremium = null;
    svc.content = null;
  });

  testWidgets('앱 묶음 rev 2 — 1단계 무료·2단계 잠김·이용권이면 열림', (t) async {
    if (!DialogueService.instance.isLoaded) await t.runAsync(() => DialogueService.instance.ensureLoaded());
    final j = json.decode(File('assets/curriculum_my.json').readAsStringSync()) as Map<String, dynamic>;
    expect(j['rev'], greaterThanOrEqualTo(2));
    svc.content = j;
    Entitlement.testPremium = false;
    expect(Entitlement.stageOpen('1'), isTrue);
    expect(Entitlement.stageOpen('2'), isFalse);
    expect(Entitlement.stageOpen('3'), isFalse);
    expect(Entitlement.grammarStepOpen(2), isTrue);
    expect(Entitlement.grammarStepOpen(3), isFalse);
    expect(Entitlement.senseLevelOpen(5), isTrue); // 무료 S1~S5(사용자 11-29)
    expect(Entitlement.senseLevelOpen(6), isFalse);
    // 무료 = 편 파일의 free: L1 절반(35/70) · L2·L3 다섯 편씩(사용자 12-03)
    int free(String r) => DialogueService.instance.list(region: r).where(Entitlement.dialogueOpen).length;
    expect([free('R1'), free('R2'), free('R3')], [55, 5, 5]); // L1 = 옛 35 + 새 회화 앞 절반 10 // L1 무료 45 + 토크버스 필수 회화 10(12-14 다섯 + 12-25 다섯)
    final r2 = DialogueService.instance.list(region: 'R2').firstWhere((d) => !d.free);
    expect(Entitlement.dialogueOpen(r2), isFalse);
    Entitlement.testPremium = true;
    expect(Entitlement.stageOpen('2'), isTrue);
    expect(Entitlement.grammarStepOpen(9), isTrue);
    expect(Entitlement.senseLevelOpen(10), isTrue);
    expect(Entitlement.dialogueOpen(r2), isTrue);
  });

  testWidgets('잠긴 편은 어느 길로 열어도 자물쇠 안내(편 화면이 스스로 판정)', (t) async {
    if (!DialogueService.instance.isLoaded) await t.runAsync(() => DialogueService.instance.ensureLoaded());
    Entitlement.testPremium = false;
    final locked = DialogueService.instance.list(region: 'R1').firstWhere((d) => !d.free);
    final open = DialogueService.instance.list(region: 'R1').firstWhere((d) => d.free);
    expect(Entitlement.idOpen(locked.id), isFalse);
    expect(Entitlement.idOpen(open.id), isTrue);
    expect(Entitlement.idOpen('custom_없는편'), isTrue); // 내가 만든 대화
    for (final w in <Widget>[DialogueScreen(dialogue: locked), CurriculumPracticeScreen(dialogue: locked)]) {
      await t.pumpWidget(MaterialApp(home: w));
      expect(find.byKey(const ValueKey('locked-episode')), findsOneWidget);
    }
    Entitlement.testPremium = null;
  });

  testWidgets('서버 값이 바뀌면 그대로(free·freeSteps·freeSenseLevels)', (t) async {
    if (!DialogueService.instance.isLoaded) await t.runAsync(() => DialogueService.instance.ensureLoaded());
    final ids = DialogueService.instance.all.take(2).map((d) => d.id).toList();
    svc.content = {
      'rev': 9,
      'freeSteps': 1,
      'freeSenseLevels': 3,
      'stages': [
        {'n': 1, 'dialogueIds': ids, 'free': true},
        {'n': 2, 'dialogueIds': ids, 'free': true},
        {'n': 3, 'dialogueIds': ids},
      ],
    };
    Entitlement.testPremium = false;
    expect(Entitlement.stageOpen('2'), isTrue);
    expect(Entitlement.stageOpen('3'), isFalse); // free 없음 → 1단계만 기본
    expect(Entitlement.grammarStepOpen(2), isFalse);
    expect(Entitlement.senseLevelOpen(3), isTrue);
  });
}
