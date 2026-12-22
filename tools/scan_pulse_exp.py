# -*- coding: utf-8 -*-
import os
BASE = r'D:\g22\_newshop\server\GameServer64_ch1\data'
script_root = os.path.join(BASE, 'script')
out=[]
n=0
for dirpath, dirs, files in os.walk(script_root):
    for fn in files:
        if not fn.lower().endswith('.mint'): continue
        p = os.path.join(dirpath, fn)
        raw = open(p,'rb').read()
        txt=None
        for enc in ('utf-16','utf-8'):
            try:
                c = raw.decode(enc)
                if enc=='utf-8' and '\x00' in c[:40]: continue
                txt=c; break
            except Exception: continue
        if txt is None: continue
        n+=1
        if ('SetPulseInterval' in txt or 'SetPulseInterval(' in txt) and 'GainExp' in txt:
            out.append(p)
print('扫描', n, '个 mint')
print('SetPulseInterval + GainExp 共存:', len(out))
for p in out:
    print('   ', p.replace(script_root, '..'))
print()
# 再扫: 含 GainExp 且含 "region 14" 或 敦巴伦关键词
out2=[]
for p in []: pass
for dirpath, dirs, files in os.walk(script_root):
    for fn in files:
        if not fn.lower().endswith('.mint'): continue
        p = os.path.join(dirpath, fn)
        raw = open(p,'rb').read()
        txt=None
        for enc in ('utf-16','utf-8'):
            try:
                c = raw.decode(enc)
                if enc=='utf-8' and '\x00' in c[:40]: continue
                txt=c; break
            except Exception: continue
        if txt is None: continue
        low = txt.lower()
        if 'gainexp' in low and ('dunbarton' in low or '敦巴伦' in low or 'region 14' in low):
            out2.append(p)
print('GainExp + 敦巴伦关键词:', len(out2))
for p in out2: print('   ', p.replace(script_root,'..'))
