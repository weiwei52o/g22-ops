import re,os
num=re.compile(rb'feature\s*=\s*"(\d+[^"]*)"')
roots=[r'D:\g22\server_yd\server\LoginServer64\data', r'D:\g22\server_yd\server\GameServer64_ch1\data']
hits=[]
for root in roots:
    for dp,dn,fn in os.walk(root):
        for f in fn:
            if f.lower().endswith(('.xml','.mint','.txt')):
                p=os.path.join(dp,f)
                try:
                    if os.path.getsize(p)>80_000_000: continue
                    d=open(p,'rb').read()
                except Exception: continue
                m=num.findall(d)
                if m:
                    hits.append((p,len(m),sorted(set(x[:12] for x in m))[:8]))
print('files with numeric feature refs:', len(hits))
for h in hits[:15]: print(h)
