import '../core/l10n.dart';
import '../core/embed_env.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import '../core/prefs.dart';

import 'script_sync.dart';
import 'learner_prefs.dart';

/// 회화 리더(일본어앱 시안 02 「만화책 읽기형」)용 회화 모델 — 2026-11-02, 일본어앱 `dialogue_service.dart` 를 옮김.
///
/// 미얀마어앱 새 구조(2026-11-07, 사용자 승인 — `docs/DIALOGUE_WRITER_MY.md`): 편 하나 = 파일 하나
/// `assets/data/dialogues/R<1|2|3>/<island>/<id>.json`. 옛 `L1.json`(draft 7편)은 폐기. 파일 목록은 AssetManifest 로 읽어
/// 편 id 를 코드에 적지 않는다(작가 세션이 편을 계속 더한다). 폴더(주제)마다 pubspec `assets:` 에 등록돼 있어야 번들에 들어간다.
/// 칸: tl = 미얀마어(데이터 `my`), rd = 한글 독음, ko = 한국어, note = 턴 핵심 한 줄, tags(`twist`·`expr:…`), new = 이 턴 첫 단어.
/// 채팅(kind chat) 턴: ui(bubble)·at(시각)·stamp(이모지)·read(읽씹 false).
/// 화자: A = 학습자 — 고정 이름 「알렉스」(데이터 `speakers.A` = အဲလက်စ်, 사용자 결정 2026-11-07 `{name}` 자리표시 폐지; 남녀 공용 이름이라 성별 중립),
/// B·C = 데이터 `speakers` 의 이름(စုစု·မေ·ကိုကို·ဇော် 또는 역할명) — 성별은 이름표(`_nameGender`).
/// 글자 조립 시트는 `widgets/glyph_sheet.dart`(시안 my-01 ①).
/// 문장 어절 한 개(턴 `lemmas`, `tools/add_lemmas.py` — 아직 안 채운 편은 비어 있음): 표면형·기본형·라틴 읽기.
class Lemma {
  final String surface, base, reading;
  final String sense; // 이 문장에서의 뜻(한국어) — 단어장 뜻과 다를 때만(넷째 칸, uk 12-26). 화면에는 trw() 로
  const Lemma(this.surface, this.base, this.reading, [this.sense = '']);
}

class DialogueTurn {
  final int num;
  final String speaker; // A·B·C
  final String tl;
  final String gloss;
  final String rd;
  final String ko;
  final String note;
  final List<String> tags;
  final List<String> newWords; // 데이터 `new` — 이 턴에 처음 나온 단어
  final String? art; // 장면 그림 URL(나중에 채움)
  final bool isNew; // 반전 턴(편 `twist` 번호 또는 태그 `twist`) — 지금은 표시만
  final List<Lemma> lemmas; // 문장 어절(표면형·기본형·읽기) — 단어장 연결(2026-11-04)
  final String ui; // 채팅 편: 'bubble', 그 밖 ''
  final String at; // 채팅 편: 보낸 시각 "21:03"
  final String stamp; // 채팅 편: 이모지 스탬프
  final bool read; // 채팅 편: false = 읽씹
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
    this.newWords = const [],
    this.art,
    this.lemmas = const [],
    this.ui = '',
    this.at = '',
    this.stamp = '',
    this.read = true,
  });

  /// 편 파일의 턴 한 개(`DIALOGUE_WRITER_MY.md` 「편 JSON」). [twist] = 편의 반전 턴 번호.
  factory DialogueTurn.fromJson(Map<String, dynamic> j, {int? twist}) {
    final n = _int(j['num']) ?? 0;
    final tags = _strings(j['tags']);
    return DialogueTurn(
      num: n,
      speaker: j['speaker'] as String? ?? 'A',
      tl: j['my'] as String? ?? j['tl'] as String? ?? j['es'] as String? ?? '',
      gloss: j['gloss'] as String? ?? '',
      rd: j['rd'] as String? ?? '',
      ko: j['ko'] as String? ?? '',
      note: j['note'] as String? ?? '',
      isNew: tags.contains('twist') || (twist != null && twist == n) || j['twist'] == true,
      tags: tags,
      newWords: _strings(j['new']),
      art: j['art'] as String?,
      lemmas: [for (final l in (j['lemmas'] as List? ?? const [])) if (l is List && l.length >= 2) Lemma('${l[0]}', '${l[1]}', l.length > 2 ? '${l[2]}' : '', l.length > 3 ? '${l[3]}' : '')],
      ui: j['ui'] as String? ?? '',
      at: j['at'] as String? ?? '',
      stamp: j['stamp'] as String? ?? '',
      read: j['read'] != false,
    );
  }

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

int? _int(Object? v) => v is int ? v : (v is double ? v.toInt() : int.tryParse('$v'));

List<String> _strings(Object? v) => v is List ? v.where((e) => e != null).map((e) => e.toString()).toList() : const [];

class Dialogue {
  final String id;
  final String region; // 절벽 구간 R1·R2·R3
  final String island; // 주제(survival·friends·love·life·travel·culture·work)
  final String kind; // survival · short · long · chat
  final String title;
  final String emoji;
  final String scene;
  final Map<String, String> speakers;
  final Map<String, String> genders;
  final List<String> expressions;
  final List<DialogueTurn> turns;
  final String? art;
  final int? twist; // 반전 턴 번호
  final String twistType; // chaos · slip · reveal · emotion · ignore
  final List<String> flags;
  final String status; // draft → 검수 뒤 바뀜
  final String gender; // 학습자판: '' = 남녀 공용(옛 편) · 'm' = 알렉스판 · 'f' = 스텔라판(새 회화, 사용자 12-02·12-03)
  final bool free; // 이용권 없이 열리는 편(편 파일 `free` — L1 절반 · L2·L3 여행 다섯 편씩, 사용자 12-03)
  /// 묶음 이름(편 파일 `series`) — 값이 있는 편(「토크버스 필수 회화」)은 회화 목록 맨 위 줄에 「★ 필수」 뱃지와 함께.
  /// 서버 원고에서 값을 넣고 빼면 빌드 없이 올라가고 내려간다(편 id 를 코드에 두지 않는다, 12-14 TV_ESSENTIAL_ROLLOUT).
  final String series;
  bool get essential => series.isNotEmpty;
  const Dialogue({
    required this.id,
    required this.region,
    required this.island,
    this.kind = 'short',
    required this.title,
    required this.emoji,
    required this.scene,
    required this.speakers,
    required this.genders,
    required this.expressions,
    required this.turns,
    this.art,
    this.twist,
    this.twistType = '',
    this.flags = const [],
    this.status = 'draft',
    this.free = false,
    this.gender = '',
    this.series = '',
  });

  /// 편 파일 하나. 턴이 없으면 null.
  static Dialogue? fromJson(Map<String, dynamic> m, {String? fallbackId}) {
    final twist = _int(m['twist']);
    final turns = [for (final t in (m['turns'] as List? ?? const [])) if (t is Map) DialogueTurn.fromJson(t.cast<String, dynamic>(), twist: twist)];
    if (turns.isEmpty) return null;
    final id = (m['id'] as String?)?.isNotEmpty == true ? m['id'] as String : (fallbackId ?? '');
    final speakers = <String, String>{
      for (final e in ((m['speakers'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}',
    };
    if (!speakers.containsKey('A')) speakers['A'] = DialogueService.learnerNameMy;
    for (final t in turns) {
      speakers.putIfAbsent(t.speaker, () => t.speaker);
    }
    final genders = {for (final e in speakers.entries) e.key: e.key == 'A' ? 'male' : DialogueService.nameGender(e.value)};
    return Dialogue(
      id: id,
      region: (m['region'] as String?) ?? 'R1',
      island: DialogueService.islands.contains(m['island']) ? m['island'] as String : DialogueService._island(m['domain']),
      kind: m['kind'] as String? ?? 'short',
      title: m['title'] as String? ?? id,
      emoji: m['emoji'] as String? ?? '💬',
      scene: m['scene'] as String? ?? '',
      speakers: speakers,
      genders: genders,
      expressions: _strings(m['expressions']),
      turns: turns,
      twist: twist,
      twistType: m['twist_type'] as String? ?? '',
      flags: _strings(m['flags']),
      status: m['status'] as String? ?? 'draft',
      free: m['free'] == true,
      gender: m['gender'] == 'f' ? 'f' : (m['gender'] == 'm' ? 'm' : ''),
      series: m['series'] is String ? (m['series'] as String).trim() : '',
    );
  }

  /// 화면에 보일 장면 설명 — 원고의 「A」(학습자 표시)를 이름 「알렉스」로(일본어앱 b9685e1, 2026-11-19).
  /// 다른 화면 언어에서는 번역문의 관사 "A" 를 이름으로 바꾸지 않도록 화살표 앞의 A 만 바꾼다.
  String get sceneShown => scene.replaceAll(
      RegExp(AppLangPrefs.isKo ? r'(?<![A-Za-z])A(?![A-Za-z])' : r'(?<![A-Za-z])A(?=\s*[→↔])'), learnerKo);

  /// 학습자 이름(화면) — 스텔라판이면 스텔라.
  String get learnerKo => gender == 'f' ? tr('스텔라') : tr('알렉스');

  /// 화자 표시 이름. A(학습자)는 고정 이름 「알렉스」(데이터 အဲလက်စ် 를 화면에서는 한글로), 옛 `{name}` 자리표시가 남아 있어도 같다.
  String speakerName(String sp) {
    final raw = speakers[sp] ?? sp;
    if (sp == 'A' || raw.contains('{name}')) return learnerKo;
    return switch (raw) {
      // 고정 인물 이름은 데이터에 미얀마 글자로 적혀 있다 — 화면에서는 화면 언어 글자로(알렉스와 같게)
      'ကိုကို' => tr('코코'),
      'စုစု' => tr('수수'),
      'မေ' => tr('메'),
      'ဇော်' => tr('조'),
      _ => trc(raw.replaceAll(RegExp(r'[{}]'), '')), // 조연 이름은 한글(도 틴틴 …, 표 data/newdlg/names/names.tsv) — 다른 화면 언어는 회화 뜻풀이 묶음에서
    };
  }

  /// 목소리 성별 — A(학습자)는 지금 남자 목소리 고정(사용자 승인 기본값 2026-11-03: 데이터 A 줄이 남성 말투 ကျွန်တော်·ခင်ဗျာ 라서),
  /// 그 밖(B·C)은 화자 이름표(`DialogueService.nameGender`).
  /// TODO: 성별판(여성 말투) 데이터가 생기면 A 는 프로필 성별(`LearnerPrefs.gender.value`)로 되돌린다.
  String voiceGender(String sp) => sp == 'A' ? (gender == 'f' ? 'female' : 'male') : (genders[sp] ?? LearnerPrefs.voiceGender(sp));
}

class DialogueService {
  DialogueService._();
  static final DialogueService instance = DialogueService._();

  static const assetRoot = 'assets/data/dialogues/';
  /// 학습자 A 의 고정 이름 — 데이터(미얀마어 표기)·화면(한글). tools/check_dialogues.py `LEARNER_NAME`, tools/rd_my.py 예외 사전과 같은 값.
  static const learnerNameMy = 'အဲလက်စ်';
  static const learnerNameKo = '알렉스';
  static const learnerNameKoF = '스텔라';
  static const regionOrder = ['R1', 'R2', 'R3'];
  static const defaultRegion = 'R1';

  /// 주제 순서(홈 목록·성과 데스크 공용).
  static const islands = ['survival', 'friends', 'love', 'life', 'travel', 'culture', 'work'];
  static const islandKo = {
    'survival': '서바이벌',
    'friends': '친구',
    'love': '사랑',
    'life': '생활',
    'travel': '여행',
    'culture': '문화',
    'work': '일',
  };
  static const islandEmoji = {
    'survival': '🆘',
    'friends': '🤝',
    'love': '💘',
    'life': '🏠',
    'travel': '✈️',
    'culture': '🎬',
    'work': '💼',
  };
  static const levelKo = {'R0': '왕초보', 'R1': '초급', 'R2': '중급', 'R3': '고급'};

  /// 화면에 내는 급·주제 이름 — 문구 뽑기 도구(tools/i18n/extract_ui.py)가 잡도록 tr('…') 글자 그대로 적는다(uk 리뷰 12-08: 영어 화면에 「초급」「서바이벌」이 남음).
  static String levelName(String r) => switch (r) {
        'R0' => tr('왕초보'),
        'R1' => tr('초급'),
        'R2' => tr('중급'),
        'R3' => tr('고급'),
        _ => stageLabel(r),
      };
  static String islandName(String i) => switch (i) {
        'survival' => tr('서바이벌'),
        'friends' => tr('친구'),
        'love' => tr('사랑'),
        'life' => tr('생활'),
        'travel' => tr('여행'),
        'culture' => tr('문화'),
        'work' => tr('일터'),
        'study' => tr('공부'),
        _ => i,
      };

  /// 화면 이름(사용자 11-29 「Level 약자로 통일」, ~/talkverse/VI_STANDARD.md §1): 회화 단계는 번호 그대로 R1→L1. 내부 키 R1·r1_·R1/ 는 그대로.
  static String stageLabel(String r) => RegExp(r'^R\d+$').hasMatch(r) ? 'L${r.substring(1)}' : r;

  /// 절벽 구간 R1~R5 → 화면 이름 L0·L0·L1·L2·L3 — L0A·L0B 구분은 화면에서 뺐다(사용자 12-03 「L0A L0B → L0 로 통합」, 베트남어 458595c).
  /// 내부 키(R1·R2 — 단어표 `region`, 학습 기록)는 그대로 두고 이름만 합친다. 미얀마어 단어표는 R1~R3 뿐.
  static const kCliffNames = ['L0', 'L0', 'L1', 'L2', 'L3'];
  static String cliffLabel(String r) => RegExp(r'^R[1-5]$').hasMatch(r) ? kCliffNames[int.parse(r.substring(1)) - 1] : r;

  /// 절벽 구간의 단계 번호(R1·R2 → 0, R3 → 1 …). 구간 밖(보충·회화)은 null.
  static int? cliffStage(String? r) => r != null && RegExp(r'^R[1-5]$').hasMatch(r) ? int.parse(kCliffNames[int.parse(r.substring(1)) - 1].substring(1)) : null;

  /// 회화 구간의 단계 번호(R1 → 1 …). 모르는 값은 null.
  static int? stageNo(String r) => RegExp(r'^R\d+$').hasMatch(r) ? int.parse(r.substring(1)) : null;

  /// 화자 이름 → 목소리 성별. 고정 인물(`docs/CHARACTERS.md`) + 역할명(직원·기사·상인·스님 … 은 남자, 여성 낱말이 들어가거나 이름 앞이 도(ဒေါ်)·마(မ) 면 여자).
  static const _nameGender = {'စုစု': 'female', 'မေ': 'female', 'ကိုကို': 'male', 'ဇော်': 'male'};
  static final _femaleRole = RegExp('어머니|할머니|언니|누나|이모|아주머니|여|^(도|마) ');
  static String nameGender(String name) {
    final n = name.replaceAll(RegExp(r'[{}]'), '').trim();
    return _nameGender[n] ?? (_femaleRole.hasMatch(n) ? 'female' : 'male');
  }

  static const _prefLast = 'dialogue_last';

  final List<Dialogue> _all = [];
  Future<void>? _loading;
  bool _loaded = false;
  bool _stale = false;
  int _gen = 0;

  /// 읽기가 끝났는지(화면이 스피너 없이 바로 그릴 수 있는지).
  bool get isLoaded => _loaded;
  String? _lastOpened;
  String? get lastOpenedId => _lastOpened;
  Future<void> setLastOpened(String id) async {
    _lastOpened = id;
    (await Prefs.getInstance()).setString(_prefLast, id);
  }

  /// 여러 화면이 동시에 불러도 한 번만 읽는다(넓은 화면에서 탭이 함께 떠 목록이 두 번 채워지는 경쟁 방지).
  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    _lastOpened = (await Prefs.getInstance()).getString(_prefLast);
    do {
      _stale = false;
      await _readAll();
    } while (_stale); // 읽는 사이에 화면 언어·성별·서버 원고가 바뀌었으면 다시
    _loaded = true;
    // 켤 때 서버 확인이 실패했으면 한 번 더. 새 판이 적용되면 embed.dart 가 번역 묶음을 다시 읽고 [reloadGloss] 를 부른다.
    ScriptSync.instance.refresh().ignore();
  }

  /// 화면 언어가 바뀌어 뜻풀이를 다시 읽는다. 학습자 성별이 바뀌어 판을 다시 고를 때도 쓴다.
  Future<void> reloadGloss() async {
    if (!_loaded) {
      _stale = true; // 처음 읽는 중이면 끝나고 다시 읽는다
      return;
    }
    if (await _readAll()) revision.value++;
  }

  /// 원고가 서버 판으로 바뀌어 다시 읽힐 때마다 오른다.
  final ValueNotifier<int> revision = ValueNotifier(0);

  /// 앱 안 편 + 서버에서 받은 새 편 − 서버에서 빠진 편. 각 파일은 덮어쓴 판이 있으면 그것([ScriptSync]).
  /// 더 늦게 시작한 읽기가 있으면 버리고 false.
  Future<bool> _readAll() async {
    final gen = ++_gen;
    final loaded = await _read(translate: true);
    if (gen != _gen) return false;
    _all
      ..clear()
      ..addAll(loaded);
    return true;
  }

  /// 뜻을 번역하지 않은(한국어) 편 — DB 에 넣을 때(SeedLoader). 화면용 목록은 건드리지 않는다.
  Future<List<Dialogue>> readKo() => _read(translate: false);

  Future<List<Dialogue>> _read({required bool translate}) async {
    final sync = ScriptSync.instance;
    await sync.init();
    const data = 'assets/data/';
    final rels = <String>{
      for (final k in await episodeAssetKeys()) k.substring(data.length),
      ...episodeKeysFrom(sync.added.map((p) => assetPath('$data$p'))).map((k) => k.substring(data.length)),
    }..removeAll(sync.removed);
    final loaded = <Dialogue>[];
    for (final rel in rels) {
      try {
        final raw = json.decode(await sync.load(rel)) as Map<String, dynamic>;
        final j = translate ? gloss(raw) : raw;
        final d = Dialogue.fromJson(j, fallbackId: rel.split('/').last.replaceAll('.json', ''));
        // 학습자판이 나뉜 편은 프로필 성별에 맞는 판만(알렉스판 / 스텔라판)
        if (d != null && (d.gender.isEmpty || d.gender == (LearnerPrefs.isFemale ? 'f' : 'm'))) loaded.add(d);
      } catch (_) {
        // 깨진 편 하나가 전체를 막지 않게 — 작성 중인 파일은 건너뛴다(tools/check_dialogues.py 가 잡는다)
      }
    }
    loaded.sort(compare);
    return loaded;
  }

  /// 번들 안 편 파일 경로(`assets/data/dialogues/R*/…/*.json`) — AssetManifest 에서. 매니페스트를 못 읽으면 빈 목록.
  /// 통합 앱이면 매니페스트 키에 `packages/burmese_universe/` 가 붙어 온다 — 접두를 뗀 앱 기준 경로를 돌려주고, 읽을 때 [assetPath] 로 다시 붙인다.
  static Future<List<String>> episodeAssetKeys() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      return episodeKeysFrom(manifest.listAssets());
    } catch (_) {
      return const [];
    }
  }

  /// 매니페스트 키 목록 → 편 파일 경로(앱 기준, 정렬). 시험에서 통합 모드 접두 처리를 확인하는 자리.
  static List<String> episodeKeysFrom(Iterable<String> manifestKeys) => manifestKeys
      .map(unpackAsset)
      .whereType<String>()
      .where((k) => k.startsWith('${assetRoot}R') && k.endsWith('.json') && k.split('/').length == 6)
      .toList()
    ..sort();

  /// 정렬: 구간(R1→R3) → 주제 순서 → 편 id(숫자는 수로: a2 < a10).
  static int compare(Dialogue a, Dialogue b) {
    final r = _rank(regionOrder, a.region).compareTo(_rank(regionOrder, b.region));
    if (r != 0) return r;
    final i = _rank(islands, a.island).compareTo(_rank(islands, b.island));
    if (i != 0) return i;
    return _natural(a.id, b.id);
  }

  static int _rank(List<String> order, String v) {
    final i = order.indexOf(v);
    return i < 0 ? order.length : i;
  }

  static final _chunk = RegExp(r'\d+|\D+');
  static int _natural(String a, String b) {
    final xs = _chunk.allMatches(a).map((m) => m[0]!).toList();
    final ys = _chunk.allMatches(b).map((m) => m[0]!).toList();
    for (var i = 0; i < xs.length && i < ys.length; i++) {
      final x = int.tryParse(xs[i]), y = int.tryParse(ys[i]);
      final c = (x != null && y != null) ? x.compareTo(y) : xs[i].compareTo(ys[i]);
      if (c != 0) return c;
    }
    return xs.length.compareTo(ys.length);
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

  /// 편이 있는 구간(R1→R3 순).
  List<String> get regions {
    final has = _all.map((d) => d.region).toSet();
    return [...regionOrder.where(has.contains), ...has.where((r) => !regionOrder.contains(r)).toList()..sort()];
  }

  /// 기본 구간: R1(없으면 편이 있는 첫 구간).
  String get defaultLevel => regions.contains(defaultRegion) ? defaultRegion : (regions.firstOrNull ?? defaultRegion);

  List<Dialogue> list({String? region, String? island}) =>
      _all.where((d) => (region == null || d.region == region) && (island == null || d.island == island)).toList();

  /// 「토크버스 필수 회화」 편 — 구간 순, 그 안에서 편 id 순.
  List<Dialogue> get essentials => _all.where((d) => d.essential).toList()
    ..sort((a, b) {
      final r = regionOrder.indexOf(a.region).compareTo(regionOrder.indexOf(b.region));
      return r != 0 ? r : a.id.compareTo(b.id);
    });

  /// 주제 줄의 편(필수 편은 맨 위 줄에만 — 주제 줄에서는 뺀다).
  List<Dialogue> topicList(String region, String island) => list(region: region, island: island).where((d) => !d.essential).toList();

  List<String> islandsOf(String region) {
    final has = _all.where((d) => d.region == region && !d.essential).map((d) => d.island).toSet();
    return islands.where(has.contains).toList();
  }

  int count(String region) => _all.where((d) => d.region == region).length;

  /// 전체 턴 수(진행 화면 「회화 턴」 분모).
  int get turnTotal => _all.fold(0, (n, d) => n + d.turns.length);
}
