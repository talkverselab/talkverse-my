#!/usr/bin/env python3
"""절벽 낱말 사전 → assets/data/words_my.json {"ends": [45,187,666,909], "words": [[낱말, 독음, 뜻], …]}(순위 차례).
회화 앞 「새 단어」와 「누적 단어 포함」이 쓴다. 원본 = <git 루트>/data/review/cliff/cliff_my_dict_20261201.json(뜻은 그 사전의 것).
  python3 tools/build_words_my.py"""
import json, os, sys, unicodedata
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rd_my
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); GIT = os.path.dirname(APP)
L = json.load(open(f'{GIT}/data/review/cliff/cliff_my_dict_20261201.json', encoding='utf-8'))
N = lambda s: unicodedata.normalize('NFC', s)
E = [e for _, e in L['ends']]
FIX = {N(k): v for k, v in {   # 뜻을 고친 낱말(uk 단어표 점검 12-26) — freq/lang_es_top.csv 와 같게
    'ဘဲ': '~하지 않고, 오리', 'အရေး': '중요한 일, 문제', 'ပေါင်း': '합하다, 합계', 'ပါ့': '공손 보조(ပါ 의 짧은 소리, ~할게요)', 'လှ': '예쁘다, 아름답다',
    'ရွာ': '마을, (비가) 오다', 'သစ်': '새로운, 나무', 'မယ်တော်': '어머니 (높임말)', 'သန်': '힘세다, 강하다', 'ဆုံး': '끝나다, 죽다'}.items()}
HIDE = {N('ချီး'), N('ယောကျ်ား'), N('အရူး'), N('အံ့သြ'), N('အဓိပ္ပါယ်')}   # 뜻을 비워 숨김(순위는 그대로): 비속어 · ယောက်ျား 의 잘못 적힌 겹침(문화 점검 12-25) · 깎아내리는 말 အရူး · 철자가 틀린 겹침(바른 것 အံ့ဩ · အဓိပ္ပာယ်, 12-26)
W = [[N(w[0]), rd_my.read(w[0]), FIX.get(N(w[0]), w[2]) if len(w) > 2 and N(w[0]) not in HIDE else ''] for w in L['words'][:E[4]]]
json.dump({'ends': E[1:5], 'words': W}, open(f'{APP}/assets/data/words_my.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print('낱말', len(W), '· 뜻 있음', sum(1 for w in W if w[2]), '· 구간 끝', E[1:5])
