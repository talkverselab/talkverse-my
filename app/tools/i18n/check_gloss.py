"""뜻풀이 번역 검사 — ① 「낱말 = 뜻」 짝 수·줄 수가 원문과 같은지 ② 「원어 = 뜻」 앞부분이 원문 그대로인지.
쓰기: python3 app/tools/i18n/check_gloss.py [코드...]  (저장소 뿌리에서)"""
import json, sys, glob, os

def load(c):
    m = {}
    for f in sorted(glob.glob(f'data/i18n/content_tr/{c}/*.json')):
        j = json.load(open(f))
        m.update({k: v for k, v in j.items() if isinstance(v, str)})
    return m

def hangul(s): return any('가' <= ch <= '힣' for ch in s)

def check(m):
    bad = []
    for ko, v in m.items():
        if not v: continue
        kl, vl = ko.split('\n'), v.split('\n')
        if len(kl) != len(vl): bad.append(('줄 수', ko, v)); continue
        for a, b in zip(kl, vl):
            if ' = ' not in a: continue
            if b.count('=') < a.count(' = '): bad.append(('짝 수', ko, v)); break
            head = a.split(' = ')[0].strip()
            if head and not hangul(head) and not b.strip().startswith(head):
                bad.append(('앞부분', ko, v)); break
    return bad

if __name__ == '__main__':
    codes = sys.argv[1:] or sorted(os.listdir('data/i18n/content_tr'))
    out = {}
    for c in codes:
        m = load(c); bad = check(m); out[c] = bad
        kinds = {}
        for k, _, _ in bad: kinds[k] = kinds.get(k, 0) + 1
        print(c, len(m), '걸림', len(bad), kinds)
    json.dump(out, open('/dev/stdout' if '--dump' in sys.argv else os.devnull, 'w'), ensure_ascii=False, indent=1)
