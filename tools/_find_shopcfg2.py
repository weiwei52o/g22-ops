import os

ROOT = r'D:\g22\_newshop\server'
NEEDLES = [b'AbbNeagh_ailla', b'TestShop_DevCat']
SKIP_EXT = {'.pack', '.rar', '.zip', '.7z', '.exe', '.dll', '.mdmp', '.log'}
SKIP_DIR = {'cache', 'Log', 'package', 'packs'}

hits = []
n = 0
for dp, dns, fns in os.walk(ROOT):
    dns[:] = [d for d in dns if d.lower() not in SKIP_DIR]
    for fn in fns:
        ext = os.path.splitext(fn)[1].lower()
        if ext in SKIP_EXT:
            continue
        p = os.path.join(dp, fn)
        try:
            sz = os.path.getsize(p)
        except OSError:
            continue
        if sz == 0 or sz > 8*1024*1024:
            continue
        n += 1
        try:
            b = open(p, 'rb').read()
        except OSError:
            continue
        found = [x.decode() for x in NEEDLES if x in b]
        if not found:
            if b[:2] in (b'\xff\xfe', b'\xfe\xff'):
                try:
                    t = b.decode('utf-16-le', 'ignore')
                except Exception:
                    t = ''
                found = [x.decode() for x in NEEDLES if x.decode() in t]
        if found:
            hits.append((p.replace(ROOT, ''), sz, found))

print('scanned files:', n)
for h in hits:
    print(h)
print('hits:', len(hits))
