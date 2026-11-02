// 글자 조립(시안 my-01 ①) — 음절 나누기·조각 분류 + 시트가 아이패드·폰 크기에서 넘치지 않는지.
//
// 킨지·겹자음 묶음은 앞 음절 카드에 붙인다(겹친 두 글자는 한 덩어리로 그려지므로):
// 'မင်္ဂလာပါ' → ['မင်္ဂ', 'လာ', 'ပါ'].
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:burmese_universe/core/theme.dart';
import 'package:burmese_universe/services/achievement_service.dart';
import 'package:burmese_universe/services/dialogue_service.dart';
import 'package:burmese_universe/services/learner_prefs.dart';
import 'package:burmese_universe/services/my_script.dart';
import 'package:burmese_universe/widgets/glyph_sheet.dart';

void main() {
  group('음절 나누기', () {
    test('받침', () {
      expect(MyScript.syllables('လက်ဖက်ရည်'), ['လက်', 'ဖက်', 'ရည်']);
      expect(MyScript.syllables('နှစ်'), ['နှစ်']);
    });
    test('킨지는 앞 음절 카드에 붙음', () {
      expect(MyScript.syllables('မင်္ဂလာပါ'), ['မင်္ဂ', 'လာ', 'ပါ']);
    });
    test('반모음·모음·성조', () {
      expect(MyScript.syllables('ကျေးဇူး'), ['ကျေး', 'ဇူး']);
      expect(MyScript.syllables('သွား'), ['သွား']);
      expect(MyScript.syllables('ကျွန်တော်'), ['ကျွန်', 'တော်']);
    });
    test('့ 가 ် 앞에 와도 받침', () {
      expect(MyScript.syllables('တစ်သောင့်ငါး'), ['တစ်', 'သောင့်', 'ငါး']);
    });
    test('겹자음·문장부호', () {
      expect(MyScript.syllables('ကမ္ဘာ'), ['ကမ္ဘာ']);
      expect(MyScript.words('မင်္ဂလာပါ။ ဘယ်က လာတာလဲ။'), [
        ['မင်္ဂ', 'လာ', 'ပါ'],
        ['ဘယ်', 'က'],
        ['လာ', 'တာ', 'လဲ'],
      ]);
      expect(MyScript.words('ကျွန်မ… မဟုတ်ဘူး၊'), [
        ['ကျွန်', 'မ'],
        ['မ', 'ဟုတ်', 'ဘူး'],
      ]);
    });
  });

  group('조각 분류', () {
    test('ကျေး = 자음 · 반모음 · 모음 · 성조', () {
      expect(MyScript.pieces('ကျေး'), const [
        GlyphPiece('က', GlyphRole.consonant),
        GlyphPiece('ျ', GlyphRole.medial),
        GlyphPiece('ေ', GlyphRole.vowel),
        GlyphPiece('း', GlyphRole.tone),
      ]);
    });
    test('받침·킨지·ံ', () {
      expect(MyScript.pieces('လက်'), const [GlyphPiece('လ', GlyphRole.consonant), GlyphPiece('က်', GlyphRole.coda)]);
      expect(MyScript.piecesLine(MyScript.pieces('လက်')), 'လ + ◌က်');
      expect(MyScript.pieces('မင်္ဂ'), const [GlyphPiece('မ', GlyphRole.consonant), GlyphPiece('င်္', GlyphRole.coda), GlyphPiece('ဂ', GlyphRole.consonant)]);
      expect(MyScript.pieces('သောင့်'), const [GlyphPiece('သ', GlyphRole.consonant), GlyphPiece('ော', GlyphRole.vowel), GlyphPiece('င်', GlyphRole.coda), GlyphPiece('့', GlyphRole.tone)]);
      expect(MyScript.pieces('တော်'), const [GlyphPiece('တ', GlyphRole.consonant), GlyphPiece('ော်', GlyphRole.vowel)]);
      expect(MyScript.pieces('လုံ').last, const GlyphPiece('ံ', GlyphRole.coda));
    });
    test('역할 한 줄', () {
      expect(MyScript.caption('လက်'), contains('짧게 끊는 소리'));
      expect(MyScript.caption('ကျေး'), allOf(contains('높고 긴 성조'), contains('ㅑ 계열')));
      expect(MyScript.caption('နှစ်'), contains('숨 섞인 소리'));
      expect(MyScript.caption('သွား'), contains('ㅗ/ㅜ 계열'));
      expect(MyScript.caption('လာ'), contains('아'));
    });
  });

  group('글자 조립 시트', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
      await LearnerPrefs.load();
      await AchievementService.instance.load();
      await DialogueService.instance.ensureLoaded();
    });

    for (final size in const [Size(1024, 1366), Size(390, 844)]) {
      testWidgets('넘침 없음 ${size.width.toInt()}x${size.height.toInt()}', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final d = DialogueService.instance.all.first;
        // 가장 긴 턴으로
        final turn = d.turns.reduce((a, b) => a.tl.length >= b.tl.length ? a : b);
        late BuildContext ctx;
        await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: Scaffold(body: Builder(builder: (c) {
          ctx = c;
          return const SizedBox.expand();
        }))));
        GlyphSheet.show(ctx, d, turn);
        await t.pump(const Duration(milliseconds: 600));
        expect(find.byType(GlyphSheet), findsOneWidget);
        expect(t.takeException(), isNull);
        expect(AchievementService.instance.glyphsSeen, greaterThan(0));
      });
    }
  });
}
