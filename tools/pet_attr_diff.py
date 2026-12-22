import re
p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet\PetRaceDesc.xml.fullbak'
raw = open(p,'rb').read()
t = raw[2:].decode('utf-16-le')
ents = re.findall(r'<Pet [^>]*/>', t)
print('条目数', len(ents), '| 490114 出现次数', t.count('"490114"'), '| 490113', t.count('"490113"'))
a = set(re.findall(r'(\w+)\s*=\s*"', ents[353]))
b = set(re.findall(r'(\w+)\s*=\s*"', ents[354]))
print('第354条独有:', sorted(a-b)); print('第355条独有:', sorted(b-a))
c = set(re.findall(r'(\w+)\s*=\s*"', ents[355]))
print('第356条 相对第355条 缺少:', sorted(b-c)); print('第356条 多出:', sorted(c-b))
ids = re.findall(r'ID = "(\d+)"', t)
import collections
dup = [k for k,v in collections.Counter(ids).items() if v>1]
print('ID 重复:', dup[:10], '共', len(dup))
