// 「글자와 발음」 기초 메뉴의 고정 참고표 — 미얀마 문자 자음·모음 부호·받침·성조·반모음.
// 한글 근사는 tools/rd_my.py 표기 규칙과 같다(무기음 = 된소리 က 까·စ 싸·တ 따·ပ 빠, 유기음 = 거센소리 ခ 카·ဆ 사·ထ 타·ဖ 파,
// 유성음 ဂ 가·ဇ 자·ဒ 다·ဗ 바, သ 따(θ)).

/// 조음 위치 — 입 단면 그림에서 강조할 곳.
enum Artic { lips, teeth, alveolar, palate, velum, glottis }

/// 성조 — 성조 그래프용.
enum MyTone { creaky, low, high, stopped }

class MyLetter {
  final String glyph;
  final String roman;
  final String ipa;
  final String hangul;

  /// 소리 내는 방법 한 줄(무기 파열음·비음 …).
  final String manner;
  final Artic? place;

  /// 모음 위치 그래프 키(i e ɛ a ɔ o u) — 모음·성조·받침에서.
  final String? vowel;
  final MyTone? tone;
  final String similar;
  final String diff;
  const MyLetter(this.glyph, this.roman, this.ipa, this.hangul, this.manner, this.place, this.similar, this.diff,
      {this.vowel, this.tone});
}

class LetterRow {
  final String name;
  final List<MyLetter> items;
  const LetterRow(this.name, this.items);
}

class LetterGroup {
  final String label;
  final int cols;
  final List<LetterRow> rows;
  const LetterGroup(this.label, this.cols, this.rows);
  int get count => rows.fold(0, (n, r) => n + r.items.length);
}

const _vk = Artic.velum, _al = Artic.alveolar, _pl = Artic.palate, _lp = Artic.lips, _th = Artic.teeth, _gl = Artic.glottis;
const _una = '무기 파열음(숨 없음)', _asp = '유기 파열음(숨 세게)', _vd = '유성 파열음(성대 울림)', _nas = '비음';
const _unaS = '무기 마찰음(숨 없음)', _aspS = '유기 마찰음(숨 섞임)', _vdS = '유성 마찰음';
const _sameT = '옛 권설음 줄 — 지금은 တ 줄과 같은 소리로, 주로 빨리어 낱말에만 써요.';

/// 자음 33 — 전통 배열(5줄 × 5 + 나머지 8).
const consonantRows = [
  LetterRow('k', [
    MyLetter('က', 'ka', 'ka̰', '까', _una, _vk, 'ㄲ (까)', '숨을 내뱉지 않는 무기음 — 된소리 ㄲ 처럼 들리지만 목에 힘을 덜 줘요(영어 sky 의 k).'),
    MyLetter('ခ', 'kha', 'kʰa̰', '카', _asp, _vk, 'ㅋ (카)', 'က 와 짝 — ခ 는 숨을 세게 내는 거센소리, က 는 된소리. 이 차이로 뜻이 갈려요.'),
    MyLetter('ဂ', 'ga', 'ga̰', '가', _vd, _vk, 'ㄱ (단어 가운데의 ㄱ)', '처음부터 성대를 울리는 g(영어 go). 한국어 첫소리 ㄱ 처럼 울림 없이 내면 က 로 들려요.'),
    MyLetter('ဃ', 'ga', 'ga̰', '가', _vd, _vk, 'ဂ 와 같은 소리', '빨리어에서 온 글자 — 소리는 ဂ 와 같고 드물게 써요.'),
    MyLetter('င', 'nga', 'ŋa̰', '응아', _nas, _vk, '받침 ㅇ (강 의 ㅇ)', '한국어는 ㅇ[ŋ]이 첫소리에 안 오지만 미얀마어는 와요. 「응아」를 한 음절로 붙여서.'),
  ]),
  LetterRow('s', [
    MyLetter('စ', 'sa', 'sa̰', '싸', _unaS, _al, 'ㅆ (싸)', '무기음 — 된소리 ㅆ 에 가깝게. 옛 표에선 입천장 줄이지만 지금은 잇몸 s.'),
    MyLetter('ဆ', 'hsa', 'sʰa̰', '사', _aspS, _al, 'ㅅ (사)', 'စ 와 짝 — 숨이 섞인 ㅅ. 한국어 ㅅ 도 숨이 조금 섞여 비슷해요.'),
    MyLetter('ဇ', 'za', 'za̰', '자', _vdS, _al, 'ㅈ (자)', '실제 소리는 영어 zoo 의 z(울리는 s). 한글로 ㅈ 이라 적지만 혀를 붙이지 말고 스치듯.'),
    MyLetter('ဈ', 'za', 'za̰', '자', _vdS, _al, 'ဇ 와 같은 소리', '드문 글자 — 소리는 ဇ 와 같아요.'),
    MyLetter('ည', 'nya', 'ɲa̰', '냐', _nas, _pl, '냐 (ㄴ+ㅑ)', '혓바닥을 입천장에 넓게 붙이는 한 소리 ɲ — 「니아」로 나누지 말고 「냐」 한 번에.'),
  ]),
  LetterRow('ṭ', [
    MyLetter('ဋ', 'ta', 'ta̰', '따', _una, _al, 'တ 와 같은 소리 (따)', _sameT),
    MyLetter('ဌ', 'hta', 'tʰa̰', '타', _asp, _al, 'ထ 와 같은 소리 (타)', _sameT),
    MyLetter('ဍ', 'da', 'da̰', '다', _vd, _al, 'ဒ 와 같은 소리 (다)', _sameT),
    MyLetter('ဎ', 'da', 'da̰', '다', _vd, _al, 'ဒ 와 같은 소리 (다)', _sameT),
    MyLetter('ဏ', 'na', 'na̰', '나', _nas, _al, 'န 와 같은 소리 (나)', _sameT),
  ]),
  LetterRow('t', [
    MyLetter('တ', 'ta', 'ta̰', '따', _una, _al, 'ㄸ (따)', '숨 없는 무기음. 혀끝을 윗잇몸에 대었다 떼요.'),
    MyLetter('ထ', 'hta', 'tʰa̰', '타', _asp, _al, 'ㅌ (타)', 'တ 와 짝 — ထ 는 거센소리 ㅌ, တ 는 된소리 ㄸ.'),
    MyLetter('ဒ', 'da', 'da̰', '다', _vd, _al, 'ㄷ (단어 가운데의 ㄷ)', '처음부터 성대를 울리는 d. 첫소리 ㄷ 처럼 울림 없이 내면 တ 로 들려요.'),
    MyLetter('ဓ', 'da', 'da̰', '다', _vd, _al, 'ဒ 와 같은 소리', '빨리어에서 온 글자 — 소리는 ဒ 와 같아요.'),
    MyLetter('န', 'na', 'na̰', '나', _nas, _al, 'ㄴ (나)', '거의 같아요.'),
  ]),
  LetterRow('p', [
    MyLetter('ပ', 'pa', 'pa̰', '빠', _una, _lp, 'ㅃ (빠)', '무기음 — 된소리 ㅃ 에 가깝게, 숨을 내뱉지 않아요.'),
    MyLetter('ဖ', 'hpa', 'pʰa̰', '파', _asp, _lp, 'ㅍ (파)', 'ပ 와 짝 — ဖ 는 거센소리 ㅍ, ပ 는 된소리 ㅃ.'),
    MyLetter('ဗ', 'ba', 'ba̰', '바', _vd, _lp, 'ㅂ (단어 가운데의 ㅂ)', '처음부터 성대를 울리는 b(영어 boy).'),
    MyLetter('ဘ', 'ba', 'ba̰', '바', _vd, _lp, 'ဗ 와 같은 소리', '자주 쓰는 글자(ဘယ် 어느) — 소리는 ဗ 와 같아요.'),
    MyLetter('မ', 'ma', 'ma̰', '마', _nas, _lp, 'ㅁ (마)', '거의 같아요.'),
  ]),
  LetterRow('y', [
    MyLetter('ယ', 'ya', 'ja̰', '야', '반모음', _pl, 'ㅑ 의 y (야)', '거의 같아요.'),
    MyLetter('ရ', 'ya', 'ja̰', '야', '반모음', _pl, 'ယ 와 같은 소리 (야)', '표준어에선 y 소리 — r(ㄹ)로 읽는 건 외래어 정도예요.'),
    MyLetter('လ', 'la', 'la̰', '라', '설측음', _al, 'ㄹ (라)', '혀끝을 잇몸에 붙인 채 옆으로 흘리는 l — 「달라」의 ㄹㄹ 처럼.'),
    MyLetter('ဝ', 'wa', 'wa̰', '와', '반모음', _lp, 'ㅘ 의 w (와)', '입술을 둥글게 오므려요. 거의 같아요.'),
    MyLetter('သ', 'tha', 'θa̰', '따(θ)', '치 마찰음', _th, '따 (한글 근사)', '영어 think 의 th 에 가까워요 — 혀끝을 윗니에 살짝 대고 바람을. 낱말 가운데선 울리는 ð(this)도.'),
  ]),
  LetterRow('h', [
    MyLetter('ဟ', 'ha', 'ha̰', '하', '성문 마찰음', _gl, 'ㅎ (하)', '거의 같아요.'),
    MyLetter('ဠ', 'la', 'la̰', '라', '설측음', _al, 'လ 와 같은 소리', '빨리어 낱말에만 쓰는 드문 글자.'),
    MyLetter('အ', 'a', 'ʔa̰', '아', '성문 폐쇄음', _gl, 'ㅇ (아)', '목을 살짝 닫았다 여는 ʔ 로 시작해요. 모음 부호를 얹는 받침대 글자.'),
  ]),
];

/// 모음 부호 — 받침대 အ(ါ 는 ခ) 위에.
const vowelRows = [
  LetterRow('a', [
    MyLetter('အ', 'a.', 'ʔa̰', '아', '짧은 삐걱 성조', null, 'ㅏ (짧게)', '기본 모음 — 짧고 목을 조이듯 끊어요.', vowel: 'a', tone: MyTone.creaky),
    MyLetter('အာ', 'a', 'ʔà', '아', '낮은 성조', null, 'ㅏ (길게)', '‑ာ = 길고 낮게 평평한 성조.', vowel: 'a', tone: MyTone.low),
    MyLetter('ခါ', 'kha', 'kʰà', '카', '낮은 성조', null, 'ㅏ (길게)', '‑ါ 는 ‑ာ 와 같은 소리 — ခ ဂ င ဒ ပ ဝ 뒤에서 헷갈리지 않게 쓰는 모양.', vowel: 'a', tone: MyTone.low),
  ]),
  LetterRow('i', [
    MyLetter('အိ', 'i.', 'ʔḭ', '이', '짧은 삐걱 성조', null, 'ㅣ (짧게)', '짧고 끊는 성조.', vowel: 'i', tone: MyTone.creaky),
    MyLetter('အီ', 'i', 'ʔì', '이', '낮은 성조', null, 'ㅣ (길게)', '길고 낮게. ‑ီး 이면 높은 성조.', vowel: 'i', tone: MyTone.low),
  ]),
  LetterRow('u', [
    MyLetter('အု', 'u.', 'ʔṵ', '우', '짧은 삐걱 성조', null, 'ㅜ (짧게)', '짧고 끊는 성조, 입술을 둥글게.', vowel: 'u', tone: MyTone.creaky),
    MyLetter('အူ', 'u', 'ʔù', '우', '낮은 성조', null, 'ㅜ (길게)', '길고 낮게. ‑ူး 이면 높은 성조.', vowel: 'u', tone: MyTone.low),
  ]),
  LetterRow('e', [
    MyLetter('အေ', 'e', 'ʔè', '에', '낮은 성조', null, 'ㅔ', '한국어 ㅔ 보다 입을 덜 벌린 e — 길고 낮게.', vowel: 'e', tone: MyTone.low),
    MyLetter('အဲ', 'ai:', 'ʔɛ́', '애', '높은 성조', null, 'ㅐ', '입을 더 벌린 ɛ — 높은 성조.', vowel: 'ɛ', tone: MyTone.high),
  ]),
  LetterRow('o', [
    MyLetter('အော', 'aw:', 'ʔɔ́', '어', '높은 성조', null, 'ㅓ와 ㅗ 사이', '입술을 둥글게 한 ɔ — 한글로 「어」라 적지만 입술을 오므려요. 높은 성조.', vowel: 'ɔ', tone: MyTone.high),
    MyLetter('အော်', 'aw', 'ʔɔ̀', '어', '낮은 성조', null, 'ㅓ와 ㅗ 사이', '‑ော 와 같은 모음 — ် 가 붙으면 낮은 성조.', vowel: 'ɔ', tone: MyTone.low),
    MyLetter('အို', 'o', 'ʔò', '오', '낮은 성조', null, 'ㅗ', '길고 낮게.', vowel: 'o', tone: MyTone.low),
  ]),
  LetterRow('ံ', [
    MyLetter('အံ', 'an', 'ʔàɴ', '안', '비음 모음', null, '안 (ㄴ 을 닫지 않고)', '‑ံ = 모음을 코로 울려요 — 받침 ㄴ 처럼 혀를 붙이지 않아도 돼요.', vowel: 'a', tone: MyTone.low),
  ]),
];

/// 받침(killed finals, ်) — 받침대 အ 위에.
const finalRows = [
  LetterRow('ʔ', [
    MyLetter('အက်', 'et', 'ʔɛʔ', '엣', '막힌 받침', _gl, '엣 (받침 ㅅ 처럼 짧게)', '‑က် 는 k 로 닫지 않고 ɛ 뒤에 목(성문)을 막아 뚝 끊어요.', vowel: 'ɛ', tone: MyTone.stopped),
    MyLetter('အစ်', 'it', 'ʔɪʔ', '잇', '막힌 받침', _gl, '잇', '‑စ် = ɪ + 성문 막힘. s 소리는 나지 않아요.', vowel: 'i', tone: MyTone.stopped),
    MyLetter('အတ်', 'at', 'ʔaʔ', '앗', '막힌 받침', _gl, '앗', '‑တ် = a + 성문 막힘. t 를 터뜨리지 않아요.', vowel: 'a', tone: MyTone.stopped),
    MyLetter('အပ်', 'at', 'ʔaʔ', '앗', '막힌 받침', _gl, '앗', '‑ပ် 도 ‑တ် 와 같은 소리 — 입술을 닫지 않아요.', vowel: 'a', tone: MyTone.stopped),
  ]),
  LetterRow('ɴ', [
    MyLetter('အင်', 'in', 'ʔɪ̀ɴ', '인', '비음 받침', _vk, '인', '‑င် = ɪ + 비음. 「잉」보다 「인」에 가깝게, 혀를 붙이지 않고 코로 울려요.', vowel: 'i', tone: MyTone.low),
    MyLetter('အန်', 'an', 'ʔàɴ', '안', '비음 받침', _al, '안', '‑န် = a + 비음.', vowel: 'a', tone: MyTone.low),
    MyLetter('အမ်', 'an', 'ʔàɴ', '안', '비음 받침', _lp, '안', '‑မ် 도 ‑န် 와 같은 소리 — 입술을 닫지 않아요.', vowel: 'a', tone: MyTone.low),
    MyLetter('အံ', 'an', 'ʔàɴ', '안', '비음 받침', null, '안', '‑ံ 도 ‑န်·‑မ် 와 같은 비음 a.', vowel: 'a', tone: MyTone.low),
  ]),
  LetterRow('V', [
    MyLetter('အည်', 'i', 'ʔì ~ ʔɛ̀', '이·에', '모음 받침', null, '이 또는 에', '‑ည် 는 낱말마다 이·에·애로 달라요(နည်း 내·ရည် 예).', vowel: 'i', tone: MyTone.low),
    MyLetter('အယ်', 'e', 'ʔɛ̀', '에', '모음 받침', null, '에·애', '‑ယ် = ɛ 낮은 성조(ဘယ် 어느 = 배).', vowel: 'ɛ', tone: MyTone.low),
  ]),
];

/// 성조 — 같은 음절을 네 성조로.
const toneRows = [
  LetterRow('ခ', [
    MyLetter('ခ', 'kha.', 'kʰa̰', '카', '짧은 삐걱 성조', null, '카 (짧게 뚝)', '높고 짧게, 목을 조이며 끊어요. 표시 없는 맨 자음이 이 성조.', vowel: 'a', tone: MyTone.creaky),
    MyLetter('ခါ', 'kha', 'kʰà', '카', '낮은 성조', null, '카 (길게 평평)', '낮고 평평하게 길게 — 힘을 빼고.', vowel: 'a', tone: MyTone.low),
    MyLetter('ခါး', 'kha:', 'kʰá', '카', '높은 성조', null, '카 (높게 길게)', 'း 표시 — 높게 시작해 길게, 끝이 살짝 내려가며 숨이 섞여요.', vowel: 'a', tone: MyTone.high),
    MyLetter('ခတ်', 'khat', 'kʰaʔ', '캇', '막힌 성조', null, '캇 (받침 ㅅ 처럼)', '폐쇄음 받침이면 짧게 목을 막아 끊어요.', vowel: 'a', tone: MyTone.stopped),
  ]),
  LetterRow('မ', [
    MyLetter('မ', 'ma.', 'ma̰', '마', '짧은 삐걱 성조', null, '마 (짧게 뚝)', '높고 짧게 끊어요.', vowel: 'a', tone: MyTone.creaky),
    MyLetter('မာ', 'ma', 'mà', '마', '낮은 성조', null, '마 (길게 평평)', '낮고 평평하게 길게.', vowel: 'a', tone: MyTone.low),
    MyLetter('မား', 'ma:', 'má', '마', '높은 성조', null, '마 (높게 길게)', '높게 길게, 끝이 살짝 내려가요.', vowel: 'a', tone: MyTone.high),
    MyLetter('မတ်', 'mat', 'maʔ', '맛', '막힌 성조', null, '맛 (받침 ㅅ 처럼)', '짧게 목을 막아 끊어요.', vowel: 'a', tone: MyTone.stopped),
  ]),
];

/// 반모음 부호 ျ ြ ွ ှ.
const medialRows = [
  LetterRow('ျ', [
    MyLetter('ကျ', 'kya', 'tɕa̰', '짜', '파찰음', _pl, 'ㅉ (짜)', 'ျ 가 က 에 붙으면 ky 가 ㅉ 처럼 바뀌어요(ချ 차·ဂျ 자).'),
    MyLetter('ချ', 'cha', 'tɕʰa̰', '차', '파찰음', _pl, 'ㅊ (차)', 'ခ + ျ — 거센소리 ㅊ.'),
    MyLetter('ပျ', 'pya', 'pja̰', '뺘', '입술소리 + y', _lp, '뺘', '입술소리는 바뀌지 않고 y 만 더해요.'),
  ]),
  LetterRow('ြ', [
    MyLetter('ကြ', 'kya', 'tɕa̰', '짜', '파찰음', _pl, 'ကျ 와 같은 소리', 'ြ 는 표준어에서 ျ 와 같은 소리 — 철자만 달라요.'),
    MyLetter('ပြ', 'pya', 'pja̰', '뺘', '입술소리 + y', _lp, 'ပျ 와 같은 소리', 'ြ = ျ 와 같은 y.'),
    MyLetter('မြ', 'mya', 'mja̰', '먀', '비음 + y', _lp, '먀', 'မြန်မာ(먄마)의 မြ.'),
  ]),
  LetterRow('ွ', [
    MyLetter('ကွ', 'kwa', 'kwa̰', '꽈', '+ w', _vk, '꽈', 'ွ 는 w 를 더해요 — 입술을 둥글게.'),
    MyLetter('ခွ', 'khwa', 'kʰwa̰', '콰', '+ w', _vk, '콰', 'ခ + w.'),
    MyLetter('သွ', 'thwa', 'θwa̰', '똬(θw)', '+ w', _th, '똬', 'သ(th) + w.'),
  ]),
  LetterRow('ှ', [
    MyLetter('မှ', 'hma', 'm̥a̰', '흐마', '무성 비음', _lp, '흐마', 'ှ 는 비음·유음을 숨소리로 — 입을 다문 채 숨을 먼저 내보내고 ㅁ.'),
    MyLetter('နှ', 'hna', 'n̥a̰', '흐나', '무성 비음', _al, '흐나', 'ㄴ 자리에서 숨을 먼저 흘린 뒤 a.'),
    MyLetter('ငှ', 'hnga', 'ŋ̊a̰', '흐응아', '무성 비음', _vk, '흐응아', '무성 비음 ŋ̊ — 한국어에 없는 소리. 「응」 자리에서 숨만 코로 흘린 뒤 a.'),
  ]),
  LetterRow('ှ', [
    MyLetter('လှ', 'hla', 'l̥a̰', '흘라', '무성 설측음', _al, '흘라', '혀 옆으로 숨을 흘리는 무성 l.'),
    MyLetter('ရှ', 'sha', 'ʃa̰', '샤', '마찰음', _pl, '샤', 'ရ·ယ + ှ = sh 소리(영어 she).'),
  ]),
];
