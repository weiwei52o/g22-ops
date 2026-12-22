import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
t = get(r'local\xml\race.china.txt').decode('utf-8-sig')
for ln in t.split('\n'):
    if '蠕虫' in ln:
        print('race.china.txt:', repr(ln.strip()))
