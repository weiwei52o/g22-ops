import os, sys

ROOTS = [
    r'D:\g22\_newshop\server\DB_XMLServer\data',
    r'D:\g22\_newshop\server\XMLDB\data',
    r'D:\g22\_newshop\server\GameServer64_ch1\data\db',
    r'D:\g22\_newshop\server\_master\updates\data',
]
NEEDLES = [b'AbbNeagh_ailla', b'TestShop_DevCat', b'Belfast_Mond']

seen = {}
for root in ROOTS:
    if not os.path.isdir(root):
        print('MISSING ROOT', root); continue
    for dp, dns, fns in os.walk(root):
        for fn in fns:
            p = os.path.join(dp, fn)
            try:
                sz = os.path.getsize(p)
            except OSError:
                continue
            if sz == 0 or sz > 8*1024*1024:
                continue
            try:
                b = open(p, 'rb').read()
            except OSError:
                continue
            # 同时尝试 utf-16 形态
            hit = [n.decode() for n in NEEDLES if n in b]
            if not hit:
                try:
                    t = b.decode('utf-16-le', 'ignore')
                    hit = [n.decode() for n in NEEDLES if n.decode() in t]
                except Exception:
                    pass
            if hit:
                rel = p.replace(r'D:\g22\_newshop\server', '')
                print(sz, rel, '->', ','.join(hit))
                seen.setdefault(rel, hit)
print('--- total hits:', len(seen))
