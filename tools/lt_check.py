import os, glob
root = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data'
hits = {}
for p in glob.glob(os.path.join(root, 'local', '**', '*'), recursive=True):
    if not os.path.isfile(p): continue
    raw = open(p, 'rb').read()
    t = raw[2:].decode('utf-16-le', 'ignore') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8','ignore')
    if 'petcolorset.157' in t:
        hits[p] = {k: t.count('xml.petcolorset.%d' % k) for k in range(1570, 1582)}
print('包含 petcolorset 的本地化文件数:', len(hits))
for p, v in list(hits.items())[:6]:
    print(os.path.relpath(p, root), v)
