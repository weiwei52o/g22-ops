import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
nm={}
for e in pk['entries']: nm.setdefault(pp.entry_name(e).lower(), e)
def get(n):
    e=nm[n.lower()]
    return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
for n,enc in [(r'db\serverlist.xml','utf-16'), (r'local\xml\layout.china.txt','utf-8-sig'), (r'local\code\interface.china.txt','utf-8-sig')]:
    raw=get(n); print('=====',n,len(raw),raw[:4].hex())
    t=raw.decode(enc)
    if 'serverlist' in n: print(t)
    else:
        for ln in t.split('\n'):
            if '获奖记录' in ln or '神启' in ln: print('   ',repr(ln.strip()[:160]))