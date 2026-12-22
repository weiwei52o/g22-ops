import os, re
cands = []
for base in [r'D:\g22\server_yd\server', r'D:\g22\_newshop\server', r'D:\g22\_extract_client']:
    for root, dirs, files in os.walk(base):
        for f in files:
            if f.lower() in ('race.china.txt', 'race.china.txt'.lower()) or (f.lower().startswith('race') and f.lower().endswith('.china.txt')):
                cands.append(os.path.join(root, f))
for p in cands:
    try:
        raw = open(p, 'rb').read()
        t = raw.decode('utf-16') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8-sig', errors='ignore')
        keys = [ln.split('\t')[0] for ln in t.split('\n') if '\t' in ln]
        big = [k for k in keys if k.isdigit() and int(k) >= 200000]
        print(os.path.relpath(p, 'D:\\g22'), len(raw), 'B 键', len(keys), '大键(>=200000)', len(big), big[:5])
    except Exception as ex:
        print(p, '读失败', ex)
