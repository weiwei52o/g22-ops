import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
raw=get(r'local\xml\race.china.txt')
t=raw.decode('utf-8-sig')
m={}
for ln in t.split('\n'):
    p=ln.rstrip('\r').split('\t')
    if len(p)>=2: m[p[0]]=p[1]
ks=sorted(int(k) for k in m if k.isdigit())
print('键范围', ks[0], ks[-1], '数量', len(ks))
print('前 20 大键值:', ks[-20:])
for k in ['640101','640104','490101','490201','730201','110801','200101','33000']:
    print(k, m.get(k,'<缺>'))
print('含“狗”的名字:', [(k,v) for k,v in m.items() if '狗' in v][:10])
print('键样例 700-760:', [(k,m.get(str(k))) for k in range(744,760)])
