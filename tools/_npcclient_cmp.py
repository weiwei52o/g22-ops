# -*- coding: utf-8 -*-
"""NpcClient_ch1 的 11 个表 与 GameServer64_ch1 同名列对比（编码归一化）。"""
import os

def rd(p):
    b = open(p, 'rb').read()
    if b[:3] == b'\xef\xbb\xbf': return b[3:].decode('utf-8', 'replace')
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'): return b.decode('utf-16', 'replace')
    try: return b.decode('utf-8')
    except UnicodeDecodeError: return b.decode('utf-16-le', 'replace')

def norm(t):
    t = t.replace('\x00','').replace('\r\n','\n').replace('\r','\n')
    return '\n'.join(x.rstrip() for x in t.split('\n')).strip()

nc = r'D:\g22\_newshop\server\NpcClient_ch1\data\db'
gs = r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
gmap = {}
for dp, dn, fn in os.walk(gs):
    for f in fn:
        gmap[os.path.relpath(os.path.join(dp,f), gs).lower()] = os.path.join(dp,f)

for dp, dn, fn in os.walk(nc):
    for f in fn:
        if '.bak' in f.lower(): continue
        rel = os.path.relpath(os.path.join(dp,f), nc).lower()
        p = os.path.join(dp,f)
        size = os.path.getsize(p)
        if rel not in gmap:
            print('%-28s %10d  [GameServer 无同名]' % (f, size)); continue
        a = norm(rd(p)); b = norm(rd(gmap[rel]))
        if a == b:
            print('%-28s %10d  一致' % (f, size))
        else:
            print('%-28s %10d  **不同**  NpcClient %d 字符 / GameServer %d 字符 (差 %+d)'
                  % (f, size, len(a), len(b), len(b)-len(a)))
