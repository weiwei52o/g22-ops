# -*- coding: utf-8 -*-
"""在所有条目占用的补集里找真实空洞，返回候选（相对 data 偏移）"""
import sys, struct
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import read_pack

pk = read_pack(r'D:\MabinogiPotato\package\470_SQ.pack')
need = 21396 + 64
iv = sorted((e['off'], e['off'] + e['csize'], n) for e, n in
            [(e, '') for e in pk['entries']])
spans = sorted((e['off'], e['off'] + e['csize']) for e in pk['entries'])
prev_end = 0
holes = []
for s, t in spans:
    if s - prev_end >= need:
        holes.append((prev_end, s - prev_end))
    prev_end = max(prev_end, t)
data_len = len(pk['data'])
if data_len - prev_end >= need:
    holes.append((prev_end, data_len - prev_end))
holes.sort(key=lambda x: -x[1])
print('真实空洞（相对 data 偏移，可用 >= %d）：' % need)
for off, ln in holes[:8]:
    print('   off=%d  len=%d' % (off, ln))
