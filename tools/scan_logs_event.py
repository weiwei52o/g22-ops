# -*- coding: utf-8 -*-
import os, glob
ROOT = r'D:\g22\_newshop\server\GameServer64_ch1'
print('=== GameServer64_ch1 下的日志类文件 ===')
logs=[]
for dirpath, dirs, files in os.walk(ROOT):
    if '\\data\\' in dirpath or '\\Local\\' in dirpath: continue
    for fn in files:
        if fn.lower().endswith(('.log','-log.txt')) or 'log' in fn.lower() and fn.lower().endswith('.txt'):
            p=os.path.join(dirpath,fn)
            try: sz=os.path.getsize(p)
            except: sz=0
            logs.append((p,sz))
for p,sz in sorted(logs, key=lambda x:-x[1])[:20]:
    print('  %10d  %s' % (sz, p.replace(ROOT,'')))

print()
print('=== 日志中搜 Banquet / set_event / 宴会 ===')
for p,sz in logs:
    if sz > 200_000_000: continue
    try:
        raw=open(p,'rb').read()
    except Exception: continue
    for kw in (b'gfG16BanquetRenewal', b'SetEvent', b'set_event', b'Banquet'):
        if kw in raw:
            print('  命中 %-22s -> %s' % (kw.decode(), p.replace(ROOT,''), 'size=%d'%sz))
