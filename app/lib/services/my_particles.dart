import '../core/l10n.dart';
import '../core/embed_env.dart';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// 「글자와 발음 › 문법 표지 10」 데이터 — tools/particle_examples.py 가 만든 assets/data/letters/particles_my.json.
/// 예문은 기존 회화 편 파일의 짧은 턴, 「낱말 안」은 단어표에서 같은 글자를 품은 내용어.
class ParticleExample {
  final String my, rd, ko;
  const ParticleExample(this.my, this.rd, this.ko);
  factory ParticleExample.fromJson(Map<String, dynamic> j) => ParticleExample(j['my'] as String, j['rd'] as String, j['ko'] as String);
}

class ParticleInWord {
  final String w, rd, ko;
  const ParticleInWord(this.w, this.rd, this.ko);
  factory ParticleInWord.fromJson(Map<String, dynamic> j) => ParticleInWord(j['w'] as String, j['rd'] as String, j['ko'] as String);
}

class MyParticle {
  final String p, rd, roleKo, roleEn, eq;
  final List<ParticleExample> examples;
  final List<ParticleInWord> inWords;
  const MyParticle(this.p, this.rd, this.roleKo, this.roleEn, this.eq, this.examples, this.inWords);
  factory MyParticle.fromJson(Map<String, dynamic> j) => MyParticle(
        j['p'] as String,
        j['rd'] as String,
        j['role_ko'] as String,
        j['role_en'] as String,
        j['eq'] as String,
        [for (final e in j['examples'] as List) ParticleExample.fromJson(e as Map<String, dynamic>)],
        [for (final e in (j['in_words'] as List? ?? const [])) ParticleInWord.fromJson(e as Map<String, dynamic>)],
      );
}

class ParticleSet {
  final String mnemonic, mnemonicRd;
  final List<MyParticle> items;
  const ParticleSet(this.mnemonic, this.mnemonicRd, this.items);

  static const asset = 'assets/data/letters/particles_my.json';
  static ParticleSet parse(String raw) {
    final j = gloss(json.decode(raw) as Map<String, dynamic>);
    final m = j['mnemonic'] as Map<String, dynamic>;
    return ParticleSet(m['my'] as String, m['rd'] as String,
        [for (final e in j['particles'] as List) MyParticle.fromJson(e as Map<String, dynamic>)]);
  }

  static Future<ParticleSet> load() async => parse(await rootBundle.loadString(assetPath(asset), cache: false));
}
