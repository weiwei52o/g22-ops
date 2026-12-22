import sys, zlib, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

for tag, p in (('旧', r'D:\MabinogiPotato\package\470_SQ.pack'), ('新', r'D:\MabinogiPotato\package\470_SQ.pack.new')):
    pk = pp.read_pack(p)
    s = sum(e['csize'] for e in pk['entries'])
    z = sum(1 for e in pk['entries'] if e['csize'] == 0)
    print(tag, '文件', os.path.getsize(p), 'data_len', 544+pk['list_len']+0 if False else '', 'sum csize', s, '零长度条目', z, 'data区实有', len(pk['data']))
