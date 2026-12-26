#!/usr/bin/env python3
"""회화 편 → 장면 컷 요청문(컷 하나 = 요청 하나, GROK_PROMPT_GUIDE §3). 2026-11-22 심사용 10장부터.
  python3 tools/grok/scene_prompts_my.py <편id>:<컷,컷> ...    예) r1_survival_s1:1,2,3,4 r1_culture_a1:1,4
  → data/review/scenes/<편id>_<n>_prompt.md (경로 출력)
보내기 = grok_req.py <요청문> data/review/scenes/<편id>_<n>.jpg <캐릭터 시트> [<같은 편 1번 컷>] — 「빠른」, 새 챗, 컷마다 한 요청.
편마다 컷 4장(대사가 8줄보다 적으면 두 줄에 한 장), 컷 n = 대사를 컷 수로 고르게 나눈 n번째 부분(앱 art_service.dart cutNo 와 같은 규칙, 12-26). 학습자 = 남자판(CHARACTERS.md), 결과 1168×784 로 맞춤은 올릴 때."""
import glob, json, sys
from pathlib import Path
APP = Path(__file__).resolve().parents[2]
OUT = APP.parent / 'data/review/scenes'
DESC = {
    'A': '학습자(남, 기준 그림의 남성 학습자): 국적 중립 생김새, 갈색 곱슬머리, 오커색 후드티 + 베이지 팬츠 + 갈색 백팩(한쪽 어깨)',
    'စုစု': '수수(20대 초 여): 검은 긴 머리 뒤로 묶음 + 작은 노란 꽃, 양 볼 옅은 노란 타나카, 흰 블라우스 + 금빛 겨자색 꽃무늬 롱지, 갈색 샌들',
    'မေ': '메(20대 중 여): 어깨 길이 단발(옆으로 넘김), 하늘색 셔츠 + 남색 펜슬 롱지 스커트, 흰 스니커즈, 휴대폰',
    'ကိုကို': '코코(20대 초 남): 짧은 흑발, 흰 반팔 티 + 초록 체크 롱지(허리 매듭), 검은 쪼리',
    'ဇော်': '조(20대 중 남, 가장 키 큼): 옆을 짧게 친 흑발, 흰 깃 없는 전통 셔츠 + 남색 무지 롱지, 갈색 가죽 샌들',
}
SIDE = {'찻집 직원': '찻집 직원(시트에 없는 조연 — 컷마다 같은 사람): 10대 후반 남자, 짧은 흑발, 흰 러닝셔츠 + 회색 체크 롱지, 어깨에 흰 행주, 쟁반'}


def ep_of(eid):
    return json.load(open(glob.glob(str(APP / f'assets/data/dialogues/R*/*/{eid}.json'))[0], encoding='utf-8'))


def prompt(e, n):
    t = e['turns']; total = min(4, (len(t) + 1) // 2); pr = [x for i, x in enumerate(t) if i * total // len(t) + 1 == n]
    who = [DESC['A']] + [DESC.get(v) or SIDE.get(v) or f'{v}(조연, 같은 점토 화풍, 컷마다 같은 얼굴·옷)' for k, v in e['speakers'].items() if k != 'A']
    twist = any(x['num'] == e.get('twist') for x in pr)
    ref = '두 번째 첨부 = 이 편의 1번 컷 — 장소·조명·인물 차림을 이 컷과 똑같이.\n' if n > 1 else ''
    return f"""[MY-SCENE-{e['id']}-{n}] 회화 장면 컷 {n}/{total} — 편 「{e.get('title', '')}」
첫 번째 첨부 = 인물 기준 그림(미얀마어앱 고정 인물, 펠트·점토 인형) — 얼굴·머리·옷을 그대로 유지.
{ref}그림 1장만 그려 주세요.

장면: {e['scene']}(미얀마 양곤)
인물: {' / '.join(who)}
화풍: 부드러운 3D 점토·펠트 인형, 둥근 얼굴, 파스텔, 양곤의 생활 공간(글자 없는 간판), 밝고 따뜻한 조명(밤도 밝게), 가로 3:2.
이 컷의 순간(대사는 그림에 넣지 말고 표정·몸짓·소품으로): {' / '.join(f"{x['speaker']}: {x['ko']}" for x in pr)}
{'이 컷이 반전 — 카오스·웃음·심쿵이 과장된 표정·몸짓으로 확실히 보이게(놀라 커진 눈, 당황한 손짓, 수줍은 미소).' if twist else '표정·몸짓을 또렷하게(놀라 커진 눈, 당황한 손짓, 수줍은 미소와 눈 마주침).'}
금지: 말풍선·글자·간판 글씨·자막·숫자·로고 없음(머리 위 여백은 남김), 두 인물 다 보이게, 실존 인물·브랜드 없음.
설명 없이 그림만."""


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    for arg in sys.argv[1:]:
        eid, cuts = arg.split(':')
        e = ep_of(eid)
        for n in map(int, cuts.split(',')):
            p = OUT / f'{eid}_{n}_prompt.md'; p.write_text(prompt(e, n) + '\n', encoding='utf-8'); print(p)
