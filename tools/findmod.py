import os,re
root=r'D:\g22\server_yd\server\LoginServer64'
needle=b'unknown feature type'
for f in os.listdir(root):
    p=os.path.join(root,f)
    if not os.path.isfile(p): continue
    if not f.lower().endswith(('.dll','.exe')): continue
    try:
        if os.path.getsize(p)>60_000_000: continue
        d=open(p,'rb').read()
    except Exception: continue
    i=d.find(needle)
    if i>=0:
        print('HIT', f, i, os.path.getsize(p))
        # 附近 2KB 的可打印串
        seg=d[max(0,i-1200):i+1500]
        s=[x.decode('latin1') for x in re.findall(rb'[\x20-\x7e]{5,80}', seg)]
        for x in s: print('   ',x[:100])
