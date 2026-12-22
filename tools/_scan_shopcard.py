import os, io
root = r"D:\g22\_newshop\server\GameServer64_ch1"
hits = []
for dp, dn, fn in os.walk(root):
    for f in fn:
        if not f.lower().endswith(('.mint','.mnt','.xml','.ini','.txt','.cs','.sql','.cfg')): continue
        p = os.path.join(dp, f)
        try:
            if os.path.getsize(p) > 20*1024*1024: continue
            raw = open(p,'rb').read()
            for enc in ('utf-8','utf-16-le'):
                try:
                    t = raw.decode(enc, errors='ignore')
                except: continue
                if 'shop_petcard' in t:
                    hits.append((p, enc)); break
        except: pass
for h in hits: print("  ", h[0], h[1])
print("命中数:", len(hits))