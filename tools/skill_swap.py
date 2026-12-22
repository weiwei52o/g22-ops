import re
p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet\PetSkillTable.xml'
raw=open(p,'rb').read(); t=raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')
def blk(text, pid):
    m = re.search(r'<Pet\s+(?:ID|id)\s*=\s*"%s"' % pid, text)
    i = m.start(); j = text.find('</Pet>', i)+6
    return i, j, text[i:j]
i1,j1,b1 = blk(t,'490113')
i2,j2,b2 = blk(t,'490114')
b1b = b1.replace('490113','490114')
t2 = t[:i2] + b1b + t[j2:]
open(p,'wb').write(b'\xff\xfe'+t2.encode('utf-16-le'))
print('已用 490113 技能块替换 490114，长度', len(b2), '->', len(b1b))
