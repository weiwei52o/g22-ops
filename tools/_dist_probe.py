# -*- coding: utf-8 -*-
import struct
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\Skill\Skill_Distribution.data'
raw = open(p, 'rb').read()
print('大小', len(raw))
# 找 uint16 LE 10004
pat = struct.pack('<H', 10004)
idx = []
i = 0
while True:
    j = raw.find(pat, i)
    if j < 0 or len(idx) > 600:
        break
    idx.append(j)
    i = j + 1
print('10004 出现次数', len(idx))
for j in idx[:12]:
    seg = raw[max(0, j - 16):j + 32]
    print(j, seg.hex(' '))
