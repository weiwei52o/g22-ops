import os, re
p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet\PetColorSet.xml'
raw = open(p, 'rb').read()
t = raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')
m = re.search(r'<Pet\s+id\s*=\s*"490114"[^>]*>', t)
i = m.start(); j = t.find('</Pet>', i)
blk = t[i:j+6]
print('块长度', len(blk))
print(blk.replace('\r',''))
print('--- 尾部空格值:', [c for c in re.findall(r'value="([^"]*)"', blk) if c != c.strip()])
