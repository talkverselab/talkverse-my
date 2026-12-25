import 'dart:math';

import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../services/tts_service.dart';

/// 외국어(영어에서 온) 단어 퀴즈 복습 — 일본어앱 gairaigo_quiz_screen 의 미얀마어판(2026-11-19).
/// 두 꼴 — 표기(영어·뜻을 보고 바르게 쓴 미얀마 글자 고르기)와 뜻 고르기, 보기 1~4.
/// 표기 문제의 틀린 보기는 규칙을 어긴 꼴(성조 부호 း·့ 빼거나 넣기, 받침 자음 바꾸기, 유기음·유성음 바꾸기)로 만든다.
/// 틀린 단어는 다음 복습에 먼저.
const int kGairaigoQuizSize = 10;
const String _kWrong = 'gairaigo_quiz_wrong';

class GQWord {
  final String my, en, ko;
  const GQWord(this.my, this.en, this.ko);
}

/// 서로 헷갈리기 쉬운 자음(무기음·유기음·유성음).
const _swapGroups = [
  ['က', 'ခ', 'ဂ'],
  ['စ', 'ဆ', 'ဇ'],
  ['တ', 'ထ', 'ဒ'],
  ['ပ', 'ဖ', 'ဗ', 'ဘ'],
];

/// 받침 자리에서 서로 바꿔 보는 자음(뒤에 ် 가 붙는 자리).
const _finals = ['က', 'တ', 'ပ', 'န', 'မ', 'င'];

/// 뜻이 하나라도 겹치는가(「차 · 버스」와 「버스」) — 한 문제의 보기에 같이 나오면 답이 둘이 된다. 괄호 속 풀이는 빼고 견준다.
bool sharesMeaning(String a, String b) {
  Set<String> parts(String s) => {
        for (final p in s.replaceAll(RegExp(r'[(（].*?[)）]'), '').split(RegExp(r'[,;·/、，；]'))) if (p.trim().isNotEmpty) p.trim().toLowerCase(),
      };
  return a == b || parts(a).intersection(parts(b)).isNotEmpty;
}

/// 규칙을 어긴 꼴들(실제 단어와 겹치는 것은 뺀다).
List<String> gairaigoMisspellings(String my, Set<String> real) {
  final c = my.runes.map(String.fromCharCode).toList();
  final out = <String>{};
  for (var i = 0; i < c.length; i++) {
    final ch = c[i];
    final next = i + 1 < c.length ? c[i + 1] : '';
    // 성조 부호 း · ့ — 빼거나 서로 바꾸기
    if (ch == 'း' || ch == '့') {
      out.add(([...c]..removeAt(i)).join());
      out.add(([...c]..[i] = ch == 'း' ? '့' : 'း').join());
      continue;
    }
    // 받침(자음 + ်) — 다른 받침 자음으로
    if (next == '်' && _finals.contains(ch)) {
      for (final f in _finals) {
        if (f != ch) out.add(([...c]..[i] = f).join());
      }
      continue;
    }
    // 첫 자음 등 — 무기·유기·유성 바꾸기
    for (final g in _swapGroups) {
      if (g.contains(ch)) {
        for (final o in g) {
          if (o != ch) out.add(([...c]..[i] = o).join());
        }
      }
    }
  }
  // 마지막 음절에 း 붙이기(없을 때)
  if (!my.endsWith('း') && !my.endsWith('့') && !my.endsWith('်')) out.add('$myး');
  return out.where((s) => s != my && s.isNotEmpty && !real.contains(s)).toList();
}

class _Q {
  final GQWord w;
  final bool spelling; // true = 표기, false = 뜻
  final List<String> options;
  const _Q(this.w, this.spelling, this.options);
  String get answer => spelling ? w.my : w.ko;
}

class GairaigoQuizScreen extends StatefulWidget {
  final List<GQWord> words;
  final int? seed;
  const GairaigoQuizScreen({super.key, required this.words, this.seed});
  @override
  State<GairaigoQuizScreen> createState() => _GairaigoQuizScreenState();
}

class _GairaigoQuizScreenState extends State<GairaigoQuizScreen> {
  late final _rnd = Random(widget.seed);
  List<_Q>? _qs;
  int _i = 0;
  String? _picked;
  int _right = 0;
  final List<GQWord> _missed = [];

  @override
  void initState() {
    super.initState();
    _build();
  }

  Future<void> _build() async {
    final p = await Prefs.getInstance();
    final wrong = (p.getStringList(_kWrong) ?? const []).toSet();
    final uniq = <String, GQWord>{for (final w in widget.words) w.my: w}.values.toList()..shuffle(_rnd);
    uniq.sort((a, b) => (wrong.contains(b.my) ? 1 : 0) - (wrong.contains(a.my) ? 1 : 0));
    final picked = uniq.take(kGairaigoQuizSize).toList()..shuffle(_rnd);
    final real = {for (final w in widget.words) w.my};
    final qs = <_Q>[];
    for (var k = 0; k < picked.length; k++) {
      final w = picked[k];
      final miss = (gairaigoMisspellings(w.my, real)..shuffle(_rnd)).take(3).toList();
      if (k.isEven && miss.length == 3) {
        qs.add(_Q(w, true, [w.my, ...miss]..shuffle(_rnd)));
      } else {
        final others = ({for (final o in uniq) if (!sharesMeaning(o.ko, w.ko)) o.ko}.toList()..shuffle(_rnd)).take(3);
        qs.add(_Q(w, false, [w.ko, ...others]..shuffle(_rnd)));
      }
    }
    if (mounted) setState(() => _qs = qs);
  }

  Future<void> _record(String my, bool ok) async {
    final p = await Prefs.getInstance();
    final s = (p.getStringList(_kWrong) ?? const []).toSet();
    ok ? s.remove(my) : s.add(my);
    await p.setStringList(_kWrong, s.toList());
  }

  void _again() => setState(() {
        _qs = null;
        _i = 0;
        _picked = null;
        _right = 0;
        _missed.clear();
        _build();
      });

  @override
  Widget build(BuildContext context) {
    final qs = _qs;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('퀴즈 복습'))),
      body: qs == null
          ? const Center(child: CircularProgressIndicator())
          : _i >= qs.length
              ? _summary(qs.length)
              : _question(qs[_i], qs.length),
    );
  }

  Widget _summary(int n) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🎉', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 10),
            Text(trf('{0}문제 중 {1}개 맞힘', [n, _right]), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
            if (_missed.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(tr('틀린 단어 — 다음 복습에 먼저 나와요'), style: const TextStyle(fontSize: 12, color: AppColors.sumiLight)),
              const SizedBox(height: 6),
              for (final w in _missed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('${w.my}  ${w.en} · ${w.ko}',
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.6)),
                ),
            ],
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              OutlinedButton(key: const ValueKey('gq-again'), onPressed: _again, child: Text(tr('한 번 더'))),
              const SizedBox(width: 10),
              FilledButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.sumi),
                  child: Text(tr('나가기'))),
            ]),
          ]),
        ),
      );

  Widget _question(_Q q, int n) {
    final w = q.w;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${tr(q.spelling ? '표기' : '뜻')} · ${_i + 1} / $n', style: const TextStyle(fontSize: 12, color: AppColors.sumiLight)),
        const SizedBox(height: 14),
        Text(
          q.spelling ? '${w.en} · ${w.ko}' : w.my,
          key: const ValueKey('gq-stem'),
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.sumi, height: 1.6),
        ),
        const SizedBox(height: 8),
        Text(q.spelling ? tr('미얀마 글자로 바르게 쓴 것을 고르세요.') : tr('뜻으로 맞는 것을 고르세요.'), style: const TextStyle(fontSize: 14, color: AppColors.sumi)),
        if (_picked != null && !q.spelling) ...[
          const SizedBox(height: 4),
          Text(w.en, style: const TextStyle(fontSize: 13, color: AppColors.ai, fontWeight: FontWeight.w700)),
        ],
        const SizedBox(height: 14),
        for (var k = 0; k < q.options.length; k++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton(
              key: ValueKey('gq-opt-$k'),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                backgroundColor: _picked == null
                    ? null
                    : (q.options[k] == q.answer ? const Color(0x3336A35B) : (q.options[k] == _picked ? const Color(0x33D83A3A) : null)),
                side: BorderSide(color: _picked != null && q.options[k] == q.answer ? AppColors.matcha : AppColors.line, width: 1.4),
              ),
              onPressed: _picked != null
                  ? null
                  : () {
                      final ok = q.options[k] == q.answer;
                      TtsService.instance.speak(w.my);
                      _record(w.my, ok);
                      setState(() {
                        _picked = q.options[k];
                        ok ? _right++ : _missed.add(w);
                      });
                    },
              child: Row(children: [
                SizedBox(width: 26, child: Text('${k + 1}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumiLight))),
                Expanded(
                    child: Text(q.options[k],
                        style: TextStyle(fontSize: q.spelling ? 20 : 16, fontWeight: FontWeight.w800, color: AppColors.sumi, height: q.spelling ? 1.6 : 1.3))),
              ]),
            ),
          ),
        if (_picked != null)
          FilledButton(
            key: const ValueKey('gq-next'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.sumi, minimumSize: const Size.fromHeight(48)),
            onPressed: () => setState(() {
              _i++;
              _picked = null;
            }),
            child: Text(tr('다음 →')),
          ),
      ]),
    );
  }
}
