// 회화 리더(시안 02) — 편 파일(dialogues/R*/<주제>/<편>.json) 읽기 변환 + 아이패드·폰 크기에서 넘침 없는지(위젯 테스트, 그림·TTS 없이).
// 편 수는 작가 세션이 계속 더하므로 정확한 수가 아니라 「샘플 6편 이상」으로 본다.
import 'package:burmese_universe/services/word_book.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/data/entitlement.dart';
import 'package:burmese_universe/core/theme.dart';
import 'package:burmese_universe/screens/dialogue_card_screen.dart';
import 'package:burmese_universe/screens/dialogue_screen.dart';
import 'package:burmese_universe/services/achievement_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/learner_prefs.dart';
import 'package:burmese_universe/widgets/achievement_desk.dart';
import 'package:burmese_universe/widgets/learner_setup_dialog.dart';

void main() {
  WordBook.introEnabled = false; // 새 단어 화면은 word_intro_test 에서 본다
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => Entitlement.testPremium = true); // 리더 시험은 이용권 잠금과 따로(잠금은 paywall_locks_test)
  tearDown(() => Entitlement.testPremium = null);
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    await DialogueService.instance.ensureLoaded();
  });

  test('편 파일 → 회화 모델', () {
    final svc = DialogueService.instance;
    expect(svc.all.length, greaterThanOrEqualTo(6)); // 샘플 6편 + 작가 세션이 더하는 편
    expect(svc.regions, isNotEmpty);
    expect(svc.regions.first, 'R1');
    expect(svc.defaultLevel, 'R1');
    expect(svc.regions, svc.regions.where(DialogueService.regionOrder.contains).toList()); // R1·R2·R3 만
    expect(svc.turnTotal, greaterThanOrEqualTo(6 * 6));
    for (final d in svc.all) {
      expect(d.id, isNotEmpty);
      expect(DialogueService.islands, contains(d.island));
      expect(DialogueService.islandKo, contains(d.island));
      expect(DialogueService.levelKo, contains(d.region));
      expect(d.title, isNotEmpty);
      expect(d.turns.length, greaterThanOrEqualTo(6));
      expect(d.turns.every((t) => t.tl.isNotEmpty && t.ko.isNotEmpty && t.rd.isNotEmpty), isTrue, reason: d.id);
      expect(d.turns.every((t) => d.speakers.containsKey(t.speaker)), isTrue, reason: '${d.id} 화자표에 없는 화자');
      if (d.gender.isEmpty) expect(d.turns.where((t) => t.isNew).length, greaterThanOrEqualTo(1), reason: '${d.id} 반전 턴 없음'); // 새 회화(알렉스판·스텔라판)는 반전 턴 규칙 없음
      expect(d.speakers['A'], d.gender == 'f' ? 'စတယ်လာ' : DialogueService.learnerNameMy); // 고정 이름 အဲလက်စ်(2026-11-07)
      expect(d.speakerName('A'), '알렉스'); // 화면에는 한글 고정 이름
      expect(RegExp(r'(?<![A-Za-z])A(?![A-Za-z])').hasMatch(d.sceneShown), isFalse, reason: '${d.id} 장면 설명에 A 남음');
      expect(d.turns.every((t) => !t.tl.contains('{name}') && !t.rd.contains('{name}') && !t.ko.contains('{name}')), isTrue, reason: '${d.id} {name} 자리표시 남음');
      expect(d.voiceGender('A'), 'male'); // 성별판 데이터 전까지 남자 고정
      for (final sp in d.speakers.keys.where((k) => k != 'A')) {
        expect(d.speakerName(sp), isNot(contains('{'))); // 고정 인물은 화면 언어 이름으로 바뀐다(စုစု → 수수)
        expect(['male', 'female'], contains(d.voiceGender(sp)));
      }
    }
    // 정렬: 구간 → 주제 순서 → id
    final sorted = List.of(svc.all)..sort(DialogueService.compare);
    expect(svc.all.map((d) => d.id).toList(), sorted.map((d) => d.id).toList());
    expect(LearnerPrefs.fill('{name}: hi'), '나: hi'); // ○○ 자리표시는 쓰지 않는다(2026-11-04)
  });

  test('화자 이름표 → 목소리 성별', () {
    expect(DialogueService.nameGender('စုစု'), 'female');
    expect(DialogueService.nameGender('မေ'), 'female');
    expect(DialogueService.nameGender('ကိုကို'), 'male');
    expect(DialogueService.nameGender('ဇော်'), 'male');
    expect(DialogueService.nameGender('찻집 직원'), 'male');
    expect(DialogueService.nameGender('택시 기사'), 'male');
    expect(DialogueService.nameGender('수수 어머니'), 'female');
    expect(DialogueService.nameGender('여자 상인'), 'female');
    expect(DialogueService.nameGender('ဒေါ်မြ'), 'female');
    expect(DialogueService.nameGender('ဦးထွန်း'), 'male');
    final sample = DialogueService.instance.byId('r1_friends_a1');
    if (sample != null) {
      expect(sample.speakerName('B'), '수수'); // 화면 이름(데이터는 စုစု)
      expect(sample.voiceGender('B'), 'female');
      expect(sample.voiceGender('C'), 'male');
      expect(sample.twist, 6);
      expect(sample.turns[5].isNew, isTrue);
    }
  });

  test('채팅 편 턴 칸(ui·at·stamp·read)', () {
    final chats = DialogueService.instance.all.where((d) => d.kind == 'chat');
    for (final d in chats) {
      expect(d.turns.every((t) => t.ui == 'bubble'), isTrue, reason: d.id);
      expect(d.turns.every((t) => t.at.isNotEmpty), isTrue, reason: d.id);
    }
    final plain = DialogueTurn.fromJson({'num': 1, 'speaker': 'A', 'my': 'ဟုတ်လား။', 'rd': '홋라.', 'ko': '그래?', 'note': null, 'tags': [], 'new': []});
    expect((plain.ui, plain.at, plain.stamp, plain.read, plain.note), ('', '', '', true, ''));
    expect(plain.lemmas, isEmpty);
    expect(plain.isNew, isFalse);
    final chat = DialogueTurn.fromJson({'num': 7, 'speaker': 'B', 'my': 'အိုး။', 'rd': '오.', 'ko': '오.', 'tags': ['twist'], 'ui': 'bubble', 'at': '21:03', 'stamp': '😂', 'read': false}, twist: 3);
    expect((chat.ui, chat.at, chat.stamp, chat.read, chat.isNew), ('bubble', '21:03', '😂', false, true));
    expect(DialogueTurn.fromJson({'num': 3, 'speaker': 'A', 'my': 'x'}, twist: 3).isNew, isTrue);
  });

  test('회화 폴더의 모든 편 파일이 번들에 있고 로더로 읽힌다', () async {
    // 디스크의 편 파일 = pubspec `assets:` 의 주제 폴더(AssetManifest) — 새 주제 폴더를 pubspec 에 안 적으면 여기서 잡힌다
    final onDisk = Directory('assets/data/dialogues')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.json') && RegExp(r'dialogues/R[1-3]/[a-z]+/[^/]+\.json$').hasMatch(f.path))
        .map((f) => f.path.replaceAll('\\', '/'))
        .toSet();
    expect(onDisk.length, greaterThanOrEqualTo(6));
    expect(File('assets/data/dialogues/L1.json').existsSync(), isFalse); // 옛 L1 폐기
    final bundled = (await DialogueService.episodeAssetKeys()).toSet();
    expect(onDisk.difference(bundled), isEmpty, reason: 'pubspec assets 에 없는 편 파일(주제 폴더를 적을 것)');
    expect(bundled.difference(onDisk), isEmpty);
    final ids = DialogueService.instance.all.map((d) => d.id).toList();
    for (final path in onDisk) {
      final j = json.decode(File(path).readAsStringSync()) as Map<String, dynamic>;
      final d = Dialogue.fromJson(j);
      expect(d, isNotNull, reason: '$path 턴 없음');
      expect(d!.id, path.split('/').last.replaceAll('.json', ''), reason: '$path 파일 이름 ≠ id');
      expect(path, contains('/${d.region}/${d.island}/'), reason: '$path 폴더 ≠ region/island');
      if (d.gender == 'f') {
        expect(ids, isNot(contains(d.id)), reason: '$path 여자 학습자판은 기본(남자) 프로필에서 안 보여야 함');
        continue;
      }
      expect(ids, contains(d.id), reason: '$path 가 로더 목록에 없음');
    }
    expect(ids.toSet().length, ids.length, reason: '편 id 중복');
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
      final svc = DialogueService.instance;
      final d = svc.all.first;
      await pumpAt(t, size, const DialogueHomeScreen());
      expect(find.text('초급'), findsWidgets); // R1 머리줄
      await pumpAt(t, size, DialogueListScreen(region: d.region, island: d.island));
      expect(find.text(d.title), findsOneWidget);
      // 학습자 A 는 고정 이름 「알렉스」(2026-11-07) — 본문에 {name} 이 없으니 이름·성별 창은 뜨지 않는다
      resetLearnerPromptForTest();
      await pumpAt(t, size, DialogueScreen(dialogue: d));
      expect(find.text('회화 속 「나」 이름'), findsNothing);
      await pumpAt(t, size, DialogueCardScreen(dialogue: d));
      expect(find.text('이 말을 미얀마어로 해 보세요'), findsOneWidget); // 앞면 = 그림 + 한국어 뜻
      await t.tap(find.text('탭해서 확인'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('이 말을 미얀마어로 해 보세요'), findsNothing); // 뒷면
      await pumpAt(t, size, const Scaffold(body: SingleChildScrollView(child: AchievementDesk())));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('채팅 편·조연(C) 편도 리더·카드가 열린다', (t) async {
    final svc = DialogueService.instance;
    final picks = <Dialogue>{
      ...svc.all.where((d) => d.kind == 'chat').take(1),
      ...svc.all.where((d) => d.speakers.length > 2).take(1),
    };
    for (final d in picks) {
      resetLearnerPromptForTest();
      await pumpAt(t, const Size(390, 844), DialogueScreen(dialogue: d));
      for (final sp in d.speakers.keys) {
        if (d.turns.any((x) => x.speaker == sp)) expect(find.text(d.speakerName(sp)), findsWidgets, reason: '${d.id} $sp');
      }
      await pumpAt(t, const Size(1024, 1366), DialogueScreen(dialogue: d));
      if (find.text('나중에').evaluate().isNotEmpty) {
        await t.tap(find.text('나중에'));
        await t.pump(const Duration(milliseconds: 400));
      }
      await pumpAt(t, const Size(390, 844), DialogueCardScreen(dialogue: d));
      expect(t.takeException(), isNull, reason: d.id);
    }
  });
}
