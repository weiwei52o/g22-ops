import os, re, pefile
G=r'D:\g22\server_yd\server\GameServer64_ch1'
needle=b'LPacker is initialized'
needle_w='LPacker is initialized'.encode('utf-16-le')
for root,dirs,files in os.walk(G):
    if 'data' in root.lower(): continue
    for f in files:
        if not f.lower().endswith(('.dll','.exe')): continue
        p=os.path.join(root,f)
        try:
            d=open(p,'rb').read()
        except Exception: continue
        if needle in d or needle_w in d:
            print('HIT', f, len(d), 'ansi' if needle in d else 'utf16')
