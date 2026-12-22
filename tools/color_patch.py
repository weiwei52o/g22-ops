p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet\PetColorSet.xml'
raw = open(p,'rb').read()
t = raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')
old = 'name="_LT[xml.petcolorset.1578]" value="38323B "'
new = 'name="_LT[xml.petcolorset.1578]" value="38323B"'
print('改动:', t.count(old))
open(p,'wb').write(b'\xff\xfe' + t.replace(old,new).encode('utf-16-le'))
