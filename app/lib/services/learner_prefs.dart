import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 학습자 프로필(「나」) — 2026-11-02 사용자 지시 "성별이 정해지면 나가 나오는 거니까".
/// 회화의 화자 A = 학습자. 성별 → A 의 목소리(나중엔 장면 그림의 A 도), 이름 → `{name}` 자리.
class LearnerPrefs {
  LearnerPrefs._();
  static const _kName = 'learner_name';
  static const _kGender = 'learner_gender'; // male | female
  static const _kReadingAid = 'reading_aid_show';

  static final ValueNotifier<String> name = ValueNotifier('');
  static final ValueNotifier<String> gender = ValueNotifier('male');
  /// 읽기 보조(회화 한글 독음·단어 타일 읽기) — 기본 **미표시**(일본어앱 후리가나 전역 설정의 미얀마어판, 2026-11-07). 리더·카드·절벽 단어가 이 값 하나를 본다.
  static final ValueNotifier<bool> readingAid = ValueNotifier(false);

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    name.value = p.getString(_kName) ?? '';
    gender.value = p.getString(_kGender) ?? 'male';
    readingAid.value = p.getBool(_kReadingAid) ?? false;
  }

  static Future<void> setReadingAid(bool v) async {
    readingAid.value = v;
    (await SharedPreferences.getInstance()).setBool(_kReadingAid, v);
  }

  static Future<void> setName(String v) async {
    name.value = v.trim();
    (await SharedPreferences.getInstance()).setString(_kName, name.value);
  }

  static Future<void> setGender(String v) async {
    gender.value = v == 'female' ? 'female' : 'male';
    (await SharedPreferences.getInstance()).setString(_kGender, gender.value);
  }

  static bool get isFemale => gender.value == 'female';

  /// 화자 코드 → 목소리 성별. A = 학습자(프로필), C = 남성 조연, 그 밖(B·D) = 여성.
  static String voiceGender(String speaker) => speaker == 'A' ? gender.value : (speaker == 'C' ? 'male' : 'female');

  /// 본문의 `{name}` 치환. 이름이 없으면 「나」(○○ 같은 빈 자리표시는 쓰지 않는다 — 사용자 지시 2026-11-04. 이름은 회화를 열 때 `ensureLearnerName` 이 묻는다).
  static String fill(String text, {bool ko = false}) {
    if (!text.contains('{')) return text;
    final n = name.value.isNotEmpty ? name.value : '나';
    return text.replaceAll('{name}', n).replaceAll(RegExp(r'\s?\{(country|city|lang)\}'), '');
  }
}
