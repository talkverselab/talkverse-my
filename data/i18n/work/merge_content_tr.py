import json, re, sys, os
BASE = "/Users/talkverse/talkverse/my/data/i18n"
W = os.path.join(BASE, "work")
pat = re.compile(r'^\[(\d+)\]\s?(.*)$')
for c, parts in [("c01", "abcd"), ("c02", "abcd"), ("c03", "abcd")]:
    src = json.load(open(os.path.join(BASE, "content_chunks", c + ".json"), encoding="utf-8"))
    tr = {}
    seen = {}
    for p in parts:
        fn = os.path.join(W, f"en_{c}_{p}.txt")
        for line in open(fn, encoding="utf-8"):
            line = line.rstrip("\n")
            if not line.strip():
                continue
            m = pat.match(line)
            if not m:
                sys.exit(f"bad line in {fn}: {line[:60]}")
            idx = int(m.group(1))
            if idx in seen:
                sys.exit(f"duplicate index {idx} in {c}")
            seen[idx] = fn
            tr[idx] = m.group(2)
    missing = [i for i in range(len(src)) if i not in tr]
    extra = [i for i in tr if i >= len(src)]
    print(c, "items", len(src), "translated lines", len(tr), "missing", missing[:10], "extra", extra[:10])
    out = {}
    for i, x in enumerate(src):
        out[x["ko"]] = tr.get(i, "")
    os.makedirs(os.path.join(BASE, "content_tr", "en"), exist_ok=True)
    json.dump(out, open(os.path.join(BASE, "content_tr", "en", c + ".json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
