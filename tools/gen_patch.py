import io, os
p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet\PetGenerationTable.xml'
raw = open(p, 'rb').read()
t = raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')
old = '<Generation Pet_ID = "490114" Generation = "20"'
new = '<Generation Pet_ID = "490114" Generation = "19"'
t2 = t.replace(old, new)
open(p, 'wb').write(b'\xff\xfe' + t2.encode('utf-16-le'))
print('490114 代数 20 -> 19:', t2 != t)
