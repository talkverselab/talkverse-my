# 미얀마어 회화 작성 지침 (Claude 초안) — 2026-11-07, 사용자 승인(샘플 6편 통과)

공통 원칙 https://talkverse.uk/talkverse/dialogue-rules/ · 특이점 `DIALOGUE_RULES_MY.md` · 흐름 Claude 초안 → Grok 재작성(11-10 이후) → Gemini 검수 → 사용자 통과. 이 문서는 **편 하나를 쓸 때의 체크리스트**다.

## 범위(사용자 결정 2026-11-07)
- 앱 전체 **150편, R1~R3**: R1 70 · R2 50 · R3 30. 옛 L1.json 7편은 폐기.
- **어휘 상한**(절벽 표시와 별개): R1 = 나눈 순위 ≤500위 · R2 ≤1,000위 · R3 ≤1,500위(`corpus/freq_my_split.tsv`, 앱 단어장 1,519어가 곧 그 범위). 상한 밖 내용어(인명·지명·음식 제외하고)는 편당 ≤3, 그 턴 `note` 에 뜻. 턴당 새 단어 ≤3.
- 턴 수 R1 6~8 · R2 8~12 · R3 12~16. 턴 = 1~2문장. 길이: R1 2~9어절·독음 22음절 이하, R2 ≤12어절·30음절, R3 제한 없음. 1단어 단답 금지(채팅·반전 턴·마지막 펀치라인은 허용).

## 인물(`CHARACTERS.md`)
- **A = 학습자 「알렉스」 `အဲလက်စ်`**(사용자 결정 2026-11-07: 자리표 {name} 없이 이름 고정, 글로벌 이름) — 국적·성별 비고정(`{country}`·`{city}` 자리표도 쓰지 않음). **1인칭(ကျွန်တော်/ကျွန်မ)·성별 끝말(ဗျ/ရှင်)을 쓰지 않는다** → 남녀 공용(성별판 불필요). 자기 이름을 말할 땐 `အဲလက်စ် ပါ။`.
- B 고정: 친구/문화 = **수수**(다정·찻집 단골·타나카), 사랑 = **메**(똑 부러진 사무직, 먼저 다가감), 생활/먹거리 = **코코**(느긋한 먹보, 말이 짧음), 여행/길 = **조**(듬직한 안내, 무심한 듯 다정). 조연 C = 찻집 직원·택시 기사·상인·수수 어머니 등(이름 없이 역할명).
- 콜백: 앞 편의 한 줄을 다른 장면에서 되살리면 `tags` 에 `callback:<편id>`.

## 톤(사용자가 통과시킨 기준)
1. **암기하고 싶은 한 줄**이 편마다 하나. 짧고 입에 남게.
2. **킥(웃음·놀람) 매 편 1회**, 현실에서 일어날 법한 작은 사고로(과장 금지 — 아래 「일상이 먼저」) — 「네」만 했더니 두 잔·과자 전부 / 쉐다곤 맨발 뜨거운 바닥 / ကိုကို 가 애인 호칭 / 정전에 아이스크림 다섯 통 / 타나카로 고양이.
3. **심쿵**(마음 들키는 말·말끝 흐리기·여운) — 사랑 편마다 한 줄, 다른 주제에도 자주. 여성(메)이 먼저 다가가는 편을 더 많이. 범위 = 썸·플러팅까지, 성적 묘사 없음(12+).
4. 교과서체·번역투·설명 대사·다짐/감사로 끝내기 금지. 미얀마 사람이 실제로 쓰는 짧은 구어(ဟုတ်လား · ရပါတယ် · ဘာလဲ · အိုး · ဟင် · နော် · ပေါ့ · ဒါပေါ့ · ကဲ · ဟေ့ · အရမ်းပဲ · မရဘူးလား …)를 맞장구·추임새로 편에 2개 이상.
5. 말투: 낯선 사이·가게 = 정중(ပါ), 친구 = 평서(~တယ်/~မယ်, ပါ 생략), 채팅 = 짧게·줄임. ko 번역도 같은 말투.
6. 현지 색: 찻집(과자는 먹은 만큼 계산)·롱지·타나카·파고다 맨발·정전·짯·몽힝가·버스 차장·비 오는 계절·물 축제 등 양곤 일상. 출처·작품명·브랜드 금지.

## 일상이 먼저 (사용자 지시 2026-11-09, 공통 원칙 §9)
- 대화의 중심은 학습자가 실제로 겪는 자리(가게·식당·길·집·학교·직장·약속·전화)와 그 자리의 흔한 표현이다. 반전은 그 안에서 있을 법한 작은 의외성(말실수·착각·깜빡함·예상 밖 대답·설렘)까지.
- 비현실적 사건·과장된 소동·소동 겹치기·판타지 금지. chaos 도 「현실에서 있을 법한 꼬임」까지. 반전 때문에 일상 표현이 빠지면 반전을 줄인다.
- 동떨어진 편 목록 = `<git 루트>/data/review/write/offbeat_check_01.md` — Grok 재작성 요청 첫 줄에 「현실적으로 고칠 것」으로 자동으로 붙는다. Grok 이 과장하면 최종본에서 되돌린다.

## 반전 — 편마다 `twist`(턴 번호, 후반) + `twist_type`
chaos(일이 걷잡을 수 없이 커짐) · slip(말실수·오해) · reveal(의외 사실) · emotion(심쿵) · ignore(읽씹, 채팅). **묶음마다 chaos ≥30%**, love 는 emotion 많이. 150편 전체: chaos ≥45편.

## 편 JSON — `assets/data/dialogues/R<레벨>/<주제>/<편id>.json`
```json
{"id":"r1_friends_a1","region":"R1","island":"friends","kind":"short","title":"코코라고 불렀을 뿐인데","emoji":"😳",
 "scene":"수수가 친구 코코를 소개한다","speakers":{"A":"အဲလက်စ်","B":"စုစု","C":"ကိုကို"},"register":"casual",
 "twist":3,"twist_type":"slip","flags":[],"purpose":["making_friends"],"domain":["friends"],"variant":"my_MM","status":"draft",
 "goal":"호칭 ကိုကို · 부정 မ~ဘူး · ~လား 확인",
 "expressions":["ဟုတ်လား","ရတယ်"],
 "turns":[{"num":1,"speaker":"B","my":"ဒါ ကိုကို။ ငါ့ သူငယ်ချင်း။","rd":"다 꼬꼬. 응아 따응에진.","ko":"얘는 코코야. 내 친구.","note":null,"tags":[],"new":["သူငယ်ချင်း"]}]}
```
- 필드: `my`(미얀마어, ။ 로 문장 끝) · `rd`(한글 독음 — `DIALOGUE_RULES_MY.md` 표기표: 무기음 된소리·유기음 거센소리·조사 유성음화 ပါ→바·တယ်→데, 한글과 문장부호만) · `ko` · `note`(턴 핵심 "X = 뜻" 하나, 없으면 null) · `tags`(`expr:…`·`form:…`·`callback:…`, 반전 턴엔 `twist`) · `new`(이 턴에 처음 나온 단어).
- 채팅(kind chat): 턴에 `"ui":"bubble"`, `"at":"21:03"`, 스탬프 `"stamp":"😂"` 1~2개, 읽씹 `"read":false`.
- island: survival(R1 s1~s4) · friends · love · life · travel · culture · work(R3). kind: survival · short(a) · long(b) · chat(c).

## 감정 열 (사용자 지시 2026-11-07, 모든 언어앱)
- 회화를 쓸 때 **턴마다 `emotion`** 을 함께 쓴다. 값은 16개: neutral polite stiff cheerful amused teasing excited surprised shout tsukkomi annoyed sad worried flustered shy gentle (`~/talkverse/ja/data/tts/PLAN_GUIDE.md`). 한 턴 안에서 감정이 바뀌면 `"segs": [["감정","본문 일부"], …]`(이어 붙이면 `my` 와 같아야 함). 밋밋하게 neutral 만 쓰지 말 것 — 점원·기사 안내 polite, 반전 턴은 종류대로(chaos → shout/flustered, slip → flustered, reveal → surprised, emotion → gentle/shy), 심쿵 줄 gentle·shy.
- 음성 계획(`data/tts/plan/<편id>.json`)은 `tools/tts/make_plans.py` 가 턴의 `emotion`/`segs` 가 있으면 그것을 쓰고, 없으면 규칙으로 추정한다. 2026-11-07 초안 150편은 추정 계획 — Grok 재작성 때 턴마다 `emotion` 을 채워 넣는다.

## 쓴 뒤
`python3 tools/check_dialogues.py <폴더>` 오류 0(경고는 읽고 판단) → `python3 tools/add_lemmas.py`(레마) → 커밋(편 파일만 경로 지정, `[skip ci]` 불필요 — 데이터는 앱 빌드 대상) → 리뷰 시트 `data/review/write/draft_<묶음>.md`(편마다 턴 세 줄: 미얀마어/독음/한국어) 를 사용자에게. Grok·Gemini 는 11-10 이후 `GEMINI_REVIEW_GUIDE.md`.
