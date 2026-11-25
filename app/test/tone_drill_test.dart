import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talkverse_pitch/talkverse_pitch.dart';

import 'package:burmese_universe/screens/tone_drill_screen.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/my_letters.dart' show MyTone;
import 'package:burmese_universe/services/my_script.dart';
import 'package:burmese_universe/services/pitch_coach.dart';

/// 합성 음높이 기록 — 음절마다 (시작 Hz, 끝 Hz, 길이 초), 음절 사이 0.08초 무성.
PitchTrack synth(List<(double, double, double)> syl) {
  final f = <PitchFrame>[];
  var t = 0.0;
  void add(double? hz) {
    f.add(PitchFrame(t, hz, hz == null ? 0 : 0.9, hz == null ? 0.001 : 0.2));
    t += 0.01;
  }

  for (var i = 0; i < 10; i++) {
    add(null);
  }
  for (final (a, b, d) in syl) {
    final n = (d / 0.01).round();
    for (var i = 0; i < n; i++) {
      add(a * math.pow(b / a, n == 1 ? 0 : i / (n - 1)));
    }
    for (var i = 0; i < 8; i++) {
      add(null);
    }
  }
  return PitchTrack(f, 0.01);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('연습 기록: 낱말마다 하루 한 번만 세고, my_ 접두 키에 둔다', () async {
    SharedPreferences.setMockInitialValues({'my__migrated_v1': true});
    PitchCoach.instance.resetForTest();
    expect(await PitchCoach.instance.days('ဒီနေ့'), 0);
    await PitchCoach.instance.countPractice('ဒီနေ့');
    await PitchCoach.instance.countPractice('ဒီနေ့');
    expect(await PitchCoach.instance.days('ဒီနေ့'), 1);
    final p = await SharedPreferences.getInstance();
    expect(p.containsKey('pitch_coach_days_v1'), isFalse);
    expect((jsonDecode(p.getString('my_pitch_coach_days_v1')!) as Map)['ဒီနေ့'], hasLength(1));
  });

  test('자료: 조합 16, 묶음마다 낱말 4(2음절·칸의 성조 그대로·겹침 없음), 문장은 지금 회화 대사와 같고 기준 곡선이 있다', () async {
    SharedPreferences.setMockInitialValues({});
    final d = await PitchCoach.instance.data();
    await DialogueService.instance.ensureLoaded();
    expect(d.combos.length, 16);
    expect({for (final c in d.combos) c.cell}.length, 16);
    final seen = <String>{}, nums = <int>{}, lines = <String>{};
    for (final c in d.combos) {
      expect(c.rounds.length, inInclusiveRange(1, 3), reason: c.cell);
      for (final r in c.rounds) {
        expect(r.words.length, 4);
        for (final w in r.words) {
          expect(MyScript.syllables(w.my).length, 2, reason: w.my);
          expect(w.cell, c.cell, reason: w.my);
          expect(w.ko, isNotEmpty);
          expect(seen.add(w.my), isTrue, reason: '겹침 ${w.my}');
          expect(nums.add(w.n), isTrue);
        }
        final s = r.sentence;
        final t = DialogueService.instance.byId(s.ep)!.turns.firstWhere((t) => t.num == s.turn);
        expect(s.my, t.tl, reason: '${s.ep}#${s.turn} 옛 대사');
        expect(s.ref.st.length, 50);
        expect(lines.add('${s.ep}#${s.turn}'), isTrue);
      }
    }
    // 첫 음절을 약하게 줄여 읽는 낱말·말끝 조각은 본보기로 두지 않는다
    for (final z in ['ဘုရား', 'ဖိနပ်', 'တံခါး', 'အစ်ကို', 'ပါတယ်', 'ချင်ဘူး']) {
      expect(seen.contains(z), isFalse, reason: z);
    }
  });

  test('목표 모양·길이: 낮은은 낮고 평평, 높은은 높다가 내려감, 삐걱·막힌은 짧다', () {
    final lo = idealTone(MyTone.low), hi = idealTone(MyTone.high), cr = idealTone(MyTone.creaky);
    expect(lo.length, 20);
    expect(lo.reduce(math.max), lessThan(0));
    expect(lo.reduce(math.max) - lo.reduce(math.min), lessThan(1));
    expect(hi.first, greaterThan(3));
    expect(hi.last, lessThan(hi.first));
    expect(cr.first - cr.last, greaterThan(3));
    expect(idealSeconds(MyTone.stopped), lessThan(idealSeconds(MyTone.creaky)));
    expect(idealSeconds(MyTone.creaky), lessThan(idealSeconds(MyTone.low)));
    expect(lengthHint(MyTone.stopped, 0.4), 'shorter');
    expect(lengthHint(MyTone.creaky, 0.15), isNull);
    expect(lengthHint(MyTone.low, 0.08), 'longer');
    expect(lengthHint(MyTone.high, 0.3), isNull);
  });

  test('낱말 분석: 음절 둘로 나뉘고 길이를 재며, 목표와 닮은 소리가 반대로 낸 소리보다 참고 점수가 높다', () {
    final c = PitchCoach.instance;
    // 낮은 + 높은: 앞은 낮고 평평하게 길게, 뒤는 높다가 끝이 내려감
    final good = c.analyzeWord(synth([(100, 98, 0.30), (150, 125, 0.30)]), [MyTone.low, MyTone.high], speakerMedianHz: 120);
    expect(good.valid, isTrue);
    expect(good.contours.length, 2);
    expect(good.seconds[0], closeTo(0.30, 0.04));
    expect(good.contours[0]!.mean, lessThan(0));
    expect(good.contours[1]!.mean, greaterThan(0));
    // 뒤 음절을 확 올려 말함(목표는 끝이 내려가는 모양)
    final bad = c.analyzeWord(synth([(100, 98, 0.30), (110, 170, 0.30)]), [MyTone.low, MyTone.high], speakerMedianHz: 120);
    expect(good.score!, greaterThan(bad.score!));
    // 소리가 없으면 결과 없음
    expect(c.analyzeWord(synth([]), [MyTone.low, MyTone.high]).valid, isFalse);
  });

  testWidgets('화면: 조합 16칸이 뜨고, 묶음 화면에 말하기 전부터 목표 그래프가 그려진다', (t) async {
    SharedPreferences.setMockInitialValues({});
    PitchCoach.instance.resetForTest();
    // 테스트 환경에는 기기 TTS·오디오가 없다 — 채널만 받아 준다
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => c.method == 'getVoices' ? [] : 1);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final d = (await t.runAsync(() => PitchCoach.instance.data()))!;
    await t.pumpWidget(const MaterialApp(home: ToneDrillHubScreen()));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump();
    }
    expect(find.text('준비: 한 음절 성조'), findsOneWidget);
    expect(find.text('낮은 + 낮은'), findsOneWidget);
    expect(t.takeException(), isNull);
    final key = GlobalKey();
    final combo = d.combos.firstWhere((c) => c.cell == 'l-s');
    await t.pumpWidget(MaterialApp(
      home: RepaintBoundary(key: key, child: ToneRoundScreen(title: comboName(combo.tones), round: combo.rounds[0], onNext: () {})),
    ));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('target-graph')), findsOneWidget);
    expect(find.text('낱말 2개'), findsOneWidget);
    expect(find.textContaining('틀렸'), findsNothing);
    final out = Platform.environment['TONE_SHOT'];
    if (out != null) {
      await t.runAsync(() async {
        final img = await (key.currentContext!.findRenderObject() as RenderRepaintBoundary).toImage(pixelRatio: 2);
        final b = await img.toByteData(format: ui.ImageByteFormat.png);
        File(out).writeAsBytesSync(b!.buffer.asUint8List());
      });
    }
  });
}
