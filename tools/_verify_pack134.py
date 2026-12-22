import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack.step4'
pk = pp.read_pack(pack); data = open(pack,'rb').read(); ds = pk['data_start']
print('条目数', len(pk['entries']))
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower() == entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
for entry in [r'db\pet\petracedesc.xml', r'db\pet\petagetable.xml', r'db\pet\petskilltable.xml', r'db\pet\petgenerationtable.xml']:
    raw = get(entry); txt = raw.decode('utf-16')
    ids = set(re.findall(r'<Pet ID = "(\d+)"', txt)) | set(re.findall(r'<Generation Pet_ID = "(\d+)"', txt))
    sh = [i for i in ids if 33000 <= int(i) <= 33101]
    print(entry, len(raw), 'B | ID数', len(ids), '| 空壳', len(sh))
