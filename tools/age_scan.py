import re
p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet\PetAgeTable.xml'
raw = open(p,'rb').read()
t = raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')
def blk(pid):
    m = re.search(r'<Pet\s+ID\s*=\s*"%s"' % pid, t)
    i = m.start(); j = t.find('</Pet>', i)
    return t[i:j+6]
for pid in ('490113','490114'):
    b = blk(pid)
    vals = re.findall(r'(\w+)\s*=\s*"([^"]*)"', b)
    bad = [(k,v) for k,v in vals if v.strip()=='' or not re.fullmatch(r'-?\d+(\.\d+)?|True|False', v.strip())]
    ages = re.findall(r'Age = "(\d+)"', b)
    print(pid, '属性数', len(vals), 'Age 列表', ages, '| 异常值', bad[:8])
