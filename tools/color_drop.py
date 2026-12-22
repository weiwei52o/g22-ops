import re
p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet\PetColorSet.xml'
raw = open(p,'rb').read()
t = raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')
m = re.search(r'\t<Pet\s+id\s*=\s*"490114"[^>]*>', t)
i = m.start(); j = t.find('</Pet>', i) + len('</Pet>')
# 连同后续换行一起移除
end = j
while end < len(t) and t[end] in '\r\n': end += 1
t2 = t[:i] + t[end:]
open(p,'wb').write(b'\xff\xfe' + t2.encode('utf-16-le'))
print('已移除 490114 配色块，长度', len(t), '->', len(t2))
