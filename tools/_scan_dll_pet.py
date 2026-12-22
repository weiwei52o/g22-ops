# -*- coding: utf-8 -*-
import re
p = r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll"
b = open(p, 'rb').read()
print("DLL 大小:", len(b))
u = b.decode('utf-16-le', errors='replace')

for kw in ['pet_cardid', 'GiftPetCard', 'IsCreatablePetCard', 'CreatePet', 'Petshop']:
    idxs = [m.start() for m in re.finditer(re.escape(kw), u)]
    print(f"\n=== '{kw}' 命中 {len(idxs)} 处 ===")
    for i in idxs[:3]:
        seg = u[max(0,i-500):i+500]
        seg = re.sub(r'[^\x20-\x7e\u4e00-\u9fff\n]', '.', seg)
        print("   ...", seg.replace('\n',' ')[:900], "...")