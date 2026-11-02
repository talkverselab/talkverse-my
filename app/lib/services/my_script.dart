/// 미얀마 글자 조립 규칙 — 시안 my-01 §제안 칸 ① 「글자 조립 시트」(사용자 통과 2026-11-03).
///
/// 순수 Dart 규칙표(네트워크·학습 콘텐츠 없음). 문장 → 낱말 → 음절 → 조각(자음·반모음·모음·받침·성조).
///
/// 음절 나누기 규칙: 새 음절은 자음(U+1000–1021, ဿ U+103F)·독립 모음·숫자·기호에서 시작한다. 단,
/// - 그 자음 뒤에 ် (asat, 사이에 ့ 가 끼어도) 또는 ္ (virama) 가 오면 앞 음절의 받침이라 나누지 않는다.
/// - 그 자음 앞이 ္ 이면(겹친 아래 글자) 나누지 않는다.
/// 그래서 킨지(င်္)·겹자음(္) 묶음은 한 카드에 남는다: 'မင်္ဂလာပါ' → ['မင်္ဂ', 'လာ', 'ပါ'],
/// 'ကမ္ဘာ' → ['ကမ္ဘာ']. 겹친 두 글자는 화면에서 한 덩어리(위아래)로 그려져 따로 떼어 보여 줄 수 없기 때문.
/// 문장부호 ။ ၊ 와 미얀마 문자 밖의 글자(…·?·영문 등)는 버린다.
library;

/// 조각의 역할 — 시트에서 색으로 구분한다.
enum GlyphRole { consonant, medial, vowel, coda, tone, other }

class GlyphPiece {
  final String text;
  final GlyphRole role;
  const GlyphPiece(this.text, this.role);

  /// 결합 기호는 점선 원(◌)을 앞에 붙여 보여 준다(예: ◌က်, ◌ျ).
  String get display => role == GlyphRole.consonant || role == GlyphRole.other ? text : '◌$text';

  @override
  bool operator ==(Object other) => other is GlyphPiece && other.text == text && other.role == role;
  @override
  int get hashCode => Object.hash(text, role);
  @override
  String toString() => '${role.name}:$text';
}

class MyScript {
  MyScript._();

  static const int asat = 0x103A; // ်
  static const int virama = 0x1039; // ္
  static const int dotBelow = 0x1037; // ့
  static const int visarga = 0x1038; // း
  static const int anusvara = 0x1036; // ံ

  static bool isConsonant(int c) => (c >= 0x1000 && c <= 0x1021) || c == 0x103F;
  static bool isIndependentVowel(int c) => c >= 0x1023 && c <= 0x102A;
  static bool isDigit(int c) => c >= 0x1040 && c <= 0x1049;
  static bool isSymbol(int c) => c >= 0x104C && c <= 0x104F; // ၌ ၍ ၎ ၏
  static bool isMedial(int c) => c >= 0x103B && c <= 0x103E;
  static bool isVowelSign(int c) => c >= 0x102B && c <= 0x1032;
  static bool isTone(int c) => c == dotBelow || c == visarga;
  static bool isMyanmar(int c) => c >= 0x1000 && c <= 0x109F;
  static bool isPunct(int c) => c == 0x104A || c == 0x104B; // ၊ ။

  /// 자음 i 뒤(사이의 ့ 는 건너뜀)에 ် 또는 ္ 가 오는가 = 받침·겹자음 위 글자.
  static bool _closes(List<int> r, int i) {
    var j = i + 1;
    while (j < r.length && r[j] == dotBelow) {
      j++;
    }
    return j < r.length && (r[j] == asat || r[j] == virama);
  }

  /// 낱말 하나(또는 문장)를 음절로 나눈다.
  static List<String> syllables(String text) {
    final r = text.runes.where((c) => isMyanmar(c) && !isPunct(c)).toList();
    final out = <String>[];
    final cur = StringBuffer();
    for (var i = 0; i < r.length; i++) {
      final c = r[i];
      final prev = i > 0 ? r[i - 1] : -1;
      var start = false;
      if (isConsonant(c)) {
        start = prev != virama && !_closes(r, i);
      } else if (isIndependentVowel(c) || isSymbol(c)) {
        start = true;
      } else if (isDigit(c)) {
        start = !isDigit(prev); // 숫자는 이어진 만큼 한 덩어리
      }
      if (start && cur.isNotEmpty) {
        out.add(cur.toString());
        cur.clear();
      }
      cur.writeCharCode(c);
    }
    if (cur.isNotEmpty) out.add(cur.toString());
    return out;
  }

  /// 문장 → 낱말별 음절 목록. 괄호 안 설명·`{name}` 자리·문장부호는 뺀다.
  static List<List<String>> words(String line) {
    final clean = line.replaceAll(RegExp(r'\([^)]*\)'), ' ').replaceAll(RegExp(r'\{[a-z_]+\}'), ' ');
    return clean.split(RegExp(r'\s+')).map(syllables).where((s) => s.isNotEmpty).toList();
  }

  /// 음절 → 조각. 'ကျေး' → [자음 က, 반모음 ျ, 모음 ေ, 성조 း].
  static List<GlyphPiece> pieces(String syllable) {
    final r = syllable.runes.toList();
    final out = <GlyphPiece>[];
    void add(String t, GlyphRole role, {bool merge = false}) {
      if (merge && out.isNotEmpty && out.last.role == role) {
        out[out.length - 1] = GlyphPiece(out.last.text + t, role);
      } else {
        out.add(GlyphPiece(t, role));
      }
    }

    for (var i = 0; i < r.length; i++) {
      final c = r[i];
      final s = String.fromCharCode(c);
      if (isConsonant(c)) {
        if (_closes(r, i)) {
          // 받침: 자음 + ် (킨지면 + ္). 사이의 ့ 는 성조 조각으로 따로.
          final b = StringBuffer(s);
          var j = i + 1;
          final tones = <int>[];
          while (j < r.length && r[j] == dotBelow) {
            tones.add(r[j]);
            j++;
          }
          b.writeCharCode(r[j]); // ် 또는 ္
          if (r[j] == asat && j + 1 < r.length && r[j + 1] == virama) {
            j++;
            b.writeCharCode(r[j]); // 킨지 င်္
          }
          add(b.toString(), GlyphRole.coda);
          for (final t in tones) {
            add(String.fromCharCode(t), GlyphRole.tone);
          }
          i = j;
        } else {
          add(s, GlyphRole.consonant);
        }
      } else if (isMedial(c)) {
        add(s, GlyphRole.medial);
      } else if (isVowelSign(c)) {
        add(s, GlyphRole.vowel, merge: true);
      } else if (c == anusvara) {
        add(s, GlyphRole.coda); // ံ = 콧소리 받침으로 본다
      } else if (isTone(c)) {
        add(s, GlyphRole.tone);
      } else if (c == asat) {
        // 모음 뒤 ် (ော် 등) → 모음 조각에 붙임, 그 밖은 앞 조각에
        if (out.isEmpty) {
          add(s, GlyphRole.other);
        } else {
          out[out.length - 1] = GlyphPiece(out.last.text + s, out.last.role);
        }
      } else if (c == virama) {
        if (out.isNotEmpty) out[out.length - 1] = GlyphPiece(out.last.text + s, out.last.role);
      } else {
        add(s, GlyphRole.other, merge: isDigit(c));
      }
    }
    return out;
  }

  /// 조각을 「လ + ◌က်」 처럼 잇는다.
  static String piecesLine(List<GlyphPiece> ps) => ps.map((p) => p.display).join(' + ');

  // ── 역할 설명(정적 UI 도움말, 회화 콘텐츠 아님) ──
  static const _stops = {'က်', 'စ်', 'တ်', 'ပ်'};
  static const _nasals = {'င်', 'ဉ်', 'န်', 'မ်', 'ံ'};
  static const _vowels = {
    'ာ': '◌ာ = 모음 「아」',
    'ါ': '◌ါ = 모음 「아」(둥근 꼴)',
    'ိ': '◌ိ = 모음 「이」',
    'ီ': '◌ီ = 모음 「이」(길게)',
    'ု': '◌ု = 모음 「우」',
    'ူ': '◌ူ = 모음 「우」(길게)',
    'ေ': '◌ေ = 모음 「에」',
    'ဲ': '◌ဲ = 모음 「애」',
    'ော': '◌ော = 모음 「어/오」',
    'ေါ': '◌ေါ = 모음 「어/오」',
    'ော်': '◌ော် = 모음 「어/오」(낮은 성조)',
    'ေါ်': '◌ေါ် = 모음 「어/오」(낮은 성조)',
    'ို': '◌ို = 모음 「오」',
  };

  /// 음절 하나의 역할 설명(한 줄). 받침·성조·반모음 설명을 먼저, 없으면 모음 설명.
  static String caption(String syllable) {
    final ps = pieces(syllable);
    final notes = <String>[];
    void note(String s) {
      if (!notes.contains(s)) notes.add(s);
    }

    for (final p in ps) {
      switch (p.role) {
        case GlyphRole.coda:
          if (p.text.endsWith('္') && p.text.startsWith('င')) {
            note('င်္ = 킨지(ㅇ 받침이 위로 올라감)');
          } else if (p.text.endsWith('္')) {
            note('္ = 겹자음(앞 받침 + 아래 글자)');
          } else if (_stops.contains(p.text)) {
            note('받침 ◌${p.text} = 짧게 끊는 소리');
          } else if (_nasals.contains(p.text)) {
            note('받침 ◌${p.text} = 콧소리(ㅇ/ㄴ 비슷)');
          } else if (p.text == 'ည်') {
            note('받침 ◌ည် = 「이/에」로 읽음');
          } else if (p.text == 'ယ်') {
            note('받침 ◌ယ် = 「에」로 읽음');
          } else {
            note('받침 ◌${p.text} = 끝소리');
          }
        case GlyphRole.tone:
          note(p.text == 'း' ? 'း = 높고 긴 성조' : '့ = 짧게 삐걱이는 성조');
        case GlyphRole.medial:
          if (p.text == 'ှ') {
            note('ှ = 숨 섞인 소리');
          } else if (p.text == 'ွ') {
            note('ွ = ㅗ/ㅜ 계열 반모음');
          } else {
            note('ျ/ြ = ㅑ 계열 반모음');
          }
        default:
          break;
      }
    }
    if (notes.isEmpty) {
      for (final p in ps) {
        final v = p.role == GlyphRole.vowel ? _vowels[p.text] : null;
        if (v != null) note(v);
      }
    }
    if (notes.isEmpty && ps.length == 1 && ps.first.role == GlyphRole.consonant) note('자음만 = 모음 「아」가 숨어 있음');
    return notes.join(' · ');
  }
}
