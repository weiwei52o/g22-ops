# -*- coding: utf-8 -*-
import os
BASE = r'D:\g22\_newshop\server\GameServer64_ch1\data'
def load(p):
    raw=open(p,'rb').read()
    for enc in ('utf-16','utf-8'):
        try:
            c=raw.decode(enc)
            if enc=='utf-8' and '\x00' in c[:40]: continue
            return c, len(raw)
        except Exception: pass
    return None, len(raw)

p = os.path.join(BASE, 'local', 'xml', 'Banquet.china.txt')
print('=== Banquet.china.txt 存在:', os.path.exists(p))
if os.path.exists(p):
    t,sz = load(p)
    print('大小', sz, '编码解码成功', t is not None)
    if t:
        for i,l in enumerate(t.splitlines(),1):
            print('%3d| %s' % (i, l[:300]))

print()
print('=== local/xml 下含 basicevent 的文件 ===')
dx = os.path.join(BASE,'local','xml')
for fn in sorted(os.listdir(dx)):
    if 'basicevent' in fn.lower() or 'banquet' in fn.lower():
        print('  ', fn, os.path.getsize(os.path.join(dx,fn)))
print()
print('=== basiceventlist 里 485/487/489 的文本 ===')
for fn in os.listdir(dx):
    if 'basicevent' in fn.lower():
        t,sz = load(os.path.join(dx,fn))
        if not t: continue
        print('文件', fn, sz, 'B')
        for i,l in enumerate(t.splitlines(),1):
            if any(str(x) in l for x in ('.485', '.487', '.489','.486','.488')):
                print('  %4d| %s' % (i, l.strip()[:400]))
