# -*- coding: utf-8 -*-
import sys, zlib, io, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import read_pack, entry_name, mt_crypt

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = read_pack(pack)
print('fcount=', pk['fcount'], 'entries=', len(pk['entries']))
data = pk['data']
base_off = pk['data_start'] - 0  # data 已从文件头读起？看实现：f.read() 读到末尾，data 起点=HEADER_LEN+list_len
# 实际 read_pack 里 data = f.read() 从 data_start 开始
outdir = r'D:\g22\_tools\_acf_dump'
os.makedirs(outdir, exist_ok=True)
hits = []
for e in pk['entries']:
    n = entry_name(e)
    if 'appearance' in n.lower():
        hits.append((n, e))
for n, e in sorted(hits):
    print('  %-95s off=%-12d csize=%-8d usize=%-8d' % (n, e['off'], e['csize'], e['usize']))
    # 解
    try:
        rel = e['off'] - pk['data_start']
        blob = data[rel:rel + e['csize']]
        raw = zlib.decompress(mt_crypt(blob, e['seed']))
        fn = os.path.join(outdir, n.replace('\\', '_').replace('/', '_'))
        with open(fn, 'wb') as f:
            f.write(raw)
        cnt = raw.decode('utf-8', 'ignore').count('PreviewButton')
        print('      解出 %d B，PreviewButton 出现 %d 次 -> %s' % (len(raw), cnt, fn))
    except Exception as ex:
        print('      解包失败:', ex)
