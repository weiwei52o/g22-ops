import sys, hashlib, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

SRC = r'D:\MabinogiPotato\package\470_SQ.pack'
OUT = r'D:\g22\_tools\_470_SQ_135.pack'
new = open(r'D:\g22\_tools\_race_china_new_utf8.txt', 'rb').read()
print('新条目字节', len(new), 'BOM', new[:3].hex())
pk = pp.read_pack(SRC)
print('原条目数', len(pk['entries']))
pp.build(pk, r'local\xml\race.china.txt', new, OUT)
print('out', os.path.getsize(OUT), hashlib.sha256(open(OUT, 'rb').read()).hexdigest())
