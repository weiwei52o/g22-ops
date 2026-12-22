# -*- coding: utf-8 -*-
import os, re
DLL = r'D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll'
raw = open(DLL,'rb').read()
print('DLL 大小', len(raw))
for kw in (b'Banquet', b'banquet', b'BANQUET'):
    print('  %-10s %d 次' % (kw.decode(), raw.count(kw))
# 找 UTF-16 中文"宴会"字节串
u16 = '宴会'.encode('utf-16-le')
print('  utf16 宴会 %d 次' % raw.count(u16))
# 提取所有含 banquet 的可读串（ascii 上下文）
step = 0
idx = 0
while True:
    i = raw.find(b'Banquet', idx)
    if i < -1: break
    if i < 0: break
    s = raw[max(0,i-60):i+80]
    s = ''.join(chr(c) if 32<=c<127 else '.' for c in s)
    print('  @0x%X  %s' % (i, s))
    idx = i+1
    step += 1
    if step > 15: break
print()
# BasicEventList.xml 230-250 行
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\BasicEventList.xml'
b=open(p,'rb').read()
for enc in ('utf-16','utf-8'):
    try:
        t=b.decode(enc); break
    except: pass
ls=t.splitlines()
print('=== BasicEventList.xml 220-260 行 ===')
for i in range(219, min(len(ls),260)):
    print('%4d| %s' % (i+1, ls[i][:300]))
