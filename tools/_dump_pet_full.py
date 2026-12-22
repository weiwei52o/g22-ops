import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
desc = get(r'db\pet\petracedesc.xml').decode('utf-16')
for pid in ['200101','490101','640104']:
    i = desc.find('<Pet ID = "%s"' % pid)
    print(pid, '=>', desc[i:i+700].replace('\r','')[:700])
    print('---')
print('文件头:', desc[:80])
