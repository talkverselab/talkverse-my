// 회화 리더(시안 02) — L1.json 읽기 변환 + 아이패드·폰 크기에서 넘침 없는지(위젯 테스트, 그림·TTS 없이).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/core/theme.dart';
import 'package:burmese_universe/screens/dialogue_card_screen.dart';
import 'package:burmese_universe/screens/dialogue_screen.dart';
import 'package:burmese_universe/services/achievement_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/learner_prefs.dart';
import 'package:burmese_universe/widgets/achievement_desk.dart';
import 'package:burmese_universe/widgets/episode_play_pane.dart';
import 'package:burmese_universe/widgets/learner_setup_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    await DialogueService.instance.ensureLoaded();
  });

  test('L1.json → 회화 모델', () {
    final svc = DialogueService.instance;
    expect(svc.all.length, 7);
    expect(svc.regions, ['R1']);
    final d = svc.all.first;
    expect(d.turns.length, 8);
    expect(d.turns.every((t) => t.tl.isNotEmpty && t.ko.isNotEmpty), isTrue);
    expect(d.speakerName('A'), '나'); // 프로필 이름 없음
    expect(LearnerPrefs.fill('{name}: hi'), '나: hi'); // ○○ 자리표시는 쓰지 않는다(2026-11-04)
    expect(d.turns.first.lemmas, isNotEmpty); // 턴 `lemmas`(tools/add_lemmas.py)
    expect(d.speakerName('B'), '수수');
    expect(d.voiceGender('B'), 'female');
    expect(d.voiceGender('A'), 'male'); // 성별판 데이터 전까지 남자 고정
    expect(svc.islandsOf('R1').toSet(), {'friends', 'life', 'travel'});
  });

  Future<void> pumpAt(WidgetTester t, Size size, Widget child) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: child));
    await t.pump(const Duration(milliseconds: 600));
  }

  for (final size in const [Size(1366, 1024), Size(1024, 1366), Size(900, 1180), Size(600, 1000), Size(390, 844)]) {
    testWidgets('넘침 없음 ${size.width.toInt()}x${size.height.toInt()}', (t) async {
      final d = DialogueService.instance.all.first;
      await pumpAt(t, size, const DialogueHomeScreen());
      await pumpAt(t, size, DialogueListScreen(region: 'R1', island: 'friends'));
      // 회화를 열면 이름이 비어 있을 때 한 번 이름·성별 창(2026-11-04) — 「나중에」로 닫고 계속
      resetLearnerPromptForTest();
      await pumpAt(t, size, DialogueScreen(dialogue: d));
      final hasReader = find.byType(EpisodePlayPane).evaluate().isNotEmpty; // 넓은 화면은 리더가 바로 열린다
      expect(find.text('회화 속 「나」 이름'), hasReader ? findsOneWidget : findsNothing);
      if (hasReader) {
        await t.tap(find.text('나중에'));
        await t.pump(const Duration(milliseconds: 400));
        expect(find.text('회화 속 「나」 이름'), findsNothing);
      }
      await pumpAt(t, size, DialogueCardScreen(dialogue: d));
      expect(find.text('이 말을 미얀마어로 해 보세요'), findsOneWidget); // 앞면 = 그림 + 한국어 뜻
      await t.tap(find.text('탭해서 확인'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('이 말을 미얀마어로 해 보세요'), findsNothing); // 뒷면
      await pumpAt(t, size, const Scaffold(body: SingleChildScrollView(child: AchievementDesk())));
      expect(t.takeException(), isNull);
    });
  }
}
