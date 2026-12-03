import json, re, sys, glob, os
chunk = sys.argv[1]          # e.g. c07
prefix = 'en_' + chunk + '_'
base = '/Users/talkverse/talkverse/my/data/i18n'
items = json.load(open(f'{base}/content_chunks/{chunk}.json', encoding='utf-8'))
trans = {}
for f in sorted(glob.glob(f'{base}/work/{prefix}*.txt')):
    for l in open(f, encoding='utf-8').read().splitlines():
        m = re.match(r'^\[(\d+)\] ?(.*)$', l)
        if m:
            idx = int(m.group(1))
            if idx in trans:
                print('DUP index', idx, f)
            trans[idx] = m.group(2)
out = {}
missing = []
for i, x in enumerate(items):
    if i not in trans:
        missing.append(i); continue
    out[x['ko']] = trans[i]
extra = [k for k in trans if k >= len(items)]
print('items', len(items), 'translated lines', len(trans), 'missing', len(missing), 'extra idx', extra[:5])
if missing:
    print('missing sample', missing[:20])
    sys.exit(1)
os.makedirs(f'{base}/content_tr/en', exist_ok=True)
json.dump(out, open(f'{base}/content_tr/en/{chunk}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('keys written', len(out))
