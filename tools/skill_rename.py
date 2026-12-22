import re
p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet\PetSkillTable.xml'
raw = open(p,'rb').read()
t = raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')
n = t.count('"490114"')
t2 = t.replace('"490114"', '"990114"')
open(p,'wb').write(b'\xff\xfe' + t2.encode('utf-16-le'))
print('技能表中 490114 引用数:', n)
