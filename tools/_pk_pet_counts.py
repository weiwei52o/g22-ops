import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data = open(pack,'rb').read(); ds = pk['data_start']

def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower() == entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
    raise SystemExit('missing '+entry)

for entry in [r'db\pet\petagetable.xml', r'db\pet\petskilltable.xml', r'db\pet\petgenerationtable.xml', r'db\pet\petracedesc.xml']:
    raw = get(entry); txt = raw.decode('utf-16')
    ids_block = set(re.findall(r'<Pet ID = "(\d+)">', txt))
    ids_self  = set(re.findall(r'<Pet ID = "(\d+)"', txt))
    ids_gen   = set(re.findall(r'<Generation Pet_ID = "(\d+)"', txt))
    shells = lambda s: len([i for i in s if 33000 <= int(i) <= 33101])
    print(entry, len(raw), 'B | Pet块', len(ids_block), '自闭合', len(ids_self), '| Generation', len(re.findall(r'<Generation Pet_ID', txt)), '| 含空壳', shells(ids_block|ids_self|ids_gen))
