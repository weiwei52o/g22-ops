p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet\PetRebirthTable.xml'
raw=open(p,'rb').read(); t=raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')
print('490114 出现次数', t.count('490114'))
n=t.replace('490114','990114')
open(p,'wb').write(b'\xff\xfe'+n.encode('utf-16-le'))
