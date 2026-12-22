# -*- coding: utf-8 -*-
import os

DLL = r'D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll'
raw = open(DLL, 'rb').read()
print('DLL 大小', len(raw))

for kw in (b'Banquet', b'banquet', b'BANQUET'):
    print('  %-10s %d 次' % (kw.decode(), raw.count(kw)))

u16 = '宴会'.encode('utf-16-le')
print('  utf16 宴会 %d 次' % raw.count(u16))

print('\n--- Banquet 上下文 ---')
idx = 0
cnt = 0
while cnt < 15:
    i = raw.find(b'Banquet', idx)
    if i < 0:
        break
    s = raw[max(0, i - 60): i + 80]
    s = ''.join(chr(c) if 32 <= c < 127 else '.' for c in s)
    print('  @0x%X  %s' % (i, s))
    idx = i + 1
    cnt += 1

print('\n--- BasicEventList.xml 220-260 行 ---')
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\BasicEventList.xml'
b = open(p, 'rb').read()
t = None
for enc in ('utf-16', 'utf-8'):
    try:
        t = b.decode(enc)
        break
    except Exception:
        pass
if t:
    ls = t.splitlines()
    for i in range(219, min(len(ls), 260)):
        print('%4d| %s' % (i + 1, ls[i][:320]))
