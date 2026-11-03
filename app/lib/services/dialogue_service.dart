import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'learner_prefs.dart';

/// 회화 리더(일본어앱 시안 02 「만화책 읽기형」)용 회화 모델 — 2026-11-02, 일본어앱 `dialogue_service.dart` 를 옮김.
///
/// 미얀마어앱(2026-11-03): 지금 데이터는 `assets/data/dialogues/L1.json`(R1 draft 7편 × 8턴) 하나뿐이라 그것을 그대로 읽어 이 모양으로 바꾼다.
/// 회화 콘텐츠는 바꾸지 않는다(사용자 지시 2026-11-02 "회화는 아직 하지마") — 새 구조(R0~R4·주제별 편 파일)는 회화 작성이 풀리면.
/// 칸: tl = 미얀마어(데이터의 `es` 칸 — 템플릿에서 온 이름), gloss = 단어별 뜻(아직 없음), rd = 한글 독음, ko = 한국어.
/// 화자: A = 학습자(남, 데이터 이름 민수) → 프로필 이름·성별, B = 수수(여, 데이터 성별 고정).
/// 글자 조립 시트는 `widgets/glyph_sheet.dart`(시안 my-01 ①). 남/여 말투 칩(ခင်ဗျာ↔ရှင် 등)은 성별판 데이터가 없어 아직 숨김.
/// 문장 어절 한 개(턴 `lemmas`, `tools/add_lemmas.py`): 표면형·기본형(미얀마어는 활용이 없어 = 표면형)·라틴 읽기(그림 단어 목록, 없으면 '').
class Lemma {
  final String surface, base, reading;
  const Lemma(this.surface, this.base, this.reading);
}

class DialogueTurn {
  final int num;
  final String speaker; // A·B
  final String tl;
  final String gloss;
  final String rd;
  final String ko;
  final String note;
  final List<String> tags;
  final String? art; // 장면 그림 URL(나중에 채움)
  final bool isNew; // 반전 턴(데이터 `twist`) — 지금은 표시만
  final List<Lemma> lemmas; // 문장 어절(표면형·기본형·읽기) — 단어장 연결(2026-11-04)
  const DialogueTurn({
    this.isNew = false,
    required this.num,
    required this.speaker,
    required this.tl,
    required this.gloss,
    required this.rd,
    required this.ko,
    required this.note,
    required this.tags,
    this.art,
    this.lemmas = const [],
  });

  factory DialogueTurn.fromL1(Map<String, dynamic> j) => DialogueTurn(
        num: j['num'] as int? ?? 0,
        speaker: j['speaker'] as String? ?? 'A',
        tl: j['es'] as String? ?? j['tl'] as String? ?? '',
        gloss: j['gloss'] as String? ?? '',
        rd: j['rd'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
        note: j['note'] as String? ?? '',
        isNew: j['twist'] == true,
        tags: (j['tags'] as List?)?.cast<String>() ?? const [],
        art: j['art'] as String?,
        lemmas: [for (final l in (j['lemmas'] as List? ?? const [])) if (l is List && l.length >= 2) Lemma('${l[0]}', '${l[1]}', l.length > 2 ? '${l[2]}' : '')],
      );

  /// 그림 조회용 핵심 단어 후보: 미얀마어 문장의 낱말(우리 데이터는 낱말 사이를 띄어 쓴다). 긴 것부터.
  List<String> get pictureWords {
    final ws = tl
        .split(RegExp(r'[\s။၊?!.,()]+'))
        .where((w) => w.runes.length >= 2 && !w.contains('{'))
        .toSet()
        .toList()
      ..sort((a, b) => b.runes.length.compareTo(a.runes.length));
    return ws;
  }
}

class Dialogue {
  final String id;
  final String region; // 편의 절벽 구간(R1). 없으면 파일 레벨 이름(L1)
  final String island; // 주제
  final String title;
  final String emoji;
  final String scene;
  final Map<String, String> speakers;
  final Map<String, String> genders;
  final List<String> expressions;
  final List<DialogueTurn> turns;
  final String? art;
  const Dialogue({
    required this.id,
    required this.region,
    required this.island,
    required this.title,
    required this.emoji,
    required this.scene,
    required this.speakers,
    required this.genders,
    required this.expressions,
    required this.turns,
    this.art,
  });

  /// 화자 표시 이름. `{name}` 자리는 학습자 이름(없으면 「나」).
  String speakerName(String sp) {
    final raw = speakers[sp] ?? sp;
    if (raw.contains('{name}')) return LearnerPrefs.name.value.isNotEmpty ? LearnerPrefs.name.value : '나';
    return raw.replaceAll(RegExp(r'[{}]'), '');
  }

  /// 목소리 성별 — A(학습자)는 지금 남자 목소리 고정(사용자 승인 기본값 2026-11-03: 데이터 A 줄이 남성 말투 ကျွန်တော်·ခင်ဗျာ 라서),
  /// 그 밖(B 수수 여)은 데이터의 성별.
  /// TODO: 성별판(여성 말투) 데이터가 생기면 A 는 프로필 성별(`LearnerPrefs.gender.value`)로 되돌린다.
  String voiceGender(String sp) => sp == 'A' ? 'male' : (genders[sp] ?? LearnerPrefs.voiceGender(sp));
}

class DialogueService {
  DialogueService._();
  static final DialogueService instance = DialogueService._();

  static const islands = ['survival', 'friends', 'love', 'life', 'travel', 'culture', 'work', 'study'];
  static const islandKo = {
    'survival': '서바이벌',
    'friends': '친구',
    'love': '사랑',
    'life': '생활',
    'travel': '여행',
    'culture': '문화',
    'work': '일',
    'study': '학업',
  };
  static const islandEmoji = {
    'survival': '🆘',
    'friends': '🤝',
    'love': '💘',
    'life': '🏠',
    'travel': '✈️',
    'culture': '🎬',
    'work': '💼',
    'study': '🎓',
  };
  static const levelKo = {'L1': '이야기', 'R0': '왕초보', 'R1': '초보', 'R2': '중급', 'R3': '고급', 'R4': '최상급'};
  static const _prefLast = 'dialogue_last';

  final List<Dialogue> _all = [];
  Future<void>? _loading;
  String? _lastOpened;
  String? get lastOpenedId => _lastOpened;
  Future<void> setLastOpened(String id) async {
    _lastOpened = id;
    (await SharedPreferences.getInstance()).setString(_prefLast, id);
  }

  /// 여러 화면이 동시에 불러도 한 번만 읽는다(넓은 화면에서 탭이 함께 떠 목록이 두 번 채워지는 경쟁 방지).
  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    _lastOpened = (await SharedPreferences.getInstance()).getString(_prefLast);
    try {
      final j = json.decode(await rootBundle.loadString('assets/data/dialogues/L1.json')) as Map<String, dynamic>;
      final chars = (j['characters'] as Map<String, dynamic>? ?? const {});
      // A = 학습자 → 이름 자리 `{name}`(프로필 이름, 없으면 「나」).
      final names = chars.map((k, v) => MapEntry(k, k == 'A' ? '{name}' : ((v as Map)['name'] ?? k).toString()));
      final genders = chars.map((k, v) => MapEntry(k, ((v as Map)['gender'] ?? 'female').toString()));
      final level = j['level'] as String? ?? 'L1';
      for (final e in (j['episodes'] as List? ?? const [])) {
        final m = e as Map<String, dynamic>;
        final turns = ((m['turns'] as List?) ?? const []).map((t) => DialogueTurn.fromL1(t as Map<String, dynamic>)).toList();
        if (turns.isEmpty) continue;
        _all.add(Dialogue(
          id: '${level}_${m['id']}',
          region: (m['region'] as String?) ?? level, // 우리 데이터는 편마다 절벽 구간(R1)이 적혀 있다
          island: _island(m['domain']), // 데이터의 domain 첫 값(friends·life·travel)
          title: m['title'] as String? ?? m['id'] as String,
          emoji: m['emoji'] as String? ?? '💬',
          scene: (m['scene'] as String?)?.isNotEmpty == true ? m['scene'] as String : (m['scenario'] as String? ?? ''),
          speakers: names,
          genders: genders,
          expressions: const [],
          turns: turns,
        ));
      }
    } catch (_) {}
  }

  static String _island(Object? domain) {
    final ds = (domain is List ? domain : const []).map((e) => e.toString());
    for (final d in ds) {
      if (islands.contains(d)) return d;
    }
    return 'life';
  }

  Dialogue? byId(String id) => _all.where((d) => d.id == id).firstOrNull;
  List<Dialogue> get all => List.unmodifiable(_all);
  List<String> get regions => _all.map((d) => d.region).toSet().toList();

  List<Dialogue> list({String? region, String? island}) =>
      _all.where((d) => (region == null || d.region == region) && (island == null || d.island == island)).toList();

  List<String> islandsOf(String region) {
    final has = _all.where((d) => d.region == region).map((d) => d.island).toSet();
    return islands.where(has.contains).toList();
  }

  int count(String region) => _all.where((d) => d.region == region).length;
}
