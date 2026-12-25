import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/db/app_database.dart';
import '../services/dialogue_service.dart' show Lemma;
import '../services/word_service.dart';
import 'word_sheet.dart';

/// 문장 한 조각 — 레마가 있으면 표제어 조각, 없으면 문장부호·공백·레마 밖 글자.
class SentencePiece {
  final String text;
  final Lemma? lemma;
  const SentencePiece(this.text, this.lemma);
}

/// 미얀마어 문장을 레마 조각으로 그린다(일본어앱 `selectable_ja_text.dart` 의 미얀마어판, 2026-11-07).
/// 턴 `lemmas` 는 [표면형, 기본형, 읽기] 이고 한 어절이 여러 줄로 나뉠 수 있다(လာတာလဲ → လာ·တာ·လဲ) — 어절 안의 조각마다 따로 누른다.
/// 단어장에 있는 조각 = 밑줄(ai 색) + 탭 → 단어 시트. 없는 조각·문장부호는 탭을 가로채지 않아 바깥(줄 재생·카드 뒤집기)으로 간다.
/// 문장 어디든 길게 누르면 `onLongPress`(글자 조립 시트).
class LemmaSentence extends StatefulWidget {
  final String text;
  final List<Lemma> lemmas;
  final TextStyle style;
  final VoidCallback? onLongPress;
  final VoidCallback? onWord; // 단어 시트를 열기 직전(재생 멈춤 등)
  const LemmaSentence({super.key, required this.text, required this.lemmas, required this.style, this.onLongPress, this.onWord});

  /// 문장을 왼쪽부터 레마 표면형에 맞춰 나눈다. 같은 어절의 줄은 기본형이 표면형을 이어 붙일 때까지 한 어절로 본다.
  static List<SentencePiece> split(String text, List<Lemma> lemmas) {
    final out = <SentencePiece>[];
    var pos = 0;
    var i = 0;
    while (i < lemmas.length) {
      final surface = lemmas[i].surface;
      final at = surface.isEmpty ? -1 : text.indexOf(surface, pos);
      if (at < 0) {
        i++;
        continue;
      }
      if (at > pos) out.add(SentencePiece(text.substring(pos, at), null));
      var c = 0;
      var j = i;
      while (j < lemmas.length && lemmas[j].surface == surface && c < surface.length && lemmas[j].base.isNotEmpty && surface.startsWith(lemmas[j].base, c)) {
        out.add(SentencePiece(lemmas[j].base, lemmas[j]));
        c += lemmas[j].base.length;
        j++;
      }
      if (j == i) {
        out.add(SentencePiece(surface, lemmas[i])); // 기본형이 표면형 조각이 아니면 어절 통째로
        j = i + 1;
      } else if (c < surface.length) {
        out.add(SentencePiece(surface.substring(c), null));
      }
      pos = at + surface.length;
      i = j;
    }
    if (pos < text.length) out.add(SentencePiece(text.substring(pos), null));
    return out;
  }

  @override
  State<LemmaSentence> createState() => _LemmaSentenceState();
}

class _LemmaSentenceState extends State<LemmaSentence> {
  Map<String, WordRow> _words = const {};
  String _loadedFor = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant LemmaSentence old) {
    super.didUpdateWidget(old);
    _load();
  }

  Future<void> _load() async {
    final key = widget.lemmas.map((l) => l.base).join('|');
    if (key == _loadedFor) return;
    _loadedFor = key;
    final found = await WordService.instance.byLemmas(widget.lemmas.map((l) => l.base));
    if (mounted && key == _loadedFor) setState(() => _words = found);
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final gap = SizedBox(width: (style.fontSize ?? 16) * 0.32);
    final children = <Widget>[];
    for (final p in LemmaSentence.split(widget.text, widget.lemmas)) {
      final row = p.lemma == null ? null : _words[p.lemma!.base];
      if (row != null) {
        children.add(GestureDetector(
          onTap: () {
            widget.onWord?.call();
            showWordSheet(context, row, reading: p.lemma!.reading, sense: p.lemma!.sense);
          },
          child: Container(
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.ai, width: 1.2))),
            child: Text(p.text, style: style),
          ),
        ));
        continue;
      }
      final t = p.text.trim();
      if (t.isEmpty) {
        children.add(gap);
        continue;
      }
      if (p.text.startsWith(' ')) children.add(gap);
      children.add(Text(t, style: style));
      if (p.text.endsWith(' ')) children.add(gap);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: widget.onLongPress,
      child: Wrap(crossAxisAlignment: WrapCrossAlignment.end, children: children),
    );
  }
}
