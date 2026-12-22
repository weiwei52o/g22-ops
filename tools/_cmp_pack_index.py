import sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

a = pp.read_pack(r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack.orig_20261203_201523')
b = pp.read_pack(r'D:\MabinogiPotato\package\470_SQ.pack')

def idx(pk):
    d = {}
    for e in pk['entries']:
        d[pp.entry_name(e).lower()] = (e['seed'], e['csize'], e['usize'], e['flag'])
    return d
ia, ib = idx(a), idx(b)
print('条目数 原版', len(ia), ' 当前', len(ib))
only_a = sorted(set(ia) - set(ib))
only_b = sorted(set(ib) - set(ia))
print('只在原版:', only_a[:10], len(only_a))
print('只在当前:', only_b[:10], len(only_b))
diff = [(k, ia[k], ib[k]) for k in ia if k in ib and ia[k] != ib[k]]
print('索引不一致条目数:', len(diff))
for k, va, vb in diff[:10]:
    print('   ', k, va, '->', vb)
