import sys, zlib, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
p = r'D:\g22\_newshop\server\wwwroot\web\updates\package\pack20250523.pack1'
print(os.path.getsize(p))
try:
    pk = pp.read_pack(p)
except Exception as e:
    print('非标准包:', e)
    sys.exit()
print('条目数', len(pk['entries']))
data = open(p,'rb').read(); ds = pk['data_start']
for e in pk['entries'][:40]:
    print('  ', pp.entry_name(e))
hits = [pp.entry_name(e) for e in pk['entries'] if 'layout' in pp.entry_name(e).lower()]
print('layout 相关:', hits)
