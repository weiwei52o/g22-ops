# -*- coding: utf-8 -*-
import os, re
BASE = r'D:\g22\_newshop\server\GameServer64_ch1\data'
# 1) NPCScriptLink 里 blony / recordbook 的映射
link = os.path.join(BASE, r'db\NPCScriptLink_KOR.xml')
b = open(link,'rb').read()
for enc in ('utf-16','utf-8'):
    try:
        t = b.decode(enc)
        break
    except Exception:
        continue
# 找包含 blony / recordbook 的行
lines = t.split('\n')
print('=== NPCScriptLink 含 blony/recordbook 的行 ===')
for ln in lines:
    low = ln.lower()
    if ('blony' in low) or ('recordbook' in low) or ('record_book' in low):
        print(ln.strip()[:220])
print()
# 2) 扫所有 .mint 双编码, 找 GainExp+5000 与 Region 共存
script_root = os.path.join(BASE, 'script')
hits = []
reg_hits = []
n=0
for dirpath, dirs, files in os.walk(script_root):
    for fn in files:
        if not fn.lower().endswith('.mint'): continue
        p = os.path.join(dirpath, fn)
        raw = open(p,'rb').read()
        txt = None
        for enc in ('utf-16','utf-8'):
            try:
                cand = raw.decode(enc)
                if enc=='utf-8' and '\x00' in cand[:50]:
                    continue
                txt = cand; break
            except Exception:
                continue
        if txt is None: continue
        n+=1
        has_gain = 'GainExp' in txt
        has_5000 = 'GainExp(5000' in txt or 'GainExp( 5000' in txt or ',5000' in txt and 'GainExp' in txt
        has_reg  = ('Region' in txt) or ('region' in txt)
        if has_gain and has_5000:
            hits.append((p, has_reg))
        if has_gain and has_reg:
            reg_hits.append(p)
print('扫描 .mint 数量:', n)
print('GainExp+5000 文件:', len(hits))
for p,hr in hits:
    print('   %-8s %s' % ('REG' if hr else '-', p.replace(script_root,'..')))
print()
print('GainExp+Region 文件:', len(reg_hits))
for p in reg_hits[:40]:
    print('   ', p.replace(script_root,'..'))
