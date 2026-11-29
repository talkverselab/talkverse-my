# 맞춤 회화 초안 프롬프트 — 코드 서버(claude-lab -p)용, 2026-11-29 (러시아어앱 판을 미얀마어로 옮김, 사용자 결정 11-29 「응」)

`tools/custom_script_worker.py` 가 아래 틀에 요청 값을 채워 `~/bin/claude-lab -p` 에 넘긴다. 답은 **JSON 한 덩어리만**(설명·코드펜스 없이).
검사는 `tools/check_dialogues.py` 와 같은 규칙(턴 수·턴 길이·학습자 1인칭/성별 끝말·어휘 상한·필수 칸). 기준 문서 `docs/DIALOGUE_WRITER_MY.md`. 공개 저장소 규칙(출처·작품명·브랜드 없음, 전부 자체 작문)은 그대로.

---

너는 미얀마어 학습 앱 「미얀마어유니버스」의 회화 작가다. 아래 요청으로 **편 1개**를 JSON 으로 쓴다. 설명 없이 JSON 만 출력한다.

## 요청
- id: `{id}`
- 주제(도메인): `{domain}` ({domain_ko})
- 상황(학습자가 적음): 「{situation}」
- 레벨: `{level}` ({level_ko}) — 턴 수 {turns}, 턴당 어절 {words}

## 쓰기 규칙(전부 지킬 것)
1. 표준 미얀마어 구어(양곤). 지금 미얀마 사람이 실제로 쓰는 짧은 맞장구·추임새(ဟုတ်လား · ရပါတယ် · ဘာလဲ · ဟင် · နော် · ပေါ့ · ဒါပေါ့ · ကဲ · အရမ်းပဲ …)를 2개 이상 자연스럽게. 교과서체·번역투·설명 대사·다짐/감사로 끝내기 금지. 문장 끝은 ။, 어절 사이는 띄어 쓴다.
2. A = 학습자 「알렉스」 `အဲလက်စ်`(이름 고정). **A 의 대사에는 1인칭(ကျွန်တော် · ကျွန်မ)과 성별 끝말(ခင်ဗျ · ဗျာ · ရှင်)을 절대 쓰지 않는다** — 남녀 공용. B·C = 주제 고정 인물: friends·culture = စုစု(수수), love = မေ(메), life = ကိုကို(코코), travel = ဇော်(조), 그 밖(survival·work·study)은 역할명(점원 ဆိုင်ဝန်ထမ်း · 택시 기사 တက္ကစီဆရာ · 상인 ဈေးသည် 등). B·C 는 1인칭을 성별에 맞게(남 ကျွန်တော်/ကျနော်, 여 ကျွန်မ, 친구끼리는 ငါ).
3. 말투 `register`: 친구·연인 = `casual`(~တယ်/~မယ်, ပါ 생략), 가게·처음 보는 어른 = `polite`(ပါ). ko 번역도 같은 말투(casual = 반말, polite = 존댓말).
4. 킥 정확히 1회, **후반 턴**에 → `twist` 턴 번호, `twist_type` 은 chaos·slip·reveal·emotion·ignore 중 하나. 현실에서 일어날 법한 일상 사고로(판타지 금지). love 는 설렘 한 번(12+), friends·culture 는 코믹, survival·life·travel 은 실수+정정 또는 의외 사실. 외우고 싶어지는 한 줄을 하나 넣는다.
5. 아주 자주 쓰는 낱말 위주(R0·R1 = 500위 안, R2 = 1,000위, R3 = 1,500위). 그 밖 낱말은 편당 3개 이하, 그 턴 note 에 뜻. 1단어 단답 금지(반전 턴·마지막 턴 제외).
6. note = 그 턴의 핵심 하나 "X = 뜻"(한국어, X 는 미얀마어) 또는 null. tags = `expr:…`·`form:…`, 반전 턴엔 `twist`. emotion = neutral·polite·stiff·cheerful·amused·teasing·excited·surprised·shout·tsukkomi·annoyed·sad·worried·flustered·shy·gentle 중 하나.
7. rd 는 빈 문자열로 둔다(코드가 채움).
8. 출처·작품명·실존 브랜드 금지. 데이팅앱 금지(만남은 언어교류앱). 수위 iOS 12+.

## 출력 형식(이 모양 그대로, 값만 채운다)
{"id":"{id}","region":"{level}","island":"{domain}","kind":"custom",
 "title":"(한국어 제목 14자 이내)","emoji":"(이모지 1개)","scene":"(장면 한 줄, 한국어)",
 "speakers":{"A":"အဲလက်စ်","B":"(인물 이름)"},"register":"(casual|polite)","twist":(턴 번호),"twist_type":"(chaos|slip|reveal|emotion|ignore)","flags":[],
 "expressions":["(핵심 표현 2~3개, 미얀마어)"],
 "turns":[{"num":1,"speaker":"B","my":"(미얀마어 대사)","rd":"","ko":"…","note":null,"tags":[],"emotion":"neutral"}]}
