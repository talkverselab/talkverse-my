#!/usr/bin/env python3
"""미얀마어 띄어쓰기 맞춤(형식만 — 글자는 하나도 바꾸지 않고 공백만 넣는다, 2026-11-18).
Grok 이 낱말·조사를 붙여 쓴 어절(ဒီရုံးမှာ)을 앱 규칙(낱말·조사 사이 띄움, docs/DIALOGUE_RULES_MY.md)대로 나눈다.
- 어절이 단어장 표제어(freq/lang_es_top.csv)·조사 표지(add_lemmas._PEEL)·인물 이름만으로 **끝까지** 나뉠 때만 띄운다. 못 나누면 그대로.
- 자르는 자리는 음절 경계만(다음 글자가 자음·독립 모음이고, 그 뒤가 ် ္ 가 아님).
- 나눌 때 조각 수가 가장 적은 것(긴 낱말 우선).
  python3 tools/grok/space_my.py <편id> [...]   → 편 JSON 의 my 를 고치고 rd 를 rd_my 로 다시 만든다."""
import glob, json, sys
from functools import lru_cache
from pathlib import Path

HERE = Path(__file__).resolve().parent
APP = HERE.parents[1]
sys.path.insert(0, str(APP / 'tools'))
import add_lemmas as AL  # noqa: E402
from rd_my import read  # noqa: E402

KNOWN = set(AL.load_known()) | set(AL._PEEL) | AL.NAMES | {'မ'}
MAXLEN = max(map(len, KNOWN))


def boundary(w, i):
    if i <= 0 or i >= len(w):
        return True
    c = w[i]
    if not ('က' <= c <= 'အ' or 'ဣ' <= c <= 'ဪ'):
        return False
    nxt = w[i + 1] if i + 1 < len(w) else ''
    return nxt not in ('်', '္') and w[i - 1] != '္'


def split_word(w):
    if w in KNOWN:
        return [w]

    @lru_cache(None)
    def best(i):
        if i == len(w):
            return ()
        out = None
        for j in range(min(len(w), i + MAXLEN), i, -1):
            if boundary(w, j) and w[i:j] in KNOWN:
                rest = best(j)
                if rest is not None and (out is None or 1 + len(rest) < len(out)):
                    out = (w[i:j],) + rest
        return out

    r = best(0)
    return list(r) if r else [w]


PUNCT = '။၊'


def space(text):
    out = []
    for tok in text.split(' '):
        core = tok.rstrip(PUNCT + '!?')
        tail = tok[len(core):]
        out.append(' '.join(split_word(core)) + tail if core else tok)
    return ' '.join(out)


def main():
    for eid in sys.argv[1:]:
        p = glob.glob(f'{APP}/assets/data/dialogues/R*/*/{eid}.json')[0]
        e = json.load(open(p, encoding='utf-8'))
        n = 0
        for t in e['turns']:
            new = space(t['my'])
            assert new.replace(' ', '') == t['my'].replace(' ', '')  # 글자는 그대로
            if new != t['my']:
                t['my'], t['rd'] = new, read(new); n += 1
        json.dump(e, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        print(eid, '띄움', n, '턴')


if __name__ == '__main__':
    main()
